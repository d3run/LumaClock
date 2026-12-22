use crate::fonts::FontCatalog;
use lumaclock_core::{
    ClockBackgroundStyle, ClockColorSlot, ClockFontFamily, ClockFontWeight, ClockLimits,
    ClockPreferences, ColorPalette, RGBAColor, SavedStyle, SavedStylePosition,
};
use std::fs;
use std::path::{Path, PathBuf};

/// Single source of truth for every preference, persisted as JSON in the platform's
/// application data directory.
pub struct Store {
    pub preferences: ClockPreferences,
    pub fonts: FontCatalog,
    data_dir: PathBuf,
    prefs_path: PathBuf,
}

/// Directory holding `preferences.json`, `window.json` and `settings-window.json`.
/// Diagnostics, render and profile runs point `LUMACLOCK_DATA_DIR` at a temporary
/// directory so they never touch the user's real settings.
pub fn data_dir() -> PathBuf {
    if let Some(dir) = std::env::var_os("LUMACLOCK_DATA_DIR") {
        return PathBuf::from(dir);
    }
    dirs::data_dir()
        .unwrap_or_else(|| PathBuf::from("."))
        .join("LumaClock")
}

impl Store {
    pub fn load() -> Self {
        let data_dir = data_dir();
        let _ = fs::create_dir_all(&data_dir);
        let prefs_path = data_dir.join("preferences.json");
        let fonts = FontCatalog::load();

        let mut preferences = fs::read_to_string(&prefs_path)
            .ok()
            .and_then(|text| serde_json::from_str::<ClockPreferences>(&text).ok())
            .unwrap_or_default();
        fonts.normalize_preferences(&mut preferences);

        Self {
            preferences,
            fonts,
            data_dir,
            prefs_path,
        }
    }

    pub fn data_dir(&self) -> &Path {
        &self.data_dir
    }

    pub fn save(&self) {
        if let Ok(json) = serde_json::to_string_pretty(&self.preferences) {
            let _ = fs::write(&self.prefs_path, json);
        }
    }


    /// Changes an appearance field. Any manual tweak turns the look into a custom one.
    pub fn update_appearance<F: FnOnce(&mut ClockPreferences)>(&mut self, mutate: F) -> bool {
        let mut updated = self.preferences.clone();
        mutate(&mut updated);
        self.fonts.normalize_preferences(&mut updated);
        if updated == self.preferences {
            return false;
        }
        updated.preset_id = None;
        updated.active_style_id = None;
        self.preferences = updated;
        self.save();
        true
    }

    /// Changes time formatting. Keeps the active appearance preset or saved style.
    pub fn update_timing<F: FnOnce(&mut ClockPreferences)>(&mut self, mutate: F) -> bool {
        let mut updated = self.preferences.clone();
        mutate(&mut updated);
        self.fonts.normalize_preferences(&mut updated);
        if updated == self.preferences {
            return false;
        }
        self.preferences = updated;
        self.save();
        true
    }

    /// Changes behaviour such as opacity or position lock. Keeps the active look.
    pub fn update_behavior<F: FnOnce(&mut ClockPreferences)>(&mut self, mutate: F) -> bool {
        self.update_timing(mutate)
    }

    pub fn apply_preset(&mut self, id: &str) -> bool {
        let Some(preset) = lumaclock_core::ClockPreset::preset(id) else {
            return false;
        };
        let mut updated = self.preferences.clone();
        preset.apply(&mut updated);
        self.fonts.normalize_preferences(&mut updated);
        if updated == self.preferences {
            return false;
        }
        self.preferences = updated;
        self.save();
        true
    }

    /// Applies a saved style's appearance; returns the style so the caller can restore
    /// its saved position.
    pub fn apply_style(&mut self, id: &str) -> Option<SavedStyle> {
        let style = self
            .preferences
            .saved_styles
            .iter()
            .find(|style| style.id == id)?
            .clone();
        let mut updated = self.preferences.clone();
        style.apply(&mut updated);
        self.fonts.normalize_preferences(&mut updated);
        if updated != self.preferences {
            self.preferences = updated;
            self.save();
        }
        Some(style)
    }

