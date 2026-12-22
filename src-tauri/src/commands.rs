use crate::state::AppState;
use crate::tray;
use crate::window;
use lumaclock_core::{
    AppLanguage, ClockBackgroundStyle, ClockFontFamily, ClockFontWeight, ClockPreferences,
    ClockPreset, ClockScreenAnchor, ColorPalette, RGBAColor, RGBInput,
};
use serde::Serialize;
use tauri::{AppHandle, Emitter, Manager, State, WebviewWindow};
use tauri_plugin_autostart::ManagerExt;

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct PresetInfo {
    pub id: String,
    pub template: ClockPreferences,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct FontFamilyInfo {
    pub id: String,
    pub css_stack: String,
    pub weights: Vec<String>,
}

#[derive(Debug, Clone, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct Bootstrap {
    pub preferences: ClockPreferences,
    pub fonts: Vec<String>,
    pub version: String,
    pub platform: String,
    pub autostart: bool,
    pub presets: Vec<PresetInfo>,
    pub text_colors: Vec<RGBAColor>,
    pub background_colors: Vec<RGBAColor>,
    pub font_families: Vec<FontFamilyInfo>,
}

/// Emits the updated preferences to every window, refreshes the tray menu and
/// reapplies the native glass effect.
pub fn broadcast(app: &AppHandle) -> ClockPreferences {
    let preferences = {
        app.state::<AppState>()
            .store
            .lock()
            .unwrap()
            .preferences
            .clone()
    };
    let _ = app.emit("preferences-changed", &preferences);
    tray::refresh(app);
    window::apply_effects_for_preferences(app, &preferences);
    window::update_settings_title(app, preferences.language);
    preferences
}

/// Called by each frontend once its bootstrap data is loaded and rendered.
/// Automation modes (`--diagnostics`, `--render`) wait on this before acting.
#[tauri::command]
pub fn frontend_ready(window: WebviewWindow, state: State<'_, AppState>) {
    state.mark_frontend_ready(window.label());
}

fn current(app: &AppHandle) -> ClockPreferences {
    app.state::<AppState>()
        .store
        .lock()
        .unwrap()
        .preferences
        .clone()
}

#[tauri::command]
pub fn get_bootstrap(app: AppHandle, state: State<'_, AppState>) -> Bootstrap {
    let (preferences, fonts) = {
        let store = state.store.lock().unwrap();
        (store.preferences.clone(), store.fonts.families().to_vec())
    };
    Bootstrap {
        preferences,
        fonts,
        version: app.package_info().version.to_string(),
        platform: std::env::consts::OS.to_string(),
        autostart: app.autolaunch().is_enabled().unwrap_or(false),
        presets: ClockPreset::all()
            .into_iter()
            .map(|preset| PresetInfo {
                id: preset.id.to_string(),
                template: preset.template,
            })
            .collect(),
        text_colors: ColorPalette::text_colors(),
        background_colors: ColorPalette::background_colors(),
        font_families: ClockFontFamily::ALL
            .iter()
            .map(|family| FontFamilyInfo {
                id: family.as_str().to_string(),
                css_stack: family.css_stack().to_string(),
                weights: family
                    .available_weights()
                    .iter()
                    .map(|weight| weight.as_str().to_string())
                    .collect(),
            })
            .collect(),
    }
}

#[tauri::command]
pub fn get_font_weights(state: State<'_, AppState>, family: String) -> Vec<String> {
    let store = state.store.lock().unwrap();
    store
        .fonts
        .available_weights(&family)
        .into_iter()
        .map(|w| w.as_str().to_string())
        .collect()
}

#[tauri::command]
pub fn set_color(
    app: AppHandle,
    state: State<'_, AppState>,
    slot: String,
    hex: String,
    remember: bool,
) -> ClockPreferences {
    let Some(slot) = crate::store::Store::parse_slot(&slot) else {
        return current(&app);
    };
    let Some(color) = RGBInput::color_hex(&hex) else {
        return current(&app);
    };
    {
        let mut store = state.store.lock().unwrap();
        store.set_color(slot, color, remember);
    }
    broadcast(&app)
}

