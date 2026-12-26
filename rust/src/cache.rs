use crate::client::NeyhraHttpClient;
use crate::url_norm::normalize_url;
use anyhow::Result;
use rusqlite::{params, Connection};
use sha2::{Digest, Sha256};
use std::fs;
use std::path::{Path, PathBuf};
use std::sync::{Arc, Mutex};
use std::time::{SystemTime, UNIX_EPOCH};
use tokio::sync::Semaphore;

pub struct OfflineChapterMeta {
    pub slug: String,
    pub chapter: String,
    pub title: String,
    pub cover_url: String,
    pub page_count: u32,
    pub size_bytes: u64,
    pub downloaded_at: i64,
}

pub struct CacheSummary {
    pub image_cache_bytes: u64,
    pub image_cache_count: u32,
    pub offline_bytes: u64,
    pub offline_chapter_count: u32,
    pub max_cache_mb: u32,
}

pub struct DiskCacheManager {
    cache_root: PathBuf,
    images_dir: PathBuf,
    offline_dir: PathBuf,
    db: Mutex<Connection>,
    max_cache_mb: Mutex<u32>,
}

impl DiskCacheManager {
    pub fn open(cache_dir: &str, max_cache_mb: u32) -> Result<Self> {
        let cache_root = PathBuf::from(cache_dir);
        let images_dir = cache_root.join("images");
        let offline_dir = cache_root.join("offline_chapters");
        fs::create_dir_all(&images_dir)?;
        fs::create_dir_all(&offline_dir)?;

        let db_path = cache_root.join("neyhra_cache.sqlite3");
        let conn = Connection::open(db_path)?;
        conn.execute_batch(
            "
            PRAGMA journal_mode = WAL;
            CREATE TABLE IF NOT EXISTS cached_images (
                url_hash TEXT PRIMARY KEY,
                url TEXT NOT NULL,
                file_path TEXT NOT NULL,
                size_bytes INTEGER NOT NULL,
                last_accessed INTEGER NOT NULL
            );
            CREATE TABLE IF NOT EXISTS offline_chapters (
                id TEXT PRIMARY KEY,
                slug TEXT NOT NULL,
                chapter TEXT NOT NULL,
                title TEXT NOT NULL,
                cover_url TEXT NOT NULL,
                pages_json TEXT NOT NULL,
                page_count INTEGER NOT NULL,
                size_bytes INTEGER NOT NULL,
                downloaded_at INTEGER NOT NULL
            );
            CREATE INDEX IF NOT EXISTS idx_cached_images_lru ON cached_images(last_accessed ASC);
            CREATE INDEX IF NOT EXISTS idx_offline_slug ON offline_chapters(slug);
            ",
        )?;

        Ok(Self {
            cache_root,
            images_dir,
            offline_dir,
            db: Mutex::new(conn),
            max_cache_mb: Mutex::new(max_cache_mb.max(50)),
        })
    }

    fn now_ts() -> i64 {
        SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .map(|d| d.as_secs() as i64)
            .unwrap_or(0)
    }

    fn hash_url(url: &str) -> String {
        let mut hasher = Sha256::new();
        hasher.update(url.as_bytes());
        hex::encode(hasher.finalize())
    }

