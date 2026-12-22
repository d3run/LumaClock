//! `--diagnostics`: headless PASS/FAIL checks against the real app.
//!
//! Runs on an isolated data directory (see `lib::isolate_data_directory`), drives
//! the real windows, store, tray menu and deep-link handling, prints one line per
//! check and exits 0 when everything passes or 1 with the failing check names.

use crate::state::AppState;
use crate::store::Store;
use crate::tray;
use crate::window;
use lumaclock_core::{
    display, sample_date, AppLanguage, ClockBackgroundStyle, ClockColorSlot, ClockFontFamily,
    ClockFontWeight, ClockPositionGeometry, ClockPreferences, ClockScreenAnchor, ColorPalette,
    RGBAColor, SavedStyle, SavedStylePosition, SettingsTab,
};
use std::sync::mpsc;
use std::time::{Duration, Instant};
use tauri::{AppHandle, Manager, WebviewWindow};

fn sleep(ms: u64) {
    std::thread::sleep(Duration::from_millis(ms));
}

fn wait_until<F: Fn() -> bool>(timeout_ms: u64, condition: F) -> bool {
    let start = Instant::now();
    loop {
        if condition() {
            return true;
        }
        if start.elapsed() >= Duration::from_millis(timeout_ms) {
            return false;
        }
        sleep(25);
    }
}

fn wait_frontend(app: &AppHandle, label: &str, timeout_ms: u64) -> bool {
    wait_until(timeout_ms, || app.state::<AppState>().is_frontend_ready(label))
}

struct Report {
    lines: usize,
    failures: Vec<String>,
}

impl Report {
    fn check(&mut self, name: &str, condition: bool, detail: &str) {
        let mark = if condition { "PASS" } else { "FAIL" };
        if detail.is_empty() {
            println!("[{mark}] {name}");
        } else {
            println!("[{mark}] {name} — {detail}");
        }
        self.lines += 1;
        if !condition {
            self.failures.push(name.to_string());
        }
    }
}

#[derive(Clone, Copy, Debug)]
struct Frame {
    x: f64,
    y: f64,
    width: f64,
    height: f64,
}

fn describe(frame: Frame) -> String {
    format!(
        "x={:.1} y={:.1} w={:.1} h={:.1}",
        frame.x, frame.y, frame.width, frame.height
    )
}

fn scale_of(window: &WebviewWindow) -> f64 {
    let scale = window.scale_factor().unwrap_or(1.0);
    if scale > 0.0 {
        scale
    } else {
        1.0
    }
}

fn clock_frame(clock: &WebviewWindow) -> Frame {
    let scale = scale_of(clock);
    let position = clock
        .outer_position()
        .unwrap_or(tauri::PhysicalPosition::new(0, 0));
    let size = clock.outer_size().unwrap_or(tauri::PhysicalSize::new(0, 0));
    Frame {
        x: f64::from(position.x) / scale,
        y: f64::from(position.y) / scale,
        width: f64::from(size.width) / scale,
        height: f64::from(size.height) / scale,
    }
}

fn settings_frame(settings: &WebviewWindow) -> Frame {
    let scale = scale_of(settings);
    let position = settings
        .outer_position()
        .unwrap_or(tauri::PhysicalPosition::new(0, 0));
    let size = settings.inner_size().unwrap_or(tauri::PhysicalSize::new(0, 0));
    Frame {
        x: f64::from(position.x) / scale,
        y: f64::from(position.y) / scale,
        width: f64::from(size.width) / scale,
        height: f64::from(size.height) / scale,
    }
}

fn work_area(clock: &WebviewWindow) -> (f64, f64, f64, f64) {
    window::current_work_area_logical(clock)
}

fn fits_work_area(frame: Frame, work: (f64, f64, f64, f64)) -> bool {
    let (wx, wy, ww, wh) = work;
    frame.x >= wx - 1.5
        && frame.y >= wy - 1.5
        && frame.x + frame.width <= wx + ww + 1.5
        && frame.y + frame.height <= wy + wh + 1.5
}

fn prefs(app: &AppHandle) -> ClockPreferences {
    app.state::<AppState>()
        .store
        .lock()
        .unwrap()
        .preferences
        .clone()
}

/// Mutates the store and broadcasts the result like a real command would.
fn with_store<T>(app: &AppHandle, mutate: impl FnOnce(&mut Store) -> T) -> T {
    let value = {
        let state = app.state::<AppState>();
        let mut store = state.store.lock().unwrap();
        mutate(&mut store)
    };
    crate::commands::broadcast(app);
    value
}

fn menu_checked(summary: &[(String, bool)], title: &str) -> Option<bool> {
    summary
        .iter()
        .find(|(text, _)| text == title)
        .map(|(_, checked)| *checked)
}

