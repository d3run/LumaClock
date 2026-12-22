//! `--render <dir>`: renders the Settings window and the floating clock face
//! to PNGs without needing screen-capture permission. Used for visual QA in
//! headless environments and for documentation screenshots.
//!
//! macOS only: snapshots are taken from the real WKWebView.

use std::path::PathBuf;
use tauri::AppHandle;

pub fn run(app: AppHandle, directory: String) {
    #[cfg(target_os = "macos")]
    {
        tauri::async_runtime::spawn(async move {
            macos::run(app, directory).await;
        });
    }
    #[cfg(not(target_os = "macos"))]
    {
        let _ = (app, directory);
        println!("RENDER FAILED: --render is only supported on macOS");
        std::process::exit(1);
    }
}

#[cfg(target_os = "macos")]
mod macos {
    use super::*;
    use crate::commands;
    use crate::state::AppState;
    use crate::window;
    use block2::RcBlock;
    use lumaclock_core::{
        AppLanguage, ClockBackgroundStyle, ClockFontFamily, ClockFontWeight, RGBAColor,
        SettingsTab,
    };
    use objc2::MainThreadMarker;
    use objc2_app_kit::{NSBitmapImageFileType, NSBitmapImageRep, NSImage};
    use objc2_foundation::{NSDictionary, NSError};
    use objc2_web_kit::{WKSnapshotConfiguration, WKWebView};
    use std::path::Path;
    use std::sync::{mpsc, Arc, Mutex};
    use std::time::{Duration, Instant};
    use tauri::utils::Theme;
    use tauri::{AppHandle, Manager, WebviewWindow};

    fn sleep(ms: u64) {
        std::thread::sleep(Duration::from_millis(ms));
    }

    fn wait_frontend(app: &AppHandle, label: &str, timeout_ms: u64) -> bool {
        let start = Instant::now();
        while start.elapsed() < Duration::from_millis(timeout_ms) {
            if app.state::<AppState>().is_frontend_ready(label) {
                return true;
            }
            sleep(40);
        }
        false
    }

    fn png_bytes(image: &NSImage) -> Option<Vec<u8>> {
        unsafe {
            let tiff = image.TIFFRepresentation()?;
            let rep = NSBitmapImageRep::imageRepWithData(&tiff)?;
            let properties = NSDictionary::new();
            let data = rep.representationUsingType_properties(NSBitmapImageFileType::PNG, &properties)?;
            Some(data.to_vec())
        }
    }

    /// Snapshots a webview to a PNG file using `WKWebView.takeSnapshot`.
    fn snapshot(window: &WebviewWindow, path: &Path) -> bool {
        let (tx, rx) = mpsc::channel::<Option<Vec<u8>>>();
        let sender = Arc::new(Mutex::new(tx));
        let sender_in_block = sender.clone();
        let result = window.with_webview(move |webview| unsafe {
            let wk: &WKWebView = &*(webview.inner() as *const WKWebView);
            let mtm = MainThreadMarker::new_unchecked();
            let config = WKSnapshotConfiguration::new(mtm);
            let handler = RcBlock::new(move |image: *mut NSImage, _error: *mut NSError| {
                let bytes = if image.is_null() {
                    None
                } else {
                    png_bytes(&*image)
                };
                if let Ok(tx) = sender_in_block.lock() {
                    let _ = tx.send(bytes);
                }
            });
            wk.takeSnapshotWithConfiguration_completionHandler(Some(&config), &handler);
        });
        if let Err(err) = result {
            println!("  snapshot error: {err}");
            return false;
        }
        match rx.recv_timeout(Duration::from_secs(8)) {
            Ok(Some(bytes)) => std::fs::write(path, bytes).is_ok(),
            _ => false,
        }
    }

    struct Renderer {
        app: AppHandle,
        directory: PathBuf,
        failures: usize,
    }

    impl Renderer {
        fn snapshot_named(&mut self, window: &WebviewWindow, name: &str) {
            sleep(360);
            let ok = snapshot(window, &self.directory.join(format!("{name}.png")));
            println!(
                "{} {name}",
                if ok { "RENDERED" } else { "RENDER FAILED" }
            );
            if !ok {
                self.failures += 1;
            }
        }

        fn mutate<F: FnOnce(&mut crate::store::Store)>(&self, mutate: F) {
            {
                let state = self.app.state::<AppState>();
                let mut store = state.store.lock().unwrap();
                mutate(&mut store);
            }
            commands::broadcast(&self.app);
        }

        fn select_tab(&self, settings: &WebviewWindow, tab: SettingsTab) {
            let index = SettingsTab::ALL
                .iter()
                .position(|entry| *entry == tab)
                .unwrap_or(0);
            let _ = settings.eval(format!(
                "(() => {{ const tabs = document.querySelectorAll('.sidebar-tab'); if (tabs[{index}]) tabs[{index}].click(); }})();"
            ));
            sleep(280);
        }

        fn set_theme(&self, settings: &WebviewWindow, theme: Theme) {
            let _ = settings.set_theme(Some(theme));
            sleep(240);
        }
    }