    /// Captures the current look — and optionally the clock's position — as a new
    /// saved style and selects it. Returns None when the name is blank.
    pub fn save_current_style(
        &mut self,
        name: &str,
        position: Option<SavedStylePosition>,
    ) -> Option<SavedStyle> {
        let trimmed = name.trim();
        if trimmed.is_empty() {
            return None;
        }
        let mut style = SavedStyle::new(trimmed, &self.preferences, position);
        style.normalize_with(&|family| self.fonts.is_available(family));
        if style.name.is_empty() {
            return None;
        }
        let mut updated = self.preferences.clone();
        updated.saved_styles.push(style.clone());
        if updated.saved_styles.len() > ClockLimits::SAVED_STYLES {
            let excess = updated.saved_styles.len() - ClockLimits::SAVED_STYLES;
            updated.saved_styles.drain(0..excess);
        }
        updated.active_style_id = Some(style.id.clone());
        updated.preset_id = None;
        self.fonts.normalize_preferences(&mut updated);
        self.preferences = updated;
        self.save();
        Some(style)
    }

    /// Overwrites a saved style with the current look and position, keeping its id
    /// and name, and selects it again.
    pub fn update_style(&mut self, id: &str, position: Option<SavedStylePosition>) -> bool {
        let Some(index) = self
            .preferences
            .saved_styles
            .iter()
            .position(|style| style.id == id)
        else {
            return false;
        };
        let existing = self.preferences.saved_styles[index].clone();
        let mut refreshed =
            SavedStyle::with_id(&existing.id, &existing.name, &self.preferences, position);
        refreshed.normalize_with(&|family| self.fonts.is_available(family));
        let mut updated = self.preferences.clone();
        updated.saved_styles[index] = refreshed;
        updated.active_style_id = Some(existing.id);
        updated.preset_id = None;
        self.fonts.normalize_preferences(&mut updated);
        if updated != self.preferences {
            self.preferences = updated;
            self.save();
        }
        true
    }

    pub fn rename_style(&mut self, id: &str, name: &str) -> bool {
        let trimmed = name.trim();
        if trimmed.is_empty() {
            return false;
        }
        let Some(index) = self
            .preferences
            .saved_styles
            .iter()
            .position(|style| style.id == id)
        else {
            return false;
        };
        if self.preferences.saved_styles[index].name == trimmed {
            return true;
        }
        self.preferences.saved_styles[index].name = trimmed.to_string();
        self.save();
        true
    }

    /// Deletes a saved style. If it was active, the clock keeps its current look and
    /// simply stops showing a style as selected.
    pub fn delete_style(&mut self, id: &str) {
        if !self.preferences.saved_styles.iter().any(|s| s.id == id) {
            return;
        }
        self.preferences.saved_styles.retain(|s| s.id != id);
        if self.preferences.active_style_id.as_deref() == Some(id) {
            self.preferences.active_style_id = None;
        }
        self.save();
    }

    pub fn select_system_font(&mut self, family: &str) -> bool {
        let trimmed = family.trim();
        if !self.fonts.is_available(trimmed) {
            return false;
        }
        let mut updated = self.preferences.clone();
        updated.custom_font_family = Some(trimmed.to_string());
        updated.font_weight = self.fonts.resolved_weight(updated.font_weight, trimmed);
        self.fonts.normalize_preferences(&mut updated);
        updated.preset_id = None;
        updated.active_style_id = None;
        updated.recent_system_fonts = appending_recent_font(trimmed, &updated.recent_system_fonts);
        if updated == self.preferences {
            return false;
        }
        self.preferences = updated;
        self.save();
        true
    }

    pub fn clear_system_font(&mut self) -> bool {
        self.update_appearance(|prefs| {
            prefs.custom_font_family = None;
            prefs.font_weight = prefs.font_family.resolved_weight(prefs.font_weight);
        })
    }

    pub fn remember_recent_font(&mut self, family: &str) -> bool {
        let trimmed = family.trim();
        if !self.fonts.is_available(trimmed) {
            return false;
        }
        let recents = appending_recent_font(trimmed, &self.preferences.recent_system_fonts);
        if recents == self.preferences.recent_system_fonts {
            return false;
        }
        self.preferences.recent_system_fonts = recents;
        self.save();
        true
    }

    pub fn remove_recent_font(&mut self, family: &str) -> bool {
        let before = self.preferences.recent_system_fonts.len();
        self.preferences.recent_system_fonts.retain(|f| f != family);
        if self.preferences.recent_system_fonts.len() == before {
            return false;
        }
        self.save();
        true
    }

    pub fn recent_colors(&self, slot: ClockColorSlot) -> Vec<RGBAColor> {
        match slot {
            ClockColorSlot::Text => self.preferences.recent_text_colors.clone(),
            ClockColorSlot::Background => self.preferences.recent_background_colors.clone(),
        }
    }