#[cfg(target_os = "macos")]
struct ClockWindowFlags {
    borderless: bool,
    level: isize,
    status_level: isize,
    joins_all_spaces: bool,
    full_screen_auxiliary: bool,
    stationary: bool,
    ignores_cycle: bool,
    transparent: bool,
    no_shadow: bool,
    hides_on_deactivate: bool,
}

#[cfg(target_os = "macos")]
fn clock_window_flags(clock: &WebviewWindow) -> Option<ClockWindowFlags> {
    use objc2_app_kit::{
        NSStatusWindowLevel, NSWindow, NSWindowCollectionBehavior, NSWindowStyleMask,
    };
    let ptr = clock.ns_window().ok()? as usize;
    let (tx, rx) = mpsc::channel();
    clock
        .app_handle()
        .run_on_main_thread(move || {
            let flags = unsafe {
                let ns = &*(ptr as *const NSWindow);
                let mask = ns.styleMask();
                let behavior = ns.collectionBehavior();
                ClockWindowFlags {
                    borderless: !mask.contains(NSWindowStyleMask::Titled)
                        && !mask.contains(NSWindowStyleMask::Closable)
                        && !mask.contains(NSWindowStyleMask::Miniaturizable),
                    level: ns.level(),
                    status_level: NSStatusWindowLevel,
                    joins_all_spaces: behavior.contains(NSWindowCollectionBehavior::CanJoinAllSpaces),
                    full_screen_auxiliary: behavior
                        .contains(NSWindowCollectionBehavior::FullScreenAuxiliary),
                    stationary: behavior.contains(NSWindowCollectionBehavior::Stationary),
                    ignores_cycle: behavior.contains(NSWindowCollectionBehavior::IgnoresCycle),
                    transparent: !ns.isOpaque(),
                    no_shadow: !ns.hasShadow(),
                    hides_on_deactivate: ns.hidesOnDeactivate(),
                }
            };
            let _ = tx.send(flags);
        })
        .ok()?;
    rx.recv_timeout(Duration::from_secs(3)).ok()
}

pub fn run(app: AppHandle) {
    std::thread::spawn(move || {
        let mut report = Report {
            lines: 0,
            failures: Vec::new(),
        };
        run_checks(&app, &mut report);
        println!("----");
        if report.failures.is_empty() {
            println!("DIAGNOSTICS PASSED ({} checks)", report.lines);
            std::process::exit(0);
        } else {
            println!(
                "DIAGNOSTICS FAILED ({} of {} checks): {}",
                report.failures.len(),
                report.lines,
                report.failures.join(", ")
            );
            std::process::exit(1);
        }
    });
}

