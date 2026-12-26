use url::Url;

pub const DEFAULT_BASE_URL: &str = "https://comic.neyhraplayground.my.id";

/// Menormalkan URL relatif (`/media/u/...`, `/media/ch/...`, `/api/img?...`, `//...`)
/// menjadi URL absolut terhadap `base_url` NeyhraComic.
pub fn normalize_url(raw: &str, base_url: &str) -> String {
    let trimmed = raw.trim();
    if trimmed.is_empty() {
        return String::new();
    }
    if trimmed.starts_with("data:") {
        return trimmed.to_string();
    }
    if trimmed.starts_with("http://") || trimmed.starts_with("https://") {
        return trimmed.to_string();
    }
    if trimmed.starts_with("//") {
        return format!("https:{}", trimmed);
    }

    let clean_base = if base_url.trim().is_empty() {
        DEFAULT_BASE_URL
    } else {
        base_url.trim().trim_end_matches('/')
    };

    if trimmed.starts_with('/') {
        return format!("{}{}", clean_base, trimmed);
    }

    match Url::parse(&format!("{}/", clean_base)).and_then(|b| b.join(trimmed)) {
        Ok(joined) => joined.to_string(),
        Err(_) => format!("{}/{}", clean_base, trimmed.trim_start_matches('/')),
    }
}

/// Membangun endpoint API absolut dari path relatif (mis. `/api/home`).
pub fn build_api_url(path: &str, base_url: &str) -> String {
    if path.starts_with("http://") || path.starts_with("https://") {
        return path.to_string();
    }
    let clean_base = if base_url.trim().is_empty() {
        DEFAULT_BASE_URL
    } else {
        base_url.trim().trim_end_matches('/')
    };
    if path.starts_with('/') {
        format!("{}{}", clean_base, path)
    } else {
        format!("{}/{}", clean_base, path)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_normalize_relative_paths() {
        assert_eq!(
            normalize_url("/media/u/avatar_1.gif", DEFAULT_BASE_URL),
            "https://comic.neyhraplayground.my.id/media/u/avatar_1.gif"
        );
        assert_eq!(
            normalize_url("/api/img?u=abc", DEFAULT_BASE_URL),
            "https://comic.neyhraplayground.my.id/api/img?u=abc"
        );
        assert_eq!(
            normalize_url("https://cdn.example.com/a.webp", DEFAULT_BASE_URL),
            "https://cdn.example.com/a.webp"
        );
    }
}
