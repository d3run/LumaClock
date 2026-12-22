use crate::store::Store;
use lumaclock_core::SavedStylePosition;
use serde::{Deserialize, Serialize};
use std::collections::HashSet;
use std::fs;
use std::path::PathBuf;
use std::sync::atomic::AtomicBool;
use std::sync::Mutex;

/// Saved frame of the Settings window in logical screen coordinates. `x`/`y`
/// is the outer top-left corner, `width`/`height` the inner (content) size.
#[derive(Debug, Clone, Copy, PartialEq, Serialize, Deserialize)]
pub struct SettingsWindowFrame {
    pub x: f64,
    pub y: f64,
    pub width: f64,
    pub height: f64,
}

pub struct AppState {
    pub store: Mutex<Store>,
    /// True once the clock window has been placed for this launch.
    pub placed: AtomicBool,
    /// The clock's last known top-left origin in logical screen coordinates.
    pub clock_position: Mutex<Option<SavedStylePosition>>,
    /// Last known Settings window frame.
    pub settings_frame: Mutex<Option<SettingsWindowFrame>>,
    /// Window labels whose frontend has finished loading its bootstrap data.
    frontend_ready: Mutex<HashSet<String>>,
    window_state_path: PathBuf,
    settings_window_path: PathBuf,
}

impl AppState {
    pub fn new() -> Self {
        let store = Store::load();
        let window_state_path = store.data_dir().join("window.json");
        let settings_window_path = store.data_dir().join("settings-window.json");
        let saved_position = fs::read_to_string(&window_state_path)
            .ok()
            .and_then(|text| serde_json::from_str::<SavedStylePosition>(&text).ok());
        let saved_frame = fs::read_to_string(&settings_window_path)
            .ok()
            .and_then(|text| serde_json::from_str::<SettingsWindowFrame>(&text).ok());
        Self {
            store: Mutex::new(store),
            placed: AtomicBool::new(false),
            clock_position: Mutex::new(saved_position),
            settings_frame: Mutex::new(saved_frame),
            frontend_ready: Mutex::new(HashSet::new()),
            window_state_path,
            settings_window_path,
        }
    }

    pub fn saved_position(&self) -> Option<SavedStylePosition> {
        *self.clock_position.lock().unwrap()
    }

    pub fn set_position(&self, position: SavedStylePosition) {
        *self.clock_position.lock().unwrap() = Some(position);
        if let Ok(json) = serde_json::to_string(&position) {
            let _ = fs::write(&self.window_state_path, json);
        }
    }

    pub fn saved_settings_frame(&self) -> Option<SettingsWindowFrame> {
        *self.settings_frame.lock().unwrap()
    }

    pub fn set_settings_frame(&self, frame: SettingsWindowFrame) {
        let mut slot = self.settings_frame.lock().unwrap();
        if let Some(existing) = *slot {
            if (existing.x - frame.x).abs() < 0.5
                && (existing.y - frame.y).abs() < 0.5
                && (existing.width - frame.width).abs() < 0.5
                && (existing.height - frame.height).abs() < 0.5
            {
                return;
            }
        }
        *slot = Some(frame);
        if let Ok(json) = serde_json::to_string(&frame) {
            let _ = fs::write(&self.settings_window_path, json);
        }
    }

    pub fn mark_frontend_ready(&self, label: &str) {
        self.frontend_ready.lock().unwrap().insert(label.to_string());
    }

    pub fn is_frontend_ready(&self, label: &str) -> bool {
        self.frontend_ready.lock().unwrap().contains(label)
    }
}
