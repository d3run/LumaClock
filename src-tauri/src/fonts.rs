use lumaclock_core::{ClockFontWeight, ClockPreferences};
use std::collections::{BTreeSet, HashMap, HashSet};

/// System font inventory backed by fontdb. Used to validate custom families and to
/// expose the installed font list to the settings window.
pub struct FontCatalog {
    /// Canonical family names shown in the picker (English names when available).
    families: Vec<String>,
    /// Lower-cased lookup from any family name to its canonical name.
    lookup: HashMap<String, String>,
    /// Available weight codes (100..900) per canonical family.
    weights: HashMap<String, BTreeSet<u16>>,
}

impl FontCatalog {
    pub fn load() -> Self {
        let mut db = fontdb::Database::new();
        db.load_system_fonts();

        let mut weights: HashMap<String, BTreeSet<u16>> = HashMap::new();
        let mut lookup: HashMap<String, String> = HashMap::new();
        let mut canonical_names: HashSet<String> = HashSet::new();

        for face in db.faces() {
            let canonical = face
                .families
                .iter()
                .find(|(_, lang)| *lang == fontdb::Language::English_UnitedStates)
                .or_else(|| face.families.first())
                .map(|(name, _)| name.clone());
            let Some(canonical) = canonical else { continue };
            if canonical.starts_with('.') || canonical.is_empty() {
                continue;
            }
            canonical_names.insert(canonical.clone());
            for (name, _) in &face.families {
                lookup.insert(name.to_lowercase(), canonical.clone());
            }
            lookup.insert(canonical.to_lowercase(), canonical.clone());
            weights
                .entry(canonical)
                .or_default()
                .insert(face.weight.0);
        }

        let mut families: Vec<String> = canonical_names.into_iter().collect();
        families.sort_by(|a, b| a.to_lowercase().cmp(&b.to_lowercase()));

        Self {
            families,
            lookup,
            weights,
        }
    }

    pub fn is_available(&self, family: &str) -> bool {
        self.lookup.contains_key(&family.trim().to_lowercase())
    }

    pub fn families(&self) -> &[String] {
        &self.families
    }

    fn weight_from_code(code: u16) -> ClockFontWeight {
        match code {
            0..=349 => ClockFontWeight::Light,
            350..=449 => ClockFontWeight::Regular,
            450..=549 => ClockFontWeight::Medium,
            550..=649 => ClockFontWeight::Semibold,
            _ => ClockFontWeight::Bold,
        }
    }

    pub fn available_weights(&self, family: &str) -> Vec<ClockFontWeight> {
        let Some(canonical) = self.lookup.get(&family.trim().to_lowercase()) else {
            return ClockFontWeight::ALL.to_vec();
        };
        let Some(codes) = self.weights.get(canonical) else {
            return ClockFontWeight::ALL.to_vec();
        };
        let mut mapped: Vec<ClockFontWeight> = codes
            .iter()
            .map(|code| Self::weight_from_code(*code))
            .collect();
        mapped.sort_by_key(|w| w.order());
        mapped.dedup();
        if mapped.is_empty() {
            ClockFontWeight::ALL.to_vec()
        } else {
            mapped
        }
    }

    /// Picks the closest available weight for a custom family.
    pub fn resolved_weight(&self, weight: ClockFontWeight, family: &str) -> ClockFontWeight {
        let available = self.available_weights(family);
        if available.contains(&weight) {
            return weight;
        }
        available
            .iter()
            .copied()
            .min_by_key(|candidate| (candidate.order() - weight.order()).abs())
            .unwrap_or(ClockFontWeight::Regular)
    }
}

impl FontCatalog {
    /// Normalizes preferences against the installed font catalog.
    pub fn normalize_preferences(&self, preferences: &mut ClockPreferences) {
        preferences.normalize_with(&|family| self.is_available(family));
        if let Some(custom) = preferences.custom_font_family.clone() {
            preferences.font_weight = self.resolved_weight(preferences.font_weight, &custom);
        }
    }
}
