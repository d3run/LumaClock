use crate::state::{AppState, SettingsWindowFrame};
use lumaclock_core::{
    AppLanguage, ClockBackgroundStyle, ClockPositionGeometry, ClockPreferences,
    ClockScreenAnchor, SavedStylePosition, SettingsTab,
};
use std::sync::atomic::Ordering;
use tauri::{
    AppHandle, Emitter, LogicalPosition, LogicalSize, Manager, Monitor, Size, WebviewUrl,
    WebviewWindow, WebviewWindowBuilder,
};

pub const CLOCK_LABEL: &str = "clock";
pub const SETTINGS_LABEL: &str = "settings";

const INITIAL_WIDTH: f64 = 280.0;
const INITIAL_HEIGHT: f64 = 96.0;

/// Logical screen rectangle in top-left coordinates (points), matching the
/// coordinate space `set_position(LogicalPosition)` and the core geometry use.
#[derive(Clone, Copy, Debug)]
struct ScreenRect {
    x: f64,
    y: f64,
    width: f64,
    height: f64,
}

impl ScreenRect {
    const FALLBACK: Self = Self {
        x: 0.0,
        y: 0.0,
        width: 1440.0,
        height: 900.0,
    };

    fn intersection_area(&self, other: &Self) -> f64 {
        let width = (self.x + self.width).min(other.x + other.width) - self.x.max(other.x);
        let height = (self.y + self.height).min(other.y + other.height) - self.y.max(other.y);
        if width > 0.0 && height > 0.0 {
            width * height
        } else {
            0.0
        }
    }
}

fn monitor_frame(monitor: &Monitor) -> ScreenRect {
    let scale = monitor.scale_factor();
    let scale = if scale > 0.0 { scale } else { 1.0 };
    let position = monitor.position();
    let size = monitor.size();
    ScreenRect {
        x: f64::from(position.x) / scale,
        y: f64::from(position.y) / scale,
        width: f64::from(size.width) / scale,
        height: f64::from(size.height) / scale,
    }
}

fn monitor_work_area(monitor: &Monitor) -> ScreenRect {
    let scale = monitor.scale_factor();
    let scale = if scale > 0.0 { scale } else { 1.0 };
    let work = monitor.work_area();
    let width = f64::from(work.size.width) / scale;
    let height = f64::from(work.size.height) / scale;
    if width > 0.0 && height > 0.0 {
        ScreenRect {
            x: f64::from(work.position.x) / scale,
            y: f64::from(work.position.y) / scale,
            width,
            height,
        }
    } else {
        monitor_frame(monitor)
    }
}

/// Work area of the primary display (the one with the menu bar / taskbar).
fn primary_work_area(window: &WebviewWindow) -> ScreenRect {
    window
        .primary_monitor()
        .ok()
        .flatten()
        .map(|monitor| monitor_work_area(&monitor))
        .unwrap_or(ScreenRect::FALLBACK)
}

/// Work area of the display the clock currently occupies. Only meaningful once
/// the window is visible; hidden windows may report an unrelated display.
fn current_work_area(window: &WebviewWindow) -> ScreenRect {
    window
        .current_monitor()
        .ok()
        .flatten()
        .map(|monitor| monitor_work_area(&monitor))
        .unwrap_or_else(|| primary_work_area(window))
}

/// Logical work area `(x, y, width, height)` of the display the clock occupies.
pub fn current_work_area_logical(window: &WebviewWindow) -> (f64, f64, f64, f64) {
    let rect = current_work_area(window);
    (rect.x, rect.y, rect.width, rect.height)
}

fn anchor_origin(
    work: ScreenRect,
    anchor: ClockScreenAnchor,
    width: f64,
    height: f64,
) -> SavedStylePosition {
    let frame = ClockPositionGeometry::frame(
        anchor,
        width,
        height,
        work.x,
        work.y,
        work.width,
        work.height,
        ClockPositionGeometry::DEFAULT_MARGIN,
    );
    SavedStylePosition::new(frame.x, frame.y)
}