#[tauri::command]
pub fn remove_recent_color(
    app: AppHandle,
    state: State<'_, AppState>,
    slot: String,
    hex: String,
) -> ClockPreferences {
    let Some(slot) = crate::store::Store::parse_slot(&slot) else {
        return current(&app);
    };
    if let Some(color) = RGBAColor::from_hex_string(&hex) {
        state.store.lock().unwrap().remove_recent_color(color, slot);
    }
    broadcast(&app)
}

#[tauri::command]
pub fn set_font_family(
    app: AppHandle,
    state: State<'_, AppState>,
    family: String,
) -> ClockPreferences {
    if let Some(family) = ClockFontFamily::parse(&family) {
        state.store.lock().unwrap().set_font_family(family);
    }
    broadcast(&app)
}

#[tauri::command]
pub fn set_font_weight(
    app: AppHandle,
    state: State<'_, AppState>,
    weight: String,
) -> ClockPreferences {
    if let Some(weight) = ClockFontWeight::parse(&weight) {
        state.store.lock().unwrap().set_font_weight(weight);
    }
    broadcast(&app)
}

#[tauri::command]
pub fn set_font_size(
    app: AppHandle,
    state: State<'_, AppState>,
    size: f64,
) -> ClockPreferences {
    state
        .store
        .lock()
        .unwrap()
        .update_appearance(|prefs| prefs.font_size = size);
    broadcast(&app)
}

#[tauri::command]
pub fn set_letter_spacing(
    app: AppHandle,
    state: State<'_, AppState>,
    value: f64,
) -> ClockPreferences {
    state
        .store
        .lock()
        .unwrap()
        .update_appearance(|prefs| prefs.letter_spacing = value);
    broadcast(&app)
}

#[tauri::command]
pub fn set_background_style(
    app: AppHandle,
    state: State<'_, AppState>,
    style: String,
) -> ClockPreferences {
    if let Some(style) = ClockBackgroundStyle::parse(&style) {
        state.store.lock().unwrap().set_background_style(style);
    }
    broadcast(&app)
}

#[tauri::command]
pub fn set_background_opacity(
    app: AppHandle,
    state: State<'_, AppState>,
    value: f64,
) -> ClockPreferences {
    state
        .store
        .lock()
        .unwrap()
        .update_appearance(|prefs| prefs.background_opacity = value);
    broadcast(&app)
}

#[tauri::command]
pub fn set_corner_radius(
    app: AppHandle,
    state: State<'_, AppState>,
    value: f64,
) -> ClockPreferences {
    state
        .store
        .lock()
        .unwrap()
        .update_appearance(|prefs| prefs.corner_radius = value);
    broadcast(&app)
}

#[tauri::command]
pub fn set_drop_shadow(
    app: AppHandle,
    state: State<'_, AppState>,
    value: f64,
) -> ClockPreferences {
    state
        .store
        .lock()
        .unwrap()
        .update_appearance(|prefs| prefs.drop_shadow = value);
    broadcast(&app)
}

#[tauri::command]
pub fn set_glow(app: AppHandle, state: State<'_, AppState>, value: f64) -> ClockPreferences {
    state
        .store
        .lock()
        .unwrap()
        .update_appearance(|prefs| prefs.glow = value);
    broadcast(&app)
}

#[tauri::command]
pub fn set_clock_opacity(
    app: AppHandle,
    state: State<'_, AppState>,
    value: f64,
) -> ClockPreferences {
    state
        .store
        .lock()
        .unwrap()
        .update_behavior(|prefs| prefs.clock_opacity = value);
    broadcast(&app)
}

