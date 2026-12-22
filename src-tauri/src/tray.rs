use crate::state::AppState;
use crate::window;
use lumaclock_core::{AppLanguage, ClockPreset, ClockScreenAnchor};
use tauri::image::Image;
use tauri::menu::{
    CheckMenuItem, IsMenuItem, Menu, MenuItem, PredefinedMenuItem, Submenu,
};
use tauri::tray::{MouseButton, MouseButtonState, TrayIconBuilder, TrayIconEvent};
use tauri::{AppHandle, Manager};

fn tr(lang: AppLanguage, en: &str, zh: &str) -> String {
    match lang {
        AppLanguage::English => en.to_string(),
        AppLanguage::SimplifiedChinese => zh.to_string(),
    }
}

fn preset_name(lang: AppLanguage, id: &str) -> String {
    let (en, zh) = match id {
        "mist" => ("Mist", "晨雾"),
        "minimal" => ("Minimal", "极简"),
        "amber" => ("Amber", "暖阳"),
        "neon" => ("Neon", "霓虹"),
        "paper" => ("Paper", "纸感"),
        "ink" => ("Ink", "墨黑"),
        _ => (id, id),
    };
    tr(lang, en, zh)
}

fn anchor_name(lang: AppLanguage, anchor: ClockScreenAnchor) -> String {
    let (en, zh) = match anchor {
        ClockScreenAnchor::TopLeft => ("Top-Left", "左上"),
        ClockScreenAnchor::TopCenter => ("Top-Center", "中上"),
        ClockScreenAnchor::TopRight => ("Top-Right", "右上"),
        ClockScreenAnchor::MiddleLeft => ("Middle-Left", "左中"),
        ClockScreenAnchor::Center => ("Center", "中间"),
        ClockScreenAnchor::MiddleRight => ("Middle-Right", "右中"),
        ClockScreenAnchor::BottomLeft => ("Bottom-Left", "左下"),
        ClockScreenAnchor::BottomCenter => ("Bottom-Center", "中下"),
        ClockScreenAnchor::BottomRight => ("Bottom-Right", "右下"),
    };
    tr(lang, en, zh)
}

pub fn build_menu(app: &AppHandle) -> tauri::Result<Menu<tauri::Wry>> {
    let state = app.state::<AppState>();
    let prefs = state.store.lock().unwrap().preferences.clone();
    let lang = prefs.language;

    let open = MenuItem::with_id(
        app,
        "open-settings",
        tr(lang, "Open Settings…", "打开设置…"),
        true,
        None::<&str>,
    )?;
    let sep1 = PredefinedMenuItem::separator(app)?;

    // Appearance presets + saved styles
    let mut preset_items: Vec<MenuItem<tauri::Wry>> = Vec::new();
    for preset in ClockPreset::all() {
        preset_items.push(MenuItem::with_id(
            app,
            format!("preset:{}", preset.id),
            preset_name(lang, preset.id),
            true,
            None::<&str>,
        )?);
    }
    if !prefs.saved_styles.is_empty() {
        for style in &prefs.saved_styles {
            preset_items.push(MenuItem::with_id(
                app,
                format!("style:{}", style.id),
                style.name.clone(),
                true,
                None::<&str>,
            )?);
        }
    }
    let preset_refs: Vec<&dyn IsMenuItem<tauri::Wry>> = preset_items
        .iter()
        .map(|item| item as &dyn IsMenuItem<tauri::Wry>)
        .collect();
    let presets_submenu = Submenu::with_id_and_items(
        app,
        "appearance-presets",
        tr(lang, "Appearance Presets", "外观预设"),
        true,
        &preset_refs,
    )?;

    // Toggles
    let show_seconds = CheckMenuItem::with_id(
        app,
        "toggle-seconds",
        tr(lang, "Show Seconds", "显示秒"),
        true,
        prefs.show_seconds,
        None::<&str>,
    )?;
    let blink_colon = CheckMenuItem::with_id(
        app,
        "toggle-blink",
        tr(lang, "Blink Colon", "冒号闪烁"),
        true,
        prefs.blink_colon,
        None::<&str>,
    )?;
    let show_date = CheckMenuItem::with_id(
        app,
        "toggle-date",
        tr(lang, "Show Date", "显示日期"),
        true,
        prefs.show_date,
        None::<&str>,
    )?;
    let lock_position = CheckMenuItem::with_id(
        app,
        "toggle-lock",
        tr(lang, "Lock Position", "锁定位置"),
        true,
        prefs.lock_position,
        None::<&str>,
    )?;

    // Position submenu
    let mut anchor_items: Vec<MenuItem<tauri::Wry>> = Vec::new();
    for anchor in ClockScreenAnchor::ALL {
        let label = tr(
            lang,
            &format!("Move to {}", anchor_name(lang, anchor)),
            &format!("移动到{}", anchor_name(lang, anchor)),
        );
        anchor_items.push(MenuItem::with_id(
            app,
            format!("anchor:{}", anchor.as_str()),
            label,
            true,
            None::<&str>,
        )?);
    }
    let anchor_refs: Vec<&dyn IsMenuItem<tauri::Wry>> = anchor_items
        .iter()
        .map(|item| item as &dyn IsMenuItem<tauri::Wry>)
        .collect();
    let position_submenu = Submenu::with_id_and_items(
        app,
        "move-to-position",
        tr(lang, "Move to Position", "移动到位置"),
        true,
        &anchor_refs,
    )?;

    let sep2 = PredefinedMenuItem::separator(app)?;
    let quit = MenuItem::with_id(
        app,
        "quit",
        tr(lang, "Quit LumaClock", "退出 LumaClock"),
        true,
        None::<&str>,
    )?;

    Menu::with_items(
        app,
        &[
            &open,
            &sep1,
            &presets_submenu,
            &show_seconds,
            &blink_colon,
            &show_date,
            &lock_position,
            &position_submenu,
            &sep2,
            &quit,
        ],
    )
}