    /// Appends a custom color to the matching swatch row. Built-in swatches are
    /// skipped and re-picking a saved color moves it to the end. History is UI
    /// metadata, so the active preset is left untouched.
    pub fn remember_recent_color(&mut self, color: RGBAColor, slot: ClockColorSlot) -> bool {
        let key = color.hex_string();
        let built_ins = ColorPalette::built_in_colors(slot);
        if built_ins.iter().any(|c| c.hex_string() == key) {
            return false;
        }
        let mut recents = self.recent_colors(slot);
        recents.retain(|c| c.hex_string() != key);
        recents.push(color);
        if recents.len() > ClockLimits::RECENT_COLORS {
            let excess = recents.len() - ClockLimits::RECENT_COLORS;
            recents.drain(0..excess);
        }
        match slot {
            ClockColorSlot::Text => self.preferences.recent_text_colors = recents,
            ClockColorSlot::Background => self.preferences.recent_background_colors = recents,
        }
        self.save();
        true
    }

    /// Removes a saved custom color from the matching swatch row. Built-in
    /// swatches are never stored here, so they cannot be removed, and the color
    /// currently in use stays pinned so its swatch is never left blank.
    pub fn remove_recent_color(&mut self, color: RGBAColor, slot: ClockColorSlot) -> bool {
        let key = color.hex_string();
        let active = match slot {
            ClockColorSlot::Text => self.preferences.text_color.hex_string(),
            ClockColorSlot::Background => self.preferences.background_color.hex_string(),
        };
        if key == active {
            return false;
        }
        let before = self.recent_colors(slot).len();
        match slot {
            ClockColorSlot::Text => self.preferences.recent_text_colors.retain(|c| c.hex_string() != key),
            ClockColorSlot::Background => {
                self.preferences.recent_background_colors.retain(|c| c.hex_string() != key)
            }
        }
        if self.recent_colors(slot).len() == before {
            return false;
        }
        self.save();
        true
    }

    /// Restores every preference to its factory value while keeping language, saved
    /// color/font collections and saved styles.
    pub fn reset_to_defaults(&mut self) -> bool {
        let old = self.preferences.clone();
        let mut restored = ClockPreferences::standard();
        restored.language = old.language;
        restored.recent_text_colors = old.recent_text_colors;
        restored.recent_background_colors = old.recent_background_colors;
        restored.recent_system_fonts = old.recent_system_fonts;
        restored.saved_styles = old.saved_styles;
        self.fonts.normalize_preferences(&mut restored);
        if restored == self.preferences {
            return false;
        }
        self.preferences = restored;
        self.save();
        true
    }

    pub fn set_color(
        &mut self,
        slot: ClockColorSlot,
        color: RGBAColor,
        remember: bool,
    ) -> bool {
        let changed = self.update_appearance(|prefs| match slot {
            ClockColorSlot::Text => prefs.text_color = color.with_alpha(1.0),
            ClockColorSlot::Background => prefs.background_color = color.with_alpha(1.0),
        });
        if remember {
            self.remember_recent_color(color, slot);
        }
        changed
    }

    pub fn set_font_family(&mut self, family: ClockFontFamily) -> bool {
        self.update_appearance(|prefs| {
            prefs.custom_font_family = None;
            prefs.font_family = family;
            prefs.font_weight = family.resolved_weight(prefs.font_weight);
        })
    }

    pub fn set_font_weight(&mut self, weight: ClockFontWeight) -> bool {
        let resolved = match self.preferences.custom_font_family.clone() {
            Some(family) => self.fonts.resolved_weight(weight, &family),
            None => self.preferences.font_family.resolved_weight(weight),
        };
        self.update_appearance(|prefs| prefs.font_weight = resolved)
    }

    pub fn set_background_style(&mut self, style: ClockBackgroundStyle) -> bool {
        self.update_appearance(|prefs| prefs.background_style = style)
    }

    pub fn parse_slot(slot: &str) -> Option<ClockColorSlot> {
        match slot {
            "text" => Some(ClockColorSlot::Text),
            "background" => Some(ClockColorSlot::Background),
            _ => None,
        }
    }
}

fn appending_recent_font(family: &str, existing: &[String]) -> Vec<String> {
    let mut recents: Vec<String> = existing.iter().filter(|f| *f != family).cloned().collect();
    recents.push(family.to_string());
    if recents.len() > ClockLimits::RECENT_FONTS {
        let excess = recents.len() - ClockLimits::RECENT_FONTS;
        recents.drain(0..excess);
    }
    recents
}