fn run_checks(app: &AppHandle, report: &mut Report) {
    let Some(clock) = app.get_webview_window(window::CLOCK_LABEL) else {
        report.check("app wired", false, "clock window missing");
        return;
    };
    let clock_ready = wait_frontend(app, window::CLOCK_LABEL, 8000);
    // The frontend measures the clock face and calls `resize_clock` right after it
    // loads; that first call is what places and shows the window.
    let placed = wait_until(3000, || clock.is_visible().unwrap_or(false));
    sleep(300);

    // ---- Window personality -------------------------------------------------
    report.check("clock frontend reports ready", clock_ready, "");
    report.check("clock window is placed and visible", placed, "");
    #[cfg(target_os = "macos")]
    {
        if let Some(flags) = clock_window_flags(&clock) {
            report.check("style mask is borderless", flags.borderless, "");
            report.check(
                "window level is statusBar",
                flags.level == flags.status_level,
                &format!("level={}", flags.level),
            );
            report.check("joins all Spaces", flags.joins_all_spaces, "");
            report.check("full-screen auxiliary", flags.full_screen_auxiliary, "");
            report.check("stationary on Space switches", flags.stationary, "");
            report.check("ignores window cycling", flags.ignores_cycle, "");
            report.check("transparent window background", flags.transparent, "");
            report.check("no system window shadow", flags.no_shadow, "");
            report.check(
                "hidesOnDeactivate is false",
                !flags.hides_on_deactivate,
                "",
            );
        } else {
            report.check("clock window flags readable", false, "");
        }
    }
    report.check(
        "window is visible",
        clock.is_visible().unwrap_or(false),
        "",
    );

    // ---- Initial geometry ---------------------------------------------------
    let initial_frame = clock_frame(&clock);
    let initial_work = work_area(&clock);
    report.check(
        "initial frame sits inside a visible screen frame",
        fits_work_area(initial_frame, initial_work),
        &describe(initial_frame),
    );
    report.check(
        "default clock is compact",
        initial_frame.width > 120.0
            && initial_frame.width < 280.0
            && initial_frame.height > 45.0
            && initial_frame.height < 110.0,
        &format!("size={:.1}x{:.1}", initial_frame.width, initial_frame.height),
    );
    {
        let p = prefs(app);
        report.check(
            "default prefs are 32pt Mist",
            (p.font_size - 32.0).abs() < 0.01 && p.preset_id.as_deref() == Some("mist"),
            "",
        );
    }

    // ---- Settings window ----------------------------------------------------
    window::show_settings_with_tab(app, Some(SettingsTab::Appearance));
    let settings = app.get_webview_window(window::SETTINGS_LABEL);
    let settings_ready = settings
        .as_ref()
        .map(|_| wait_frontend(app, window::SETTINGS_LABEL, 8000))
        .unwrap_or(false);
    sleep(350);
    if let Some(settings) = &settings {
        report.check("settings window exists", settings_ready, "");
        let frame = settings_frame(settings);
        report.check(
            "settings window uses the default 920x720 frame",
            (frame.width - 920.0).abs() < 1.0 && (frame.height - 720.0).abs() < 1.0,
            &describe(frame),
        );
        let title = settings.title().unwrap_or_default();
        report.check(
            "settings window title is English by default",
            title == "LumaClock Settings",
            &format!("title={title}"),
        );

        // Moving and resizing the window persists its frame.
        let before = settings_frame(settings);
        let target_x = before.x + 40.0;
        let target_y = before.y + 30.0;
        let _ = settings.set_size(tauri::Size::Logical(tauri::LogicalSize::new(900.0, 680.0)));
        let _ = settings.set_position(tauri::LogicalPosition::new(target_x, target_y));
        sleep(350);
        let after = settings_frame(settings);
        let saved = app.state::<AppState>().saved_settings_frame();
        let persisted = saved.is_some_and(|saved| {
            (saved.x - after.x).abs() < 2.0
                && (saved.y - after.y).abs() < 2.0
                && (saved.width - after.width).abs() < 2.0
                && (saved.height - after.height).abs() < 2.0
        });
        report.check(
            "moving or resizing settings persists its frame",
            persisted
                && (after.x - target_x).abs() < 2.0
                && (after.y - target_y).abs() < 2.0
                && (after.width - 900.0).abs() < 30.0
                && (after.height - 680.0).abs() < 40.0,
            &format!("frame={} saved={saved:?}", describe(after)),
        );
        report.check(
            "settings frame is stored in settings-window.json",
            crate::store::data_dir().join("settings-window.json").is_file(),
            "",
        );
    } else {
        report.check("settings window exists", false, "");
    }

    // ---- Font size change keeps the top-left corner anchored ----------------
    with_store(app, |store| {
        store.reset_to_defaults();
    });
    window::move_clock_to_anchor(app, ClockScreenAnchor::TopRight);
    sleep(300);
    let base = clock_frame(&clock);
    with_store(app, |store| {
        store.update_appearance(|prefs| prefs.font_size = 64.0);
    });
    let grew = wait_until(1800, || {
        clock_frame(&clock).width > base.width * 1.5
    });
    sleep(200);
    let doubled = clock_frame(&clock);
    let width_ratio = if base.width > 0.0 {
        doubled.width / base.width
    } else {
        0.0
    };
    report.check(
        "64pt layout roughly doubles width",
        grew && (width_ratio - 2.0).abs() < 0.15,
        &format!("ratio={width_ratio:.3}"),
    );
    report.check(
        "font size edit clears preset",
        prefs(app).preset_id.is_none(),
        "",
    );
    report.check(
        "font size change keeps top edge anchored",
        (doubled.y - base.y).abs() < 2.0,
        &format!("beforeTop={:.1} afterTop={:.1}", base.y, doubled.y),
    );
    report.check(
        "enlarged clock stays on screen",
        fits_work_area(doubled, work_area(&clock)),
        &describe(doubled),
    );

    with_store(app, |store| {
        store.reset_to_defaults();
    });
    let shrank = wait_until(1800, || {
        (clock_frame(&clock).width - base.width).abs() < 3.0
    });
    sleep(150);
    let restored = clock_frame(&clock);
    report.check(
        "reset restores default size",
        shrank
            && (restored.width - base.width).abs() < 3.0
            && (restored.height - base.height).abs() < 3.0,
        &format!("size={:.1}x{:.1}", restored.width, restored.height),
    );

    // ---- Reset position and the nine anchors --------------------------------
    window::move_clock_to_anchor(app, ClockScreenAnchor::TopRight);
    sleep(180);
    let reset_frame = clock_frame(&clock);
    let reset_work = work_area(&clock);
    let right_gap = reset_work.0 + reset_work.2 - (reset_frame.x + reset_frame.width);
    // Screen coordinates here are top-left based, so the distance from the top of
    // the work area is simply the clock's y minus the work area's y.
    let top_gap = reset_frame.y - reset_work.1;
    report.check(
        "reset position returns to top-right",
        (right_gap - 26.0).abs() < 2.0 && (top_gap - 26.0).abs() < 2.0,
        &format!(
            "rightGap={right_gap:.1} topGap={top_gap:.1} frame={} work=({:.1},{:.1},{:.1},{:.1})",
            describe(reset_frame),
            reset_work.0,
            reset_work.1,
            reset_work.2,
            reset_work.3
        ),
    );
    report.check(
        "reset position selects the top-right preset",
        window::current_placement(app).anchor == ClockScreenAnchor::TopRight,
        &format!("anchor={}", window::current_placement(app).anchor.as_str()),
    );

    {
        let mut mismatches: Vec<String> = Vec::new();
        for anchor in ClockScreenAnchor::ALL {
            window::move_clock_to_anchor(app, anchor);
            sleep(90);
            let frame = clock_frame(&clock);
            let work = work_area(&clock);
            let expected = ClockPositionGeometry::frame(
                anchor,
                frame.width,
                frame.height,
                work.0,
                work.1,
                work.2,
                work.3,
                ClockPositionGeometry::DEFAULT_MARGIN,
            );
            if (frame.x - expected.x).abs() > 1.5 || (frame.y - expected.y).abs() > 1.5 {
                mismatches.push(format!(
                    "{} at {} expected ({:.1},{:.1})",
                    anchor.as_str(),
                    describe(frame),
                    expected.x,
                    expected.y
                ));
            }
            let placement = window::current_placement(app).anchor;
            if placement != anchor {
                mismatches.push(format!(
                    "{} not tracked (current={})",
                    anchor.as_str(),
                    placement.as_str()
                ));
            }
        }
        report.check(
            "all nine preset positions land on target and are tracked",
            mismatches.is_empty(),
            &mismatches.join("; "),
        );
    }

    window::move_clock_to_anchor(app, ClockScreenAnchor::BottomLeft);
    sleep(120);
    {
        let frame = clock_frame(&clock);
        let saved = app.state::<AppState>().saved_position();
        let saved_ok = saved.is_some_and(|saved| {
            (saved.x - frame.x).abs() < 1.0 && (saved.y - frame.y).abs() < 1.0
        });
        report.check(
            "preset position is persisted",
            saved_ok && crate::store::data_dir().join("window.json").is_file(),
            &format!("saved={saved:?} frame={}", describe(frame)),
        );
    }

    // ---- Deep links ---------------------------------------------------------
    crate::handle_deep_link(app, "lumaclock://preset/neon");
    sleep(100);
    report.check(
        "deep link preset applies the preset",
        prefs(app).preset_id.as_deref() == Some("neon"),
        "",
    );
    crate::handle_deep_link(app, "lumaclock://preset/bogus");
    sleep(60);
    report.check(
        "unknown deep link leaves preferences untouched",
        prefs(app).preset_id.as_deref() == Some("neon"),
        "",
    );
    crate::handle_deep_link(app, "lumaclock://reset-position");
    sleep(120);
    report.check(
        "deep link reset-position returns to top-right",
        window::current_placement(app).anchor == ClockScreenAnchor::TopRight,
        "",
    );
    if let Some(settings) = &settings {
        let _ = settings.hide();
        sleep(120);
        crate::handle_deep_link(app, "lumaclock://settings");
        sleep(200);
        report.check(
            "deep link settings opens the settings window",
            settings.is_visible().unwrap_or(false),
            "",
        );
    }

    // ---- Quick menu ---------------------------------------------------------
    with_store(app, |store| {
        store.reset_to_defaults();
    });
    window::move_clock_to_anchor(app, ClockScreenAnchor::TopRight);
    sleep(120);
    {
        let summary = tray::menu_summary(app);
        let anchors = [
            ("Move to Top-Left", false),
            ("Move to Top-Center", false),
            ("Move to Top-Right", true),
            ("Move to Middle-Left", false),
            ("Move to Center", false),
            ("Move to Middle-Right", false),
            ("Move to Bottom-Left", false),
            ("Move to Bottom-Center", false),
            ("Move to Bottom-Right", false),
        ];
        let anchor_ok = anchors
            .iter()
            .all(|(title, checked)| menu_checked(&summary, title) == Some(*checked));
        report.check(
            "quick menu lists the nine preset positions with the active one checked",
            anchor_ok,
            &format!("entries={}", summary.len()),
        );
        let presets_ok = menu_checked(&summary, "Mist") == Some(true)
            && menu_checked(&summary, "Minimal") == Some(false)
            && menu_checked(&summary, "Neon") == Some(false)
            && menu_checked(&summary, "Ink") == Some(false);
        report.check(
            "quick menu lists presets with the active one checked",
            presets_ok,
            "",
        );
        let p = prefs(app);
        let toggles_ok = menu_checked(&summary, "Show Seconds") == Some(p.show_seconds)
            && menu_checked(&summary, "Blink Colon") == Some(p.blink_colon)
            && menu_checked(&summary, "Show Date") == Some(p.show_date)
            && menu_checked(&summary, "Lock Position") == Some(p.lock_position);
        // Flipping a toggle must be reflected the next time the menu is built.
        let previous_seconds = p.show_seconds;
        with_store(app, |store| {
            store.update_timing(|prefs| prefs.show_seconds = !previous_seconds);
        });
        sleep(60);
        let refreshed = tray::menu_summary(app);
        let live_ok = menu_checked(&refreshed, "Show Seconds") == Some(!previous_seconds);
        with_store(app, |store| {
            store.update_timing(|prefs| prefs.show_seconds = previous_seconds);
        });
        sleep(120);
        report.check(
            "quick menu ticks the live toggles",
            toggles_ok && live_ok,
            &format!(
                "seconds={:?} blink={:?} date={:?} lock={:?}",
                menu_checked(&summary, "Show Seconds"),
                menu_checked(&summary, "Blink Colon"),
                menu_checked(&summary, "Show Date"),
                menu_checked(&summary, "Lock Position")
            ),
        );
        report.check(
            "quick menu offers Open Settings and Quit",
            menu_checked(&summary, "Open Settings…").is_some()
                && menu_checked(&summary, "Quit LumaClock").is_some(),
            "",
        );
    }
    #[cfg(target_os = "macos")]
    {
        // The app menu is what makes ⌘, and ⌘Q work while Settings is focused.
        use tauri::menu::MenuItemKind;
        let menu = app.menu();
        let has_settings = menu
            .as_ref()
            .and_then(|menu| menu.items().ok())
            .is_some_and(|items| {
                items.iter().any(|item| match item {
                    MenuItemKind::Submenu(submenu) => submenu
                        .items()
                        .ok()
                        .is_some_and(|children| {
                            children.iter().any(|child| match child {
                                MenuItemKind::MenuItem(entry) => {
                                    entry.text().map(|text| text == "Settings…").unwrap_or(false)
                                }
                                _ => false,
                            })
                        }),
                    _ => false,
                })
            });
        report.check("macOS app menu offers Settings (⌘,)", has_settings, "");
    }

    // ---- Localization -------------------------------------------------------
    {
        let p = prefs(app);
        report.check(
            "default language is English",
            p.language == AppLanguage::English,
            "",
        );
    }
    with_store(app, |store| {
        store.update_timing(|prefs| {
            prefs.show_date = true;
            prefs.show_weekday = true;
        });
    });
    sleep(120);
    let sample = display(&sample_date(), &prefs(app));
    report.check(
        "English date format",
        sample.date_text.as_deref() == Some("Dec 21 · Mon"),
        &format!("date={}", sample.date_text.clone().unwrap_or_default()),
    );

    with_store(app, |store| {
        store.update_behavior(|prefs| prefs.language = AppLanguage::SimplifiedChinese);
    });
    sleep(220);
    let sample_zh = display(&sample_date(), &prefs(app));
    report.check(
        "Chinese date format",
        sample_zh.date_text.as_deref() == Some("12月21日 · 周一"),
        &format!("date={}", sample_zh.date_text.clone().unwrap_or_default()),
    );
    let zh_title = settings
        .as_ref()
        .and_then(|window| window.title().ok())
        .unwrap_or_default();
    report.check(
        "window title follows Chinese",
        zh_title == "LumaClock 设置",
        &format!("title={zh_title}"),
    );
    {
        let summary = tray::menu_summary(app);
        let zh_ok = menu_checked(&summary, "晨雾") == Some(true)
            && menu_checked(&summary, "霓虹") == Some(false)
            && menu_checked(&summary, "外观预设").is_some()
            && menu_checked(&summary, "移动到右上") == Some(true)
            && menu_checked(&summary, "显示秒") == Some(true);
        report.check("tray menu follows Chinese", zh_ok, "");
    }
    with_store(app, |store| {
        store.reset_to_defaults();
    });
    sleep(120);
    {
        let p = prefs(app);
        report.check(
            "reset to defaults keeps chosen language",
            p.language == AppLanguage::SimplifiedChinese && (p.font_size - 32.0).abs() < 0.01,
            "",
        );
    }
    with_store(app, |store| {
        store.update_behavior(|prefs| prefs.language = AppLanguage::English);
    });
    sleep(220);
    let en_title = settings
        .as_ref()
        .and_then(|window| window.title().ok())
        .unwrap_or_default();
    report.check(
        "window title returns to English",
        en_title == "LumaClock Settings",
        &format!("title={en_title}"),
    );

    // ---- Custom color history ----------------------------------------------
    with_store(app, |store| {
        store.reset_to_defaults();
    });
    let custom_text = RGBAColor::from_hex(0x12AB34, 1.0);
    with_store(app, |store| {
        store.update_appearance(|prefs| prefs.text_color = custom_text);
        store.remember_recent_color(custom_text, ClockColorSlot::Text);
    });
    report.check(
        "custom text color appended to recents",
        prefs(app).recent_text_colors == vec![custom_text],
        "",
    );
    with_store(app, |store| {
        store.remember_recent_color(RGBAColor::from_hex(0xFFFFFF, 1.0), ClockColorSlot::Text);
    });
    report.check(
        "built-in swatch is not duplicated in recents",
        prefs(app).recent_text_colors == vec![custom_text],
        "",
    );
    let custom_background = RGBAColor::from_hex(0x203040, 1.0);
    with_store(app, |store| {
        store.remember_recent_color(custom_background, ClockColorSlot::Background);
    });
    {
        let p = prefs(app);
        report.check(
            "text and background histories stay separate",
            p.recent_text_colors == vec![custom_text]
                && p.recent_background_colors == vec![custom_background],
            "",
        );
    }
    let mut generated: Vec<RGBAColor> = Vec::new();
    with_store(app, |store| {
        for index in 0..25u32 {
            let color = RGBAColor::from_hex(0x100000 + index * 0x010101, 1.0);
            generated.push(color);
            store.remember_recent_color(color, ClockColorSlot::Text);
        }
    });
    let expected_window = generated[generated.len() - 20..].to_vec();
    {
        let p = prefs(app);
        report.check(
            "recents keep only the latest 20",
            p.recent_text_colors.len() == 20 && p.recent_text_colors == expected_window,
            &format!("count={}", p.recent_text_colors.len()),
        );
    }
    let revived = generated[8];
    with_store(app, |store| {
        store.remember_recent_color(revived, ClockColorSlot::Text);
    });
    {
        let p = prefs(app);
        let last = p.recent_text_colors.last().copied();
        report.check(
            "re-picking a saved color moves it to the end",
            p.recent_text_colors.len() == 20
                && last == Some(revived)
                && !p.recent_text_colors[..p.recent_text_colors.len() - 1].contains(&revived),
            "",
        );
    }
    let recents_before_reset = prefs(app).recent_text_colors;
    with_store(app, |store| {
        store.reset_to_defaults();
    });
    {
        let p = prefs(app);
        report.check(
            "reset keeps custom color history",
            p.recent_text_colors == recents_before_reset
                && recents_before_reset.len() == 20
                && p.recent_background_colors == vec![custom_background]
                && p.preset_id.as_deref() == Some("mist"),
            "",
        );
    }
    let removal_target = prefs(app).recent_text_colors[3];
    let current_text = prefs(app).text_color;
    with_store(app, |store| {
        store.remove_recent_color(removal_target, ClockColorSlot::Text);
    });
    {
        let p = prefs(app);
        report.check(
            "removing a saved color drops only that swatch",
            p.recent_text_colors.len() == 19
                && !p.recent_text_colors.contains(&removal_target)
                && p.text_color == current_text,
            "",
        );
    }
    with_store(app, |store| {
        store.remove_recent_color(ColorPalette::text_colors()[0], ClockColorSlot::Text);
    });
    report.check(
        "built-in palette is complete and cannot be removed",
        prefs(app).recent_text_colors.len() == 19
            && ColorPalette::text_colors().len() == 22
            && ColorPalette::background_colors().len() == 18,
        "",
    );
    // The color in use stays pinned in its row: its swatch cannot be removed.
    let active_recent = prefs(app).recent_text_colors[0];
    let previous_text = prefs(app).text_color;
    with_store(app, |store| {
        store.update_appearance(|prefs| prefs.text_color = active_recent);
    });
    let removed_active = with_store(app, |store| {
        store.remove_recent_color(active_recent, ClockColorSlot::Text)
    });
    {
        let p = prefs(app);
        report.check(
            "the active color cannot be removed from recents",
            !removed_active
                && p.recent_text_colors.len() == 19
                && p.recent_text_colors.contains(&active_recent)
                && p.text_color == active_recent,
            "",
        );
    }
    with_store(app, |store| {
        store.update_appearance(|prefs| prefs.text_color = previous_text);
    });
    with_store(app, |store| {
        store.update_behavior(|prefs| prefs.language = AppLanguage::English);
    });

    // ---- System fonts -------------------------------------------------------
    let (installed_count, system_pick, available_weights) = {
        let state = app.state::<AppState>();
        let store = state.store.lock().unwrap();
        let families = store.fonts.families();
        let pick = if store.fonts.is_available("Menlo") {
            "Menlo".to_string()
        } else {
            families
                .first()
                .cloned()
                .unwrap_or_else(|| "Helvetica".to_string())
        };
        let weights = store.fonts.available_weights(&pick);
        (families.len(), pick, weights)
    };
    report.check(
        "system font catalog lists installed families",
        installed_count > 20,
        &format!("count={installed_count}"),
    );
    with_store(app, |store| {
        store.reset_to_defaults();
    });
    with_store(app, |store| {
        store.select_system_font(&system_pick);
    });
    sleep(200);
    {
        let p = prefs(app);
        report.check(
            "selecting a system font overrides the preset family",
            p.custom_font_family.as_deref() == Some(system_pick.as_str())
                && p.uses_system_font()
                && p.preset_id.is_none(),
            "",
        );
        report.check(
            "chosen system font is remembered for quick switching",
            p.recent_system_fonts.contains(&system_pick)
                && p.recent_system_fonts.last().map(String::as_str) == Some(system_pick.as_str()),
            &format!("recents={:?}", p.recent_system_fonts),
        );
    }
    with_store(app, |store| {
        store.remove_recent_font(&system_pick);
    });
    {
        let p = prefs(app);
        report.check(
            "removing a recent font keeps the active font",
            !p.recent_system_fonts.contains(&system_pick)
                && p.custom_font_family.as_deref() == Some(system_pick.as_str()),
            "",
        );
    }
    {
        let p = prefs(app);
        report.check(
            "weight is one the system font ships with",
            available_weights.contains(&p.font_weight),
            &format!("weight={}", p.font_weight.as_str()),
        );
    }
    with_store(app, |store| {
        store.set_font_weight(ClockFontWeight::Light);
    });
    {
        let p = prefs(app);
        let weights = app
            .state::<AppState>()
            .store
            .lock()
            .unwrap()
            .fonts
            .available_weights(&system_pick);
        report.check(
            "weight edits stay inside the system font's faces",
            weights.contains(&p.font_weight),
            "",
        );
    }
    with_store(app, |store| {
        store.apply_preset("neon");
    });
    sleep(220);
    {
        let p = prefs(app);
        report.check(
            "applying a preset returns to its curated font",
            p.custom_font_family.is_none()
                && !p.uses_system_font()
                && p.font_family == ClockFontFamily::Rounded,
            "",
        );
    }
    with_store(app, |store| {
        store.reset_to_defaults();
    });
    window::move_clock_to_anchor(app, ClockScreenAnchor::TopRight);
    sleep(150);

    // ---- Saved styles -------------------------------------------------------
    with_store(app, |store| {
        store.reset_to_defaults();
    });
    window::move_clock_to_anchor(app, ClockScreenAnchor::TopRight);
    sleep(150);
    {
        // Shift the clock a little so the saved position is distinct from top-right.
        let frame = clock_frame(&clock);
        window::set_clock_frame(app, frame.width, frame.height, frame.x - 80.0, frame.y + 30.0);
        sleep(120);
    }
    let style_text_color = RGBAColor::from_hex(0xFF8A3D, 1.0);
    with_store(app, |store| {
        store.update_appearance(|prefs| {
            prefs.text_color = style_text_color;
            prefs.font_family = ClockFontFamily::Georgia;
            prefs.font_weight = ClockFontWeight::Bold;
            prefs.font_size = 40.0;
            prefs.letter_spacing = 1.4;
            prefs.background_style = ClockBackgroundStyle::Solid;
            prefs.background_color = RGBAColor::from_hex(0x1F2A36, 1.0);
            prefs.background_opacity = 0.9;
            prefs.corner_radius = 12.0;
            prefs.glow = 0.35;
        });
        store.select_system_font(&system_pick);
    });
    sleep(280);
    let saved_origin = window::current_clock_origin(app)
        .unwrap_or(SavedStylePosition::new(0.0, 0.0));
    let saved_style: Option<SavedStyle> = with_store(app, |store| {
        store.save_current_style("  Sunset  ", Some(saved_origin))
    });
    sleep(140);
    {
        let p = prefs(app);
        let style = saved_style.as_ref();
        report.check(
            "saving the current look creates a selected style",
            style.is_some_and(|style| {
                style.name == "Sunset"
                    && p.saved_styles.len() == 1
                    && p.active_style_id.as_deref() == Some(style.id.as_str())
                    && p.preset_id.is_none()
            }),
            &format!("styles={}", p.saved_styles.len()),
        );
        report.check(
            "saved style captures colors, font, size and position",
            style.is_some_and(|style| {
                style.text_color == style_text_color
                    && style.font_family == ClockFontFamily::Georgia
                    && style.custom_font_family.as_deref() == Some(system_pick.as_str())
                    && (style.font_size - 40.0).abs() < 0.01
                    && style.position == Some(saved_origin)
            }),
            &format!("font={:?}", style.map(|style| style.font_family)),
        );
    }
    with_store(app, |store| {
        store.apply_preset("neon");
    });
    sleep(200);
    {
        let p = prefs(app);
        report.check(
            "choosing a curated preset deselects the saved style",
            p.active_style_id.is_none() && p.preset_id.as_deref() == Some("neon"),
            "",
        );
    }
    window::move_clock_to_anchor(app, ClockScreenAnchor::BottomLeft);
    sleep(120);
    let Some(style_to_apply) = saved_style.clone() else {
        report.check("saved style available", false, "");
        return;
    };
    with_store(app, |store| {
        store.apply_style(&style_to_apply.id);
    });
    if let Some(position) = style_to_apply.position {
        window::restore_clock_position(app, position);
    }
    sleep(300);
    {
        let p = prefs(app);
        let frame = clock_frame(&clock);
        report.check(
            "applying the saved style restores the whole look",
            p.text_color == style_text_color
                && p.font_family == ClockFontFamily::Georgia
                && p.custom_font_family.as_deref() == Some(system_pick.as_str())
                && p.background_style == ClockBackgroundStyle::Solid
                && (p.font_size - 40.0).abs() < 0.01
                && (p.glow - 0.35).abs() < 0.001
                && p.active_style_id.as_deref() == Some(style_to_apply.id.as_str())
                && p.preset_id.is_none(),
            "",
        );
        report.check(
            "applying the saved style restores its position",
            (frame.x - saved_origin.x).abs() < 2.0 && (frame.y - saved_origin.y).abs() < 2.0,
            &format!(
                "frame={} saved=({:.1},{:.1})",
                describe(frame),
                saved_origin.x,
                saved_origin.y
            ),
        );
    }
    {
        let summary = tray::menu_summary(app);
        report.check(
            "quick menu lists saved styles with the active one checked",
            menu_checked(&summary, "Sunset") == Some(true)
                && menu_checked(&summary, "Neon") == Some(false),
            "",
        );
    }
    with_store(app, |store| {
        store.rename_style(&style_to_apply.id, "  Dusk  ");
    });
    {
        let p = prefs(app);
        report.check(
            "saved style can be renamed",
            p.saved_styles.first().map(|style| style.name.as_str()) == Some("Dusk")
                && p.saved_styles
                    .iter()
                    .find(|style| p.active_style_id.as_deref() == Some(style.id.as_str()))
                    .map(|style| style.name.as_str())
                    == Some("Dusk"),
            "",
        );
    }
    with_store(app, |store| {
        store.update_appearance(|prefs| {
            prefs.glow = 0.6;
            prefs.text_color = RGBAColor::from_hex(0x33D1FF, 1.0);
        });
    });
    let updated_in_place = with_store(app, |store| {
        store.update_style(&style_to_apply.id, Some(saved_origin))
    });
    {
        let p = prefs(app);
        let refreshed = p.saved_styles.first();
        report.check(
            "saved style can be updated in place with the current look",
            updated_in_place
                && p.saved_styles.len() == 1
                && refreshed.map(|style| style.name.as_str()) == Some("Dusk")
                && refreshed.map(|style| style.id.as_str()) == Some(style_to_apply.id.as_str())
                && refreshed.is_some_and(|style| (style.glow - 0.6).abs() < 0.001)
                && refreshed.is_some_and(|style| style.text_color == RGBAColor::from_hex(0x33D1FF, 1.0))
                && p.active_style_id.as_deref() == Some(style_to_apply.id.as_str())
                && p.preset_id.is_none(),
            &format!("glow={:.2}", refreshed.map(|style| style.glow).unwrap_or(-1.0)),
        );
    }
    with_store(app, |store| {
        store.update_appearance(|prefs| prefs.glow = 0.1);
    });
    {
        let p = prefs(app);
        report.check(
            "editing after applying a saved style marks the look custom",
            p.active_style_id.is_none() && p.preset_id.is_none(),
            "",
        );
    }
    with_store(app, |store| {
        store.delete_style(&style_to_apply.id);
    });
    {
        let p = prefs(app);
        report.check(
            "deleting the active saved style keeps the current look",
            p.saved_styles.is_empty()
                && p.active_style_id.is_none()
                && (p.glow - 0.1).abs() < 0.001,
            "",
        );
    }
    with_store(app, |store| {
        store.save_current_style("Keep Me", None);
        store.reset_to_defaults();
    });
    sleep(120);
    {
        let p = prefs(app);
        report.check(
            "reset to defaults keeps saved styles",
            p.saved_styles
                .iter()
                .map(|style| style.name.as_str())
                .collect::<Vec<_>>()
                == vec!["Keep Me"]
                && p.preset_id.as_deref() == Some("mist"),
            "",
        );
    }
    if let Some(style) = prefs(app).saved_styles.first().cloned() {
        with_store(app, |store| {
            store.delete_style(&style.id);
            store.reset_to_defaults();
        });
    }
    window::move_clock_to_anchor(app, ClockScreenAnchor::TopRight);
    sleep(150);

    // ---- Time formatting ----------------------------------------------------
    let formatter = display(&sample_date(), &prefs(app));
    report.check(
        "sample formats as 19:22:27",
        formatter.hour == "19" && formatter.minute == "22" && formatter.second == "27",
        &format!("{formatter:?}"),
    );
}