fn clamp_origin(
    origin: SavedStylePosition,
    width: f64,
    height: f64,
    work: ScreenRect,
) -> SavedStylePosition {
    let width = width.min(work.width);
    let height = height.min(work.height);
    let x = origin.x.max(work.x).min(work.x + work.width - width);
    let y = origin.y.max(work.y).min(work.y + work.height - height);
    SavedStylePosition::new(x, y)
}

/// Default spot for a clock with no usable saved origin: top-right of the
/// primary display's work area.
fn default_origin(window: &WebviewWindow, width: f64, height: f64) -> SavedStylePosition {
    anchor_origin(
        primary_work_area(window),
        ClockScreenAnchor::TopRight,
        width,
        height,
    )
}

/// Moves a saved origin onto the display it overlaps most and clamps it inside
/// that display's usable area. Returns `None` when the saved origin lies on no
/// connected display (for example after a monitor was unplugged), so the caller
/// can fall back to the default spot.
fn on_screen_origin(
    window: &WebviewWindow,
    saved: SavedStylePosition,
    width: f64,
    height: f64,
) -> Option<SavedStylePosition> {
    let monitors = window.available_monitors().ok()?;
    if monitors.is_empty() {
        let work = primary_work_area(window);
        return Some(clamp_origin(saved, width, height, work));
    }
    let rect = ScreenRect {
        x: saved.x,
        y: saved.y,
        width,
        height,
    };
    let mut best: Option<(f64, ScreenRect)> = None;
    for monitor in &monitors {
        let area = monitor_frame(monitor).intersection_area(&rect);
        if area > 0.0 && best.map_or(true, |(best_area, _)| area > best_area) {
            best = Some((area, monitor_work_area(monitor)));
        }
    }
    let (_, work) = best?;
    Some(clamp_origin(saved, width, height, work))
}

/// Logical size of the clock window.
fn window_size(window: &WebviewWindow) -> (f64, f64) {
    let scale = window.scale_factor().unwrap_or(1.0);
    let scale = if scale > 0.0 { scale } else { 1.0 };
    window
        .inner_size()
        .map(|size| (f64::from(size.width) / scale, f64::from(size.height) / scale))
        .unwrap_or((INITIAL_WIDTH, INITIAL_HEIGHT))
}

pub fn create_clock_window(app: &AppHandle) -> tauri::Result<WebviewWindow> {
    let window = WebviewWindowBuilder::new(
        app,
        CLOCK_LABEL,
        WebviewUrl::App("index.html?view=clock".into()),
    )
    .title("LumaClock")
    .inner_size(INITIAL_WIDTH, INITIAL_HEIGHT)
    .decorations(false)
    .transparent(true)
    .shadow(false)
    .always_on_top(true)
    .resizable(true)
    .maximizable(false)
    .minimizable(false)
    .closable(false)
    .skip_taskbar(true)
    .focused(false)
    .visible_on_all_workspaces(true)
    .accept_first_mouse(true)
    .visible(false)
    .build()?;

    crate::platform::configure_clock_window(&window);

    // The window stays hidden at its creation spot until the frontend reports
    // its measured size via `resize_clock`, which places and shows it in one go.
    Ok(window)
}

/// Title of the Settings window in the active interface language.
pub fn settings_window_title(language: AppLanguage) -> &'static str {
    match language {
        AppLanguage::English => "LumaClock Settings",
        AppLanguage::SimplifiedChinese => "LumaClock 设置",
    }
}

const SETTINGS_DEFAULT_WIDTH: f64 = 920.0;
const SETTINGS_DEFAULT_HEIGHT: f64 = 720.0;
const SETTINGS_MIN_WIDTH: f64 = 860.0;
const SETTINGS_MIN_HEIGHT: f64 = 620.0;

fn settings_url(tab: SettingsTab) -> String {
    match tab {
        SettingsTab::Appearance => "index.html?view=settings".to_string(),
        other => format!("index.html?view=settings&tab={}", other.as_str()),
    }
}