#[tauri::command]
pub fn set_lock_position(
    app: AppHandle,
    state: State<'_, AppState>,
    locked: bool,
) -> ClockPreferences {
    state
        .store
        .lock()
        .unwrap()
        .update_behavior(|prefs| prefs.lock_position = locked);
    broadcast(&app)
}

#[tauri::command]
pub fn set_use_24_hour(
    app: AppHandle,
    state: State<'_, AppState>,
    enabled: bool,
) -> ClockPreferences {
    state
        .store
        .lock()
        .unwrap()
        .update_timing(|prefs| prefs.use_24_hour = enabled);
    broadcast(&app)
}

#[tauri::command]
pub fn set_show_seconds(
    app: AppHandle,
    state: State<'_, AppState>,
    enabled: bool,
) -> ClockPreferences {
    state
        .store
        .lock()
        .unwrap()
        .update_timing(|prefs| prefs.show_seconds = enabled);
    broadcast(&app)
}

#[tauri::command]
pub fn set_blink_colon(
    app: AppHandle,
    state: State<'_, AppState>,
    enabled: bool,
) -> ClockPreferences {
    state
        .store
        .lock()
        .unwrap()
        .update_timing(|prefs| prefs.blink_colon = enabled);
    broadcast(&app)
}

#[tauri::command]
pub fn set_show_date(
    app: AppHandle,
    state: State<'_, AppState>,
    enabled: bool,
) -> ClockPreferences {
    state
        .store
        .lock()
        .unwrap()
        .update_timing(|prefs| prefs.show_date = enabled);
    broadcast(&app)
}

#[tauri::command]
pub fn set_show_weekday(
    app: AppHandle,
    state: State<'_, AppState>,
    enabled: bool,
) -> ClockPreferences {
    state
        .store
        .lock()
        .unwrap()
        .update_timing(|prefs| prefs.show_weekday = enabled);
    broadcast(&app)
}

#[tauri::command]
pub fn set_language(
    app: AppHandle,
    state: State<'_, AppState>,
    language: String,
) -> ClockPreferences {
    if let Some(language) = AppLanguage::parse(&language) {
        state
            .store
            .lock()
            .unwrap()
            .update_behavior(|prefs| prefs.language = language);
    }
    broadcast(&app)
}

#[tauri::command]
pub fn select_preset(app: AppHandle, state: State<'_, AppState>, id: String) -> ClockPreferences {
    state.store.lock().unwrap().apply_preset(&id);
    broadcast(&app)
}

#[tauri::command]
pub fn apply_saved_style(
    app: AppHandle,
    state: State<'_, AppState>,
    id: String,
) -> ClockPreferences {
    let style = state.store.lock().unwrap().apply_style(&id);
    if let Some(style) = style {
        if let Some(position) = style.position {
            window::restore_clock_position(&app, position);
        }
    }
    broadcast(&app)
}

#[tauri::command]
pub fn save_style(
    app: AppHandle,
    state: State<'_, AppState>,
    name: String,
) -> ClockPreferences {
    let position = window::current_clock_origin(&app);
    state.store.lock().unwrap().save_current_style(&name, position);
    broadcast(&app)
}

#[tauri::command]
pub fn update_style(
    app: AppHandle,
    state: State<'_, AppState>,
    id: String,
) -> ClockPreferences {
    let position = window::current_clock_origin(&app);
    state.store.lock().unwrap().update_style(&id, position);
    broadcast(&app)
}

#[tauri::command]
pub fn rename_style(
    app: AppHandle,
    state: State<'_, AppState>,
    id: String,
    name: String,
) -> ClockPreferences {
    state.store.lock().unwrap().rename_style(&id, &name);
    broadcast(&app)
}

#[tauri::command]
pub fn delete_style(
    app: AppHandle,
    state: State<'_, AppState>,
    id: String,
) -> ClockPreferences {
    state.store.lock().unwrap().delete_style(&id);
    broadcast(&app)
}