pub fn setup_tray(app: &AppHandle) -> tauri::Result<()> {
    let lang = app.state::<AppState>().store.lock().unwrap().preferences.language;
    let icon = Image::from_bytes(include_bytes!("../icons/32x32.png"))?;
    TrayIconBuilder::with_id("main")
        .icon(icon)
        .tooltip(tr(
            lang,
            "LumaClock · Click to open Settings, right-click for quick menu",
            "LumaClock · 点击打开设置，右键打开快捷菜单",
        ))
        .menu(&build_menu(app)?)
        .show_menu_on_left_click(false)
        .on_tray_icon_event(|tray, event| {
            if let TrayIconEvent::Click {
                button: MouseButton::Left,
                button_state: MouseButtonState::Up,
                ..
            } = event
            {
                window::show_settings(tray.app_handle());
            }
        })
        .build(app)?;
    Ok(())
}

pub fn refresh(app: &AppHandle) {
    if let Some(tray) = app.tray_by_id("main") {
        if let Ok(menu) = build_menu(app) {
            let _ = tray.set_menu(Some(menu));
        }
    }
}

pub fn handle_menu_event(app: &AppHandle, id: &str) {
    if id == "open-settings" {
        window::show_settings(app);
        return;
    }
    if id == "quit" {
        app.exit(0);
        return;
    }
    if let Some(preset_id) = id.strip_prefix("preset:") {
        app.state::<AppState>().store.lock().unwrap().apply_preset(preset_id);
        crate::commands::broadcast(app);
        return;
    }
    if let Some(style_id) = id.strip_prefix("style:") {
        let style = app.state::<AppState>().store.lock().unwrap().apply_style(style_id);
        if let Some(style) = style {
            if let Some(position) = style.position {
                window::restore_clock_position(app, position);
            }
        }
        crate::commands::broadcast(app);
        return;
    }
    if let Some(anchor_id) = id.strip_prefix("anchor:") {
        if let Some(anchor) = ClockScreenAnchor::parse(anchor_id) {
            window::move_clock_to_anchor(app, anchor);
        }
        return;
    }
    let changed = match id {
        "toggle-seconds" => {
            let current = app.state::<AppState>().store.lock().unwrap().preferences.show_seconds;
            app.state::<AppState>()
                .store
                .lock()
                .unwrap()
                .update_timing(|prefs| prefs.show_seconds = !current)
        }
        "toggle-blink" => {
            let current = app.state::<AppState>().store.lock().unwrap().preferences.blink_colon;
            app.state::<AppState>()
                .store
                .lock()
                .unwrap()
                .update_timing(|prefs| prefs.blink_colon = !current)
        }
        "toggle-date" => {
            let current = app.state::<AppState>().store.lock().unwrap().preferences.show_date;
            app.state::<AppState>()
                .store
                .lock()
                .unwrap()
                .update_timing(|prefs| prefs.show_date = !current)
        }
        "toggle-lock" => {
            let current = app.state::<AppState>().store.lock().unwrap().preferences.lock_position;
            app.state::<AppState>()
                .store
                .lock()
                .unwrap()
                .update_behavior(|prefs| prefs.lock_position = !current)
        }
        _ => false,
    };
    if changed {
        crate::commands::broadcast(app);
    }
}