/// Clamps a saved Settings frame into the work area of the display it overlaps
/// most. Returns `None` when the frame is not meaningfully visible on any display.
fn on_screen_frame(window: &WebviewWindow, frame: SettingsWindowFrame) -> Option<SettingsWindowFrame> {
    let rect = ScreenRect {
        x: frame.x,
        y: frame.y,
        width: frame.width,
        height: frame.height,
    };
    let monitors = window.available_monitors().ok().unwrap_or_default();
    let work = if monitors.is_empty() {
        primary_work_area(window)
    } else {
        let mut best: Option<(f64, ScreenRect)> = None;
        for monitor in &monitors {
            let area = monitor_frame(monitor).intersection_area(&rect);
            if area > 0.0 && best.map_or(true, |(best_area, _)| area > best_area) {
                best = Some((area, monitor_work_area(monitor)));
            }
        }
        best?.1
    };
    let overlap_width = (frame.x + frame.width).min(work.x + work.width) - frame.x.max(work.x);
    let overlap_height = (frame.y + frame.height).min(work.y + work.height) - frame.y.max(work.y);
    if overlap_width < 160.0 || overlap_height < 120.0 {
        return None;
    }
    let width = frame.width.clamp(SETTINGS_MIN_WIDTH, work.width);
    let height = frame.height.clamp(SETTINGS_MIN_HEIGHT, work.height);
    let x = frame.x.max(work.x).min(work.x + work.width - width);
    let y = frame.y.max(work.y).min(work.y + work.height - height);
    Some(SettingsWindowFrame {
        x,
        y,
        width,
        height,
    })
}

pub fn create_settings_window(
    app: &AppHandle,
    tab: SettingsTab,
    language: AppLanguage,
) -> tauri::Result<WebviewWindow> {
    let window = WebviewWindowBuilder::new(
        app,
        SETTINGS_LABEL,
        WebviewUrl::App(settings_url(tab).into()),
    )
    .title(settings_window_title(language))
    .inner_size(SETTINGS_DEFAULT_WIDTH, SETTINGS_DEFAULT_HEIGHT)
    .min_inner_size(SETTINGS_MIN_WIDTH, SETTINGS_MIN_HEIGHT)
    .resizable(true)
    .center()
    .build()?;
    if let Some(frame) = app
        .state::<AppState>()
        .saved_settings_frame()
        .and_then(|frame| on_screen_frame(&window, frame))
    {
        let _ = window.set_size(Size::Logical(LogicalSize::new(frame.width, frame.height)));
        let _ = window.set_position(LogicalPosition::new(frame.x, frame.y));
    }
    Ok(window)
}

pub fn show_settings(app: &AppHandle) {
    show_settings_with_tab(app, None);
}

/// Shows the Settings window, optionally selecting a tab (creating the window
/// with that tab when it does not exist yet).
pub fn show_settings_with_tab(app: &AppHandle, tab: Option<SettingsTab>) {
    if let Some(window) = app.get_webview_window(SETTINGS_LABEL) {
        let _ = window.unminimize();
        let _ = window.show();
        let _ = window.set_focus();
        if let Some(tab) = tab {
            let _ = window.emit("select-tab", tab.as_str());
        }
        return;
    }
    let language = app
        .state::<AppState>()
        .store
        .lock()
        .unwrap()
        .preferences
        .language;
    if let Ok(window) = create_settings_window(app, tab.unwrap_or_default(), language) {
        let _ = window.set_focus();
    }
}

/// Updates the Settings window title after a language change.
pub fn update_settings_title(app: &AppHandle, language: AppLanguage) {
    if let Some(window) = app.get_webview_window(SETTINGS_LABEL) {
        let _ = window.set_title(settings_window_title(language));
    }
}

/// Persists the Settings window's current frame after a move or resize. The
/// origin is the outer top-left corner; the size is the inner (content) size so
/// restoring it never accumulates title bar height.
pub fn record_settings_frame(app: &AppHandle) {
    let Some(window) = app.get_webview_window(SETTINGS_LABEL) else {
        return;
    };
    let scale = window.scale_factor().unwrap_or(1.0);
    let scale = if scale > 0.0 { scale } else { 1.0 };
    let (Ok(position), Ok(size)) = (window.outer_position(), window.inner_size()) else {
        return;
    };
    let frame = SettingsWindowFrame {
        x: f64::from(position.x) / scale,
        y: f64::from(position.y) / scale,
        width: f64::from(size.width) / scale,
        height: f64::from(size.height) / scale,
    };
    if frame.width < 100.0 || frame.height < 100.0 {
        return;
    }
    app.state::<AppState>().set_settings_frame(frame);
}