    fn guess_ext(url: &str) -> &'static str {
        let lower = url.to_lowercase();
        if lower.contains(".gif") {
            "gif"
        } else if lower.contains(".png") {
            "png"
        } else if lower.contains(".jpg") || lower.contains(".jpeg") {
            "jpg"
        } else {
            "webp"
        }
    }

    pub fn set_limit_mb(&self, limit_mb: u32) -> Result<()> {
        if let Ok(mut guard) = self.max_cache_mb.lock() {
            *guard = limit_mb.max(50);
        }
        self.evict_if_needed()
    }

    pub async fn fetch_or_cache_image(
        &self,
        http: &NeyhraHttpClient,
        raw_url: &str,
    ) -> Result<String> {
        let full_url = normalize_url(raw_url, &http.base_url());
        let hash = Self::hash_url(&full_url);
        let now = Self::now_ts();

        // 1. Cek di SQLite index
        if let Ok(conn) = self.db.lock() {
            let existing: Option<String> = conn
                .query_row(
                    "SELECT file_path FROM cached_images WHERE url_hash = ?",
                    params![&hash],
                    |r| r.get(0),
                )
                .ok();
            if let Some(path) = existing {
                if Path::new(&path).exists() {
                    let _ = conn.execute(
                        "UPDATE cached_images SET last_accessed = ? WHERE url_hash = ?",
                        params![now, &hash],
                    );
                    return Ok(path);
                }
            }
        }

        // 2. Unduh dari backend
        let bytes = http.download_bytes(&full_url).await?;
        let ext = Self::guess_ext(&full_url);
        let target = self.images_dir.join(format!("{}.{}", hash, ext));
        tokio::fs::write(&target, &bytes).await?;

        let path_str = target.to_string_lossy().to_string();
        let size_bytes = bytes.len() as i64;

        if let Ok(conn) = self.db.lock() {
            let _ = conn.execute(
                "INSERT OR REPLACE INTO cached_images (url_hash, url, file_path, size_bytes, last_accessed) VALUES (?, ?, ?, ?, ?)",
                params![&hash, &full_url, &path_str, size_bytes, now],
            );
        }

        let _ = self.evict_if_needed();
        Ok(path_str)
    }

    pub async fn prefetch_pages(
        self: &Arc<Self>,
        http: Arc<NeyhraHttpClient>,
        urls: Vec<String>,
        concurrency: usize,
    ) -> u32 {
        let sem = Arc::new(Semaphore::new(concurrency.clamp(1, 6)));
        let mut handles = Vec::new();

        for u in urls {
            let permit = match sem.clone().acquire_owned().await {
                Ok(p) => p,
                Err(_) => continue,
            };
            let mgr = Arc::clone(self);
            let client = Arc::clone(&http);
            handles.push(tokio::spawn(async move {
                let _p = permit;
                mgr.fetch_or_cache_image(&client, &u).await.is_ok()
            }));
        }

        let mut ok_count = 0u32;
        for h in handles {
            if let Ok(true) = h.await {
                ok_count += 1;
            }
        }
        ok_count
    }

    pub async fn download_chapter_offline(
        &self,
        http: &NeyhraHttpClient,
        slug: &str,
        chapter: &str,
        title: &str,
        cover_url: &str,
        page_urls: Vec<String>,
    ) -> Result<OfflineChapterMeta> {
        let safe_slug: String = slug
            .chars()
            .map(|c| if c.is_ascii_alphanumeric() || c == '-' || c == '_' { c } else { '_' })
            .collect();
        let safe_ch: String = chapter
            .chars()
            .map(|c| if c.is_ascii_alphanumeric() || c == '.' || c == '-' { c } else { '_' })
            .collect();

        let ch_dir = self.offline_dir.join(&safe_slug).join(&safe_ch);
        fs::create_dir_all(&ch_dir)?;

        let mut local_paths = Vec::with_capacity(page_urls.len());
        let mut total_bytes = 0u64;

        for (idx, raw) in page_urls.iter().enumerate() {
            let full = normalize_url(raw, &http.base_url());
            let bytes = http.download_bytes(&full).await?;
            let ext = Self::guess_ext(&full);
            let file_path = ch_dir.join(format!("{:04}.{}", idx + 1, ext));
            tokio::fs::write(&file_path, &bytes).await?;
            total_bytes += bytes.len() as u64;
            local_paths.push(file_path.to_string_lossy().to_string());
        }

        let id = format!("{}::{}", slug, chapter);
        let now = Self::now_ts();
        let pages_json = serde_json::to_string(&local_paths)?;
        let norm_cover = normalize_url(cover_url, &http.base_url());

        if let Ok(conn) = self.db.lock() {
            conn.execute(
                "INSERT OR REPLACE INTO offline_chapters
                 (id, slug, chapter, title, cover_url, pages_json, page_count, size_bytes, downloaded_at)
                 VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)",
                params![
                    &id,
                    slug,
                    chapter,
                    title,
                    &norm_cover,
                    &pages_json,
                    local_paths.len() as i64,
                    total_bytes as i64,
                    now
                ],
            )?;
        }

        Ok(OfflineChapterMeta {
            slug: slug.to_string(),
            chapter: chapter.to_string(),
            title: title.to_string(),
            cover_url: norm_cover,
            page_count: local_paths.len() as u32,
            size_bytes: total_bytes,
            downloaded_at: now,
        })
    }

    pub fn get_offline_chapter_pages(&self, slug: &str, chapter: &str) -> Result<Vec<String>> {
        let id = format!("{}::{}", slug, chapter);
        let conn = self.db.lock().map_err(|_| anyhow::anyhow!("DB lock error"))?;
        let json: Option<String> = conn
            .query_row(
                "SELECT pages_json FROM offline_chapters WHERE id = ?",
                params![&id],
                |r| r.get(0),
            )
            .ok();
        match json {
            Some(j) => Ok(serde_json::from_str::<Vec<String>>(&j).unwrap_or_default()),
            None => Ok(vec![]),
        }
    }

    pub fn list_offline_chapters(&self) -> Result<Vec<OfflineChapterMeta>> {
        let conn = self.db.lock().map_err(|_| anyhow::anyhow!("DB lock error"))?;
        let mut stmt = conn.prepare(
            "SELECT slug, chapter, title, cover_url, page_count, size_bytes, downloaded_at
             FROM offline_chapters ORDER BY downloaded_at DESC",
        )?;
        let rows = stmt.query_map([], |r| {
            Ok(OfflineChapterMeta {
                slug: r.get(0)?,
                chapter: r.get(1)?,
                title: r.get(2)?,
                cover_url: r.get(3)?,
                page_count: r.get::<_, i64>(4)? as u32,
                size_bytes: r.get::<_, i64>(5)? as u64,
                downloaded_at: r.get(6)?,
            })
        })?;
        let mut out = Vec::new();
        for item in rows {
            if let Ok(m) = item {
                out.push(m);
            }
        }
        Ok(out)
    }

    pub fn delete_offline_chapter(&self, slug: &str, chapter: &str) -> Result<bool> {
        let pages = self.get_offline_chapter_pages(slug, chapter)?;
        for p in &pages {
            let _ = fs::remove_file(p);
        }
        if let Some(first) = pages.first() {
            if let Some(parent) = Path::new(first).parent() {
                let _ = fs::remove_dir(parent);
            }
        }
        let id = format!("{}::{}", slug, chapter);
        let conn = self.db.lock().map_err(|_| anyhow::anyhow!("DB lock error"))?;
        let affected = conn.execute("DELETE FROM offline_chapters WHERE id = ?", params![&id])?;
        Ok(affected > 0)
    }

    pub fn clear_image_cache(&self) -> Result<u64> {
        let conn = self.db.lock().map_err(|_| anyhow::anyhow!("DB lock error"))?;
        let freed: i64 = conn
            .query_row("SELECT COALESCE(SUM(size_bytes), 0) FROM cached_images", [], |r| r.get(0))
            .unwrap_or(0);
        let _ = conn.execute("DELETE FROM cached_images", []);
        if self.images_dir.exists() {
            let _ = fs::remove_dir_all(&self.images_dir);
            let _ = fs::create_dir_all(&self.images_dir);
        }
        Ok(freed.max(0) as u64)
    }

    pub fn get_stats(&self) -> Result<CacheSummary> {
        let conn = self.db.lock().map_err(|_| anyhow::anyhow!("DB lock error"))?;
        let (img_bytes, img_cnt): (i64, i64) = conn.query_row(
            "SELECT COALESCE(SUM(size_bytes), 0), COUNT(*) FROM cached_images",
            [],
            |r| Ok((r.get(0)?, r.get(1)?)),
        )?;
        let (off_bytes, off_cnt): (i64, i64) = conn.query_row(
            "SELECT COALESCE(SUM(size_bytes), 0), COUNT(*) FROM offline_chapters",
            [],
            |r| Ok((r.get(0)?, r.get(1)?)),
        )?;
        let limit = self.max_cache_mb.lock().map(|g| *g).unwrap_or(300);

        Ok(CacheSummary {
            image_cache_bytes: img_bytes.max(0) as u64,
            image_cache_count: img_cnt.max(0) as u32,
            offline_bytes: off_bytes.max(0) as u64,
            offline_chapter_count: off_cnt.max(0) as u32,
            max_cache_mb: limit,
        })
    }

    fn evict_if_needed(&self) -> Result<()> {
        let limit_bytes = (self.max_cache_mb.lock().map(|g| *g).unwrap_or(300) as i64) * 1024 * 1024;
        let conn = self.db.lock().map_err(|_| anyhow::anyhow!("DB lock error"))?;
        let mut total: i64 = conn
            .query_row("SELECT COALESCE(SUM(size_bytes), 0) FROM cached_images", [], |r| r.get(0))
            .unwrap_or(0);

        if total <= limit_bytes {
            return Ok(());
        }

        let mut stmt = conn.prepare(
            "SELECT url_hash, file_path, size_bytes FROM cached_images ORDER BY last_accessed ASC",
        )?;
        let rows: Vec<(String, String, i64)> = stmt
            .query_map([], |r| Ok((r.get(0)?, r.get(1)?, r.get(2)?)))?
            .filter_map(Result::ok)
            .collect();

        for (hash, path, size) in rows {
            if total <= (limit_bytes * 85) / 100 {
                break;
            }
            let _ = fs::remove_file(&path);
            let _ = conn.execute("DELETE FROM cached_images WHERE url_hash = ?", params![&hash]);
            total -= size;
        }
        Ok(())
    }
}
