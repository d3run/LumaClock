//! `--export-icon <path>`: writes the 1024×1024 LumaClock app icon to a PNG.
//!
//! The PNG is the brand mark rendered from the same geometry that draws the
//! Settings brand header and the menu bar glyph, embedded at compile time so
//! the command works without a window or any AppKit/WebView setup.

use std::path::Path;

const APP_ICON_PNG: &[u8] = include_bytes!("../icons/icon-1024.png");

pub fn write_icon(path: &str) -> bool {
    let target = Path::new(path);
    if let Some(parent) = target.parent() {
        if !parent.as_os_str().is_empty() {
            let _ = std::fs::create_dir_all(parent);
        }
    }
    std::fs::write(target, APP_ICON_PNG).is_ok()
}