#[tauri::command]
pub fn select_system_font(
    app: AppHandle,
    state: State<'_, AppState>,
    family: String,
) -> ClockPreferences {
    state.store.lock().unwrap().select_system_font(&family);
    broadcast(&app)
}

#[tauri::command]
pub fn clear_system_font(app: AppHandle, state: State<'_, AppState>) -> ClockPreferences {
    state.store.lock().unwrap().clear_system_font();
    broadcast(&app)
}

#[tauri::command]
pub fn remember_recent_font(
    app: AppHandle,
    state: State<'_, AppState>,
    family: String,
) -> ClockPreferences {
    state.store.lock().unwrap().remember_recent_font(&family);
    broadcast(&app)
}

#[tauri::command]
pub fn remove_recent_font(
    app: AppHandle,
    state: State<'_, AppState>,
    family: String,
) -> ClockPreferences {
    state.store.lock().unwrap().remove_recent_font(&family);
    broadcast(&app)
}

#[tauri::command]
pub fn reset_defaults(app: AppHandle, state: State<'_, AppState>) -> ClockPreferences {
    state.store.lock().unwrap().reset_to_defaults();
    broadcast(&app)
}

#[tauri::command]
pub fn move_clock(app: AppHandle, anchor: String) -> bool {
    match ClockScreenAnchor::parse(&anchor) {
        Some(anchor) => window::move_clock_to_anchor(&app, anchor),
        None => false,
    }
}

#[tauri::command]
pub fn reset_clock_position(app: AppHandle) -> bool {
    window::move_clock_to_anchor(&app, ClockScreenAnchor::TopRight)
}

#[tauri::command]
pub fn get_clock_origin(app: AppHandle) -> Option<lumaclock_core::SavedStylePosition> {
    window::current_clock_origin(&app)
}

#[tauri::command]
pub fn resize_clock(app: AppHandle, width: f64, height: f64) {
    window::resize_clock(&app, width, height);
}

#[tauri::command]
pub fn resize_clock_frame(app: AppHandle, width: f64, height: f64, x: f64, y: f64) {
    window::set_clock_frame(&app, width, height, x, y);
}

#[tauri::command]
pub fn get_clock_placement(app: AppHandle) -> window::ClockPlacement {
    window::current_placement(&app)
}

/// Called by the clock after a native edge drag finishes scaling the font size.
#[tauri::command]
pub fn commit_clock_resize(
    app: AppHandle,
    state: State<'_, AppState>,
    font_size: f64,
) -> ClockPreferences {
    state
        .store
        .lock()
        .unwrap()
        .update_appearance(|prefs| prefs.font_size = font_size);
    if let Some(origin) = window::current_clock_origin(&app) {
        state.set_position(origin);
    }
    broadcast(&app)
}

#[tauri::command]
pub fn start_clock_drag(window: WebviewWindow) -> Result<(), String> {
    window.start_dragging().map_err(|e| e.to_string())
}

#[tauri::command]
pub fn get_autostart(app: AppHandle) -> bool {
    app.autolaunch().is_enabled().unwrap_or(false)
}

#[tauri::command]
pub fn set_autostart(app: AppHandle, enabled: bool) -> bool {
    let result = if enabled {
        app.autolaunch().enable()
    } else {
        app.autolaunch().disable()
    };
    match result {
        Ok(()) => app.autolaunch().is_enabled().unwrap_or(enabled),
        Err(_) => app.autolaunch().is_enabled().unwrap_or(!enabled),
    }
}

#[tauri::command]
pub fn show_clock_menu(window: WebviewWindow) -> Result<(), String> {
    let app = window.app_handle();
    let menu = tray::build_menu(app).map_err(|e| e.to_string())?;
    window.popup_menu(&menu).map_err(|e| e.to_string())
}

#[tauri::command]
pub fn open_settings(app: AppHandle) {
    window::show_settings(&app);
}

#[tauri::command]
pub fn quit_app(app: AppHandle) {
    app.exit(0);
}