    pub async fn run(app: AppHandle, directory: String) {
        let directory = PathBuf::from(directory);
        if let Err(err) = std::fs::create_dir_all(&directory) {
            println!("RENDER FAILED: {err}");
            std::process::exit(1);
        }
        let Some(settings) = app.get_webview_window(window::SETTINGS_LABEL) else {
            println!("RENDER FAILED: missing settings window");
            std::process::exit(1);
        };
        if !wait_frontend(&app, window::SETTINGS_LABEL, 8000) {
            println!("RENDER FAILED: settings frontend did not load");
            std::process::exit(1);
        }
        sleep(450);

        let mut renderer = Renderer {
            app: app.clone(),
            directory,
            failures: 0,
        };

        // Dark appearance, English (default), all four tabs with the Mist preset.
        renderer.set_theme(&settings, Theme::Dark);
        renderer.mutate(|store| {
            store.reset_to_defaults();
            store.update_behavior(|prefs| prefs.language = AppLanguage::English);
            // Seed a little font history so the Typography snapshot shows the recent chips.
            for family in ["Menlo", "Georgia", "Avenir Next"] {
                if store.fonts.is_available(family) {
                    store.remember_recent_font(family);
                }
            }
            // Seed two saved styles so the Appearance snapshots show the My Styles row.
            store.update_appearance(|prefs| {
                prefs.text_color = RGBAColor::from_hex(0xFFB86B, 1.0);
                prefs.font_family = ClockFontFamily::AvenirNext;
                prefs.font_weight = ClockFontWeight::Semibold;
                prefs.background_style = ClockBackgroundStyle::Glass;
                prefs.background_color = RGBAColor::from_hex(0x1B1F2A, 1.0);
                prefs.background_opacity = 0.6;
                prefs.corner_radius = 18.0;
                prefs.glow = 0.25;
            });
            store.save_current_style("Sunset", None);
            store.update_appearance(|prefs| {
                prefs.text_color = RGBAColor::from_hex(0x7FE7FF, 1.0);
                prefs.font_family = ClockFontFamily::Mono;
                prefs.font_weight = ClockFontWeight::Bold;
                prefs.background_style = ClockBackgroundStyle::Transparent;
                prefs.glow = 0.4;
            });
            store.save_current_style("Ocean", None);
            store.reset_to_defaults();
        });
        sleep(320);

        for tab in SettingsTab::ALL {
            renderer.select_tab(&settings, tab);
            renderer.snapshot_named(&settings, &format!("en-dark-{}", tab.as_str()));
        }

        // Preset showcase: Ink switches the preview to the light desktop backdrop,
        // Neon shows the glow on the dark backdrop.
        renderer.mutate(|store| {
            store.apply_preset("ink");
        });
        sleep(300);
        renderer.select_tab(&settings, SettingsTab::Appearance);
        renderer.snapshot_named(&settings, "en-dark-appearance-ink");

        renderer.mutate(|store| {
            store.apply_preset("neon");
        });
        sleep(300);
        renderer.select_tab(&settings, SettingsTab::Appearance);
        renderer.snapshot_named(&settings, "en-dark-appearance-neon");

        // Light appearance with Ink so both the chrome and the light preview are visible.
        renderer.set_theme(&settings, Theme::Light);
        renderer.mutate(|store| {
            store.apply_preset("ink");
        });
        sleep(300);
        renderer.select_tab(&settings, SettingsTab::Appearance);
        renderer.snapshot_named(&settings, "en-light-appearance-ink");
        renderer.select_tab(&settings, SettingsTab::General);
        renderer.snapshot_named(&settings, "en-light-general");

        // Simplified Chinese, dark appearance.
        renderer.set_theme(&settings, Theme::Dark);
        renderer.mutate(|store| {
            store.reset_to_defaults();
            store.update_behavior(|prefs| prefs.language = AppLanguage::SimplifiedChinese);
        });
        sleep(320);
        for tab in SettingsTab::ALL {
            renderer.select_tab(&settings, tab);
            renderer.snapshot_named(&settings, &format!("zh-dark-{}", tab.as_str()));
        }
        renderer.mutate(|store| {
            store.apply_preset("ink");
        });
        sleep(300);
        renderer.select_tab(&settings, SettingsTab::Appearance);
        renderer.snapshot_named(&settings, "zh-dark-appearance-ink");

        // Floating clock snapshots: the real clock window.
        let _ = settings.hide();
        sleep(280);
        let Some(clock) = app.get_webview_window(window::CLOCK_LABEL) else {
            println!("RENDER FAILED: missing clock window");
            std::process::exit(1);
        };
        if !wait_frontend(&app, window::CLOCK_LABEL, 5000) {
            println!("RENDER FAILED: clock frontend did not load");
            std::process::exit(1);
        }
        for id in ["mist", "minimal", "amber", "neon", "paper", "ink"] {
            renderer.mutate(|store| {
                store.apply_preset(id);
            });
            sleep(420);
            renderer.snapshot_named(&clock, &format!("panel-{id}"));
        }

        // 12-hour clock with a date row exercises the meridiem baseline alignment
        // and the secondary date line in both languages.
        renderer.mutate(|store| {
            store.reset_to_defaults();
            store.update_appearance(|prefs| {
                prefs.background_style = ClockBackgroundStyle::Solid;
                prefs.background_color = RGBAColor::from_hex(0x241F1B, 1.0);
                prefs.background_opacity = 0.94;
                prefs.corner_radius = 12.0;
                prefs.text_color = RGBAColor::from_hex(0xF4E7D3, 1.0);
            });
            store.update_timing(|prefs| {
                prefs.use_24_hour = false;
                prefs.show_date = true;
                prefs.show_weekday = true;
                prefs.blink_colon = false;
            });
        });
        for (language, name) in [
            (AppLanguage::English, "en"),
            (AppLanguage::SimplifiedChinese, "zh"),
        ] {
            renderer.mutate(|store| {
                store.update_behavior(|prefs| prefs.language = language);
            });
            sleep(420);
            renderer.snapshot_named(&clock, &format!("panel-date-12h-{name}"));
        }

        let _ = settings.set_theme(None);
        println!(
            "RENDER DONE: {} failures={}",
            renderer.directory.display(),
            renderer.failures
        );
        std::process::exit(if renderer.failures == 0 { 0 } else { 1 });
    }
}
