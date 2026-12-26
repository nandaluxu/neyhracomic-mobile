use crate::cache::DiskCacheManager;
use crate::client::NeyhraHttpClient;
use crate::url_norm::{normalize_url, DEFAULT_BASE_URL};
use anyhow::{anyhow, Result};
use flutter_rust_bridge::frb;
use once_cell::sync::OnceCell;
use reqwest::Method;
use std::sync::Arc;

static HTTP_CLIENT: OnceCell<Arc<NeyhraHttpClient>> = OnceCell::new();
static CACHE_MANAGER: OnceCell<Arc<DiskCacheManager>> = OnceCell::new();

#[frb]
pub struct ApiResponse {
    pub status: u16,
    pub body: String,
    pub ok: bool,
}

#[frb]
pub struct OfflineChapterDto {
    pub slug: String,
    pub chapter: String,
    pub title: String,
    pub cover_url: String,
    pub page_count: u32,
    pub size_bytes: u64,
    pub downloaded_at: i64,
}

#[frb]
pub struct CacheStatsDto {
    pub image_cache_bytes: u64,
    pub image_cache_count: u32,
    pub offline_bytes: u64,
    pub offline_chapter_count: u32,
    pub max_cache_mb: u32,
}

fn get_http() -> Result<Arc<NeyhraHttpClient>> {
    HTTP_CLIENT
        .get()
        .cloned()
        .ok_or_else(|| anyhow!("Rust core belum diinisialisasi. Panggil initCore terlebih dahulu."))
}

fn get_cache() -> Result<Arc<DiskCacheManager>> {
    CACHE_MANAGER
        .get()
        .cloned()
        .ok_or_else(|| anyhow!("Disk cache belum diinisialisasi."))
}

/// Inisialisasi Rust Core (HTTP client + SQLite disk cache).
#[frb]
pub fn init_core(base_url: String, cache_dir: String, max_cache_mb: u32) -> Result<()> {
    if HTTP_CLIENT.get().is_none() {
        let client = Arc::new(NeyhraHttpClient::new(Some(base_url))?);
        let _ = HTTP_CLIENT.set(client);
    }
    if CACHE_MANAGER.get().is_none() {
        let mgr = Arc::new(DiskCacheManager::open(&cache_dir, max_cache_mb)?);
        let _ = CACHE_MANAGER.set(mgr);
    }
    Ok(())
}

/// Set atau hapus token Bearer untuk semua request terautentikasi.
#[frb(sync)]
pub fn set_auth_token(token: Option<String>) {
    if let Some(client) = HTTP_CLIENT.get() {
        client.set_token(token);
    }
}

/// Aktif/nonaktifkan mode NSFW (`X-Neyhra-Nsfw: 1`).
#[frb(sync)]
pub fn set_nsfw_mode(enabled: bool) {
    if let Some(client) = HTTP_CLIENT.get() {
        client.set_nsfw(enabled);
    }
}

/// Normalisasi URL relatif (`/media/u/...`, `/api/img?...`) dengan base URL NeyhraComic.
#[frb(sync)]
pub fn normalize_media_url(raw_url: String) -> String {
    let base = HTTP_CLIENT
        .get()
        .map(|c| c.base_url())
        .unwrap_or_else(|| DEFAULT_BASE_URL.to_string());
    normalize_url(&raw_url, &base)
}

#[frb]
pub async fn api_get(path: String) -> Result<ApiResponse> {
    let client = get_http()?;
    let res = client.request_json(Method::GET, &path, None).await?;
    Ok(ApiResponse {
        status: res.status,
        body: res.body,
        ok: res.ok,
    })
}

#[frb]
pub async fn api_post(path: String, json_body: String) -> Result<ApiResponse> {
    let client = get_http()?;
    let res = client.request_json(Method::POST, &path, Some(&json_body)).await?;
    Ok(ApiResponse {
        status: res.status,
        body: res.body,
        ok: res.ok,
    })
}

#[frb]
pub async fn api_put(path: String, json_body: String) -> Result<ApiResponse> {
    let client = get_http()?;
    let res = client.request_json(Method::PUT, &path, Some(&json_body)).await?;
    Ok(ApiResponse {
        status: res.status,
        body: res.body,
        ok: res.ok,
    })
}

#[frb]
pub async fn api_delete(path: String) -> Result<ApiResponse> {
    let client = get_http()?;
    let res = client.request_json(Method::DELETE, &path, None).await?;
    Ok(ApiResponse {
        status: res.status,
        body: res.body,
        ok: res.ok,
    })
}

/// Ambil gambar dari cache disk lokal atau unduh & simpan ke cache.
#[frb]
pub async fn fetch_or_cache_image(raw_url: String) -> Result<String> {
    let client = get_http()?;
    let cache = get_cache()?;
    cache.fetch_or_cache_image(&client, &raw_url).await
}

/// Prefetch daftar URL halaman chapter berikutnya secara paralel di Rust runtime.
#[frb]
pub async fn prefetch_chapter_pages(urls: Vec<String>, concurrency: u32) -> Result<u32> {
    let client = get_http()?;
    let cache = get_cache()?;
    Ok(cache.prefetch_pages(client, urls, concurrency as usize).await)
}

/// Unduh seluruh halaman chapter untuk dibaca secara offline.
#[frb]
pub async fn download_chapter_offline(
    slug: String,
    chapter: String,
    title: String,
    cover_url: String,
    page_urls: Vec<String>,
) -> Result<OfflineChapterDto> {
    let client = get_http()?;
    let cache = get_cache()?;
    let meta = cache
        .download_chapter_offline(&client, &slug, &chapter, &title, &cover_url, page_urls)
        .await?;
    Ok(OfflineChapterDto {
        slug: meta.slug,
        chapter: meta.chapter,
        title: meta.title,
        cover_url: meta.cover_url,
        page_count: meta.page_count,
        size_bytes: meta.size_bytes,
        downloaded_at: meta.downloaded_at,
    })
}

#[frb]
pub fn get_offline_chapter_pages(slug: String, chapter: String) -> Result<Vec<String>> {
    let cache = get_cache()?;
    cache.get_offline_chapter_pages(&slug, &chapter)
}

#[frb]
pub fn list_offline_chapters() -> Result<Vec<OfflineChapterDto>> {
    let cache = get_cache()?;
    let list = cache.list_offline_chapters()?;
    Ok(list
        .into_iter()
        .map(|m| OfflineChapterDto {
            slug: m.slug,
            chapter: m.chapter,
            title: m.title,
            cover_url: m.cover_url,
            page_count: m.page_count,
            size_bytes: m.size_bytes,
            downloaded_at: m.downloaded_at,
        })
        .collect())
}

#[frb]
pub fn delete_offline_chapter(slug: String, chapter: String) -> Result<bool> {
    let cache = get_cache()?;
    cache.delete_offline_chapter(&slug, &chapter)
}

#[frb]
pub fn get_cache_stats() -> Result<CacheStatsDto> {
    let cache = get_cache()?;
    let s = cache.get_stats()?;
    Ok(CacheStatsDto {
        image_cache_bytes: s.image_cache_bytes,
        image_cache_count: s.image_cache_count,
        offline_bytes: s.offline_bytes,
        offline_chapter_count: s.offline_chapter_count,
        max_cache_mb: s.max_cache_mb,
    })
}

#[frb]
pub fn clear_image_cache() -> Result<u64> {
    let cache = get_cache()?;
    cache.clear_image_cache()
}

#[frb]
pub fn set_cache_limit_mb(limit_mb: u32) -> Result<()> {
    let cache = get_cache()?;
    cache.set_limit_mb(limit_mb)
}