/// The clock's current top-left origin in logical screen coordinates.
pub fn current_clock_origin(app: &AppHandle) -> Option<SavedStylePosition> {
    let window = app.get_webview_window(CLOCK_LABEL)?;
    let scale = window.scale_factor().unwrap_or(1.0);
    let scale = if scale > 0.0 { scale } else { 1.0 };
    let position = window.outer_position().ok()?;
    Some(SavedStylePosition::new(
        f64::from(position.x) / scale,
        f64::from(position.y) / scale,
    ))
}

/// Moves the clock to one of the nine preset spots on the display it currently
/// occupies, so with multiple displays it never jumps to another screen.
pub fn move_clock_to_anchor(app: &AppHandle, anchor: ClockScreenAnchor) -> bool {
    let Some(window) = app.get_webview_window(CLOCK_LABEL) else {
        return false;
    };
    let (width, height) = window_size(&window);
    let origin = anchor_origin(current_work_area(&window), anchor, width, height);
    let _ = window.set_position(LogicalPosition::new(origin.x, origin.y));
    app.state::<AppState>().set_position(origin);
    true
}

/// Moves the clock back to a saved style's position, clamped to the usable area
/// of the display it lands on.
pub fn restore_clock_position(app: &AppHandle, position: SavedStylePosition) -> bool {
    let Some(window) = app.get_webview_window(CLOCK_LABEL) else {
        return false;
    };
    let (width, height) = window_size(&window);
    let origin = on_screen_origin(&window, position, width, height)
        .unwrap_or_else(|| default_origin(&window, width, height));
    let _ = window.set_position(LogicalPosition::new(origin.x, origin.y));
    app.state::<AppState>().set_position(origin);
    true
}

/// Called by the clock frontend after it has measured its natural size. On the first
/// call the window is placed at its saved origin or the primary display's top-right;
/// later calls (font size changes from Settings) keep the top-left corner fixed.
pub fn resize_clock(app: &AppHandle, width: f64, height: f64) {
    let Some(window) = app.get_webview_window(CLOCK_LABEL) else {
        return;
    };
    let width = width.max(40.0);
    let height = height.max(20.0);
    let _ = window.set_size(Size::Logical(LogicalSize::new(width, height)));

    let state = app.state::<AppState>();
    if !state.placed.swap(true, Ordering::SeqCst) {
        let origin = state
            .saved_position()
            .and_then(|saved| on_screen_origin(&window, saved, width, height))
            .unwrap_or_else(|| default_origin(&window, width, height));
        let _ = window.set_position(LogicalPosition::new(origin.x, origin.y));
        state.set_position(origin);
    } else if let Some(origin) = current_clock_origin(app) {
        // Keep the top-left corner fixed while the face changes size, but never let
        // the clock grow past the edge of the display it sits on.
        let clamped = clamp_origin(origin, width, height, current_work_area(&window));
        if (clamped.x - origin.x).abs() > 0.01 || (clamped.y - origin.y).abs() > 0.01 {
            let _ = window.set_position(LogicalPosition::new(clamped.x, clamped.y));
        }
        state.set_position(clamped);
    }
    if !window.is_visible().unwrap_or(false) {
        let _ = window.show();
    }
}

/// Sets the clock's logical frame in one step while the user drags an edge or corner.
pub fn set_clock_frame(app: &AppHandle, width: f64, height: f64, x: f64, y: f64) {
    let Some(window) = app.get_webview_window(CLOCK_LABEL) else {
        return;
    };
    let _ = window.set_size(Size::Logical(LogicalSize::new(
        width.max(40.0),
        height.max(20.0),
    )));
    let _ = window.set_position(LogicalPosition::new(x, y));
    app.state::<AppState>()
        .set_position(SavedStylePosition::new(x, y));
}

