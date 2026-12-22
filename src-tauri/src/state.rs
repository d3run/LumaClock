use crate::store::Store;
use lumaclock_core::SavedStylePosition;
use std::fs;
use std::path::PathBuf;
use std::sync::atomic::AtomicBool;
use std::sync::Mutex;

pub struct AppState {
    pub store: Mutex<Store>,
    /// True once the clock window has been placed for this launch.
    pub placed: AtomicBool,
    /// The clock's last known top-left origin in logical screen coordinates.
    pub clock_position: Mutex<Option<SavedStylePosition>>,
    window_state_path: PathBuf,
}

impl AppState {
    pub fn new() -> Self {
        let store = Store::load();
        let window_state_path = store.data_dir().join("window.json");
        let saved_position = fs::read_to_string(&window_state_path)
            .ok()
            .and_then(|text| serde_json::from_str::<SavedStylePosition>(&text).ok());
        Self {
            store: Mutex::new(store),
            placed: AtomicBool::new(false),
            clock_position: Mutex::new(saved_position),
            window_state_path,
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
}
