use crate::url_norm::{build_api_url, DEFAULT_BASE_URL};
use anyhow::{anyhow, Result};
use reqwest::{header, Client, Method, StatusCode};
use std::sync::RwLock;
use std::time::Duration;
use tokio::time::sleep;

pub struct HttpResult {
    pub status: u16,
    pub body: String,
    pub ok: bool,
}

pub struct NeyhraHttpClient {
    client: Client,
    base_url: RwLock<String>,
    token: RwLock<Option<String>>,
    nsfw_enabled: RwLock<bool>,
}

impl NeyhraHttpClient {
    pub fn new(base_url: Option<String>) -> Result<Self> {
        let client = Client::builder()
            .connect_timeout(Duration::from_secs(10))
            .timeout(Duration::from_secs(25))
            .pool_idle_timeout(Duration::from_secs(60))
            .user_agent("NeyhraComicMobile/1.0 (Android; Flutter+Rust)")
            .build()?;

        let resolved_base = base_url
            .filter(|s| !s.trim().is_empty())
            .unwrap_or_else(|| DEFAULT_BASE_URL.to_string());

        Ok(Self {
            client,
            base_url: RwLock::new(resolved_base),
            token: RwLock::new(None),
            nsfw_enabled: RwLock::new(false),
        })
    }

    pub fn base_url(&self) -> String {
        self.base_url
            .read()
            .map(|g| g.clone())
            .unwrap_or_else(|_| DEFAULT_BASE_URL.to_string())
    }

    pub fn set_token(&self, token: Option<String>) {
        if let Ok(mut guard) = self.token.write() {
            *guard = token.filter(|t| !t.trim().is_empty());
        }
    }

    pub fn set_nsfw(&self, enabled: bool) {
        if let Ok(mut guard) = self.nsfw_enabled.write() {
            *guard = enabled;
        }
    }

    fn build_headers(&self) -> header::HeaderMap {
        let mut headers = header::HeaderMap::new();
        headers.insert(
            header::ACCEPT,
            header::HeaderValue::from_static("application/json"),
        );

        if let Ok(guard) = self.token.read() {
            if let Some(tok) = guard.as_ref() {
                if let Ok(val) = header::HeaderValue::from_str(&format!("Bearer {}", tok)) {
                    headers.insert(header::AUTHORIZATION, val);
                }
            }
        }

        if let Ok(guard) = self.nsfw_enabled.read() {
            if *guard {
                headers.insert("x-neyhra-nsfw", header::HeaderValue::from_static("1"));
                headers.insert(
                    header::COOKIE,
                    header::HeaderValue::from_static("nc_nsfw=1"),
                );
            }
        }

        headers
    }

    pub async fn request_json(
        &self,
        method: Method,
        path: &str,
        json_body: Option<&str>,
    ) -> Result<HttpResult> {
        let url = build_api_url(path, &self.base_url());
        let max_attempts = if method == Method::GET { 3 } else { 2 };
        let mut last_err: Option<anyhow::Error> = None;

        for attempt in 0..max_attempts {
            let mut req = self.client.request(method.clone(), &url).headers(self.build_headers());
            if let Some(body) = json_body {
                req = req
                    .header(header::CONTENT_TYPE, "application/json")
                    .body(body.to_string());
            }

            match req.send().await {
                Ok(resp) => {
                    let status = resp.status();
                    let text = resp.text().await.unwrap_or_default();
                    if status.is_server_error() && attempt + 1 < max_attempts {
                        sleep(Duration::from_millis(350 * (attempt as u64 + 1))).await;
                        continue;
                    }
                    return Ok(HttpResult {
                        status: status.as_u16(),
                        body: text,
                        ok: status.is_success(),
                    });
                }
                Err(err) => {
                    last_err = Some(anyhow!("Network error: {}", err));
                    if attempt + 1 < max_attempts {
                        sleep(Duration::from_millis(400 * (attempt as u64 + 1))).await;
                        continue;
                    }
                }
            }
        }

        Err(last_err.unwrap_or_else(|| anyhow!("Request failed after retries")))
    }

    pub async fn download_bytes(&self, url: &str) -> Result<Vec<u8>> {
        let mut headers = header::HeaderMap::new();
        if let Ok(guard) = self.token.read() {
            if let Some(tok) = guard.as_ref() {
                if let Ok(val) = header::HeaderValue::from_str(&format!("Bearer {}", tok)) {
                    headers.insert(header::AUTHORIZATION, val);
                }
            }
        }
        if let Ok(guard) = self.nsfw_enabled.read() {
            if *guard {
                headers.insert("x-neyhra-nsfw", header::HeaderValue::from_static("1"));
            }
        }

        for attempt in 0..3 {
            match self.client.get(url).headers(headers.clone()).send().await {
                Ok(resp) if resp.status() == StatusCode::OK => {
                    let bytes = resp.bytes().await?;
                    return Ok(bytes.to_vec());
                }
                Ok(resp) if resp.status().is_server_error() && attempt < 2 => {
                    sleep(Duration::from_millis(300 * (attempt as u64 + 1))).await;
                }
                Ok(resp) => {
                    return Err(anyhow!("Image HTTP {}", resp.status()));
                }
                Err(e) if attempt < 2 => {
                    sleep(Duration::from_millis(350 * (attempt as u64 + 1))).await;
                    let _ = e;
                }
                Err(e) => return Err(anyhow!("Image download error: {}", e)),
            }
        }
        Err(anyhow!("Failed to download image"))
    }
}