#[derive(Debug, Clone, serde::Serialize)]
#[serde(rename_all = "camelCase")]
pub struct ClockPlacement {
    pub anchor: ClockScreenAnchor,
    pub display_name: Option<String>,
}

/// Nearest preset anchor for the clock's current position, plus the name of the
/// display it currently sits on.
pub fn current_placement(app: &AppHandle) -> ClockPlacement {
    let Some(window) = app.get_webview_window(CLOCK_LABEL) else {
        return ClockPlacement {
            anchor: ClockScreenAnchor::TopRight,
            display_name: None,
        };
    };
    let origin = current_clock_origin(app)
        .unwrap_or_else(|| default_origin(&window, INITIAL_WIDTH, INITIAL_HEIGHT));
    let (width, height) = window_size(&window);
    let work = current_work_area(&window);
    let display_name = window
        .current_monitor()
        .ok()
        .flatten()
        .and_then(|monitor| monitor.name().cloned());
    let mut best = ClockScreenAnchor::TopRight;
    let mut best_distance = f64::MAX;
    for anchor in ClockScreenAnchor::ALL {
        let frame = ClockPositionGeometry::frame(
            anchor,
            width,
            height,
            work.x,
            work.y,
            work.width,
            work.height,
            ClockPositionGeometry::DEFAULT_MARGIN,
        );
        let distance = (frame.x - origin.x).powi(2) + (frame.y - origin.y).powi(2);
        if distance < best_distance {
            best_distance = distance;
            best = anchor;
        }
    }
    ClockPlacement {
        anchor: best,
        display_name,
    }
}

/// Persists a new origin after the user dragged the clock. Window events report
/// physical coordinates, so scale them back to logical points.
pub fn record_clock_moved(app: &AppHandle, physical_x: i32, physical_y: i32) {
    let Some(window) = app.get_webview_window(CLOCK_LABEL) else {
        return;
    };
    let state = app.state::<AppState>();
    // Ignore transient moves before the first placement has happened.
    if !state.placed.load(Ordering::SeqCst) {
        return;
    }
    // Events queued before a programmatic move arrive late; only persist moves
    // that still match the window's actual position.
    if let Ok(current) = window.outer_position() {
        if (current.x - physical_x).abs() > 1 || (current.y - physical_y).abs() > 1 {
            return;
        }
    }
    let scale = window.scale_factor().unwrap_or(1.0);
    let scale = if scale > 0.0 { scale } else { 1.0 };
    let origin = SavedStylePosition::new(
        f64::from(physical_x) / scale,
        f64::from(physical_y) / scale,
    );
    state.set_position(origin);
}

/// Applies or clears the native glass effect according to the background style.
pub fn apply_effects_for_preferences(app: &AppHandle, preferences: &ClockPreferences) {
    let Some(window) = app.get_webview_window(CLOCK_LABEL) else {
        return;
    };
    let enabled = preferences.background_style == ClockBackgroundStyle::Glass;

    #[cfg(target_os = "macos")]
    {
        use tauri::window::{Effect, EffectState, EffectsBuilder};
        if enabled {
            let effects = EffectsBuilder::new()
                .effect(Effect::UnderWindowBackground)
                .state(EffectState::Active)
                .radius(preferences.corner_radius)
                .build();
            let _ = window.set_effects(effects);
        } else {
            let _ = window.set_effects(None::<tauri::utils::config::WindowEffectsConfig>);
        }
    }
    #[cfg(target_os = "windows")]
    {
        use tauri::window::{Effect, EffectState, EffectsBuilder};
        if enabled {
            let effects = EffectsBuilder::new()
                .effect(Effect::Acrylic)
                .state(EffectState::Active)
                .radius(preferences.corner_radius)
                .build();
            let _ = window.set_effects(effects);
        } else {
            let _ = window.set_effects(None::<tauri::utils::config::WindowEffectsConfig>);
        }
    }
    #[cfg(not(any(target_os = "macos", target_os = "windows")))]
    {
        let _ = (window, enabled);
    }
}
