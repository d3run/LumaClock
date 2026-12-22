pub mod color;
pub mod deeplink;
pub mod font;
pub mod formatter;
pub mod launch;
pub mod palette;
pub mod position;
pub mod preferences;
pub mod preset;
pub mod resize;
pub mod saved_style;

pub use color::{RGBAColor, RGBInput};
pub use deeplink::DeepLink;
pub use font::{ClockFontFamily, ClockFontWeight};
pub use formatter::{display, sample_date, ClockDisplay};
pub use launch::{LaunchOptions, SettingsTab};
pub use palette::{ClockColorSlot, ColorPalette};
pub use position::{ClockPositionGeometry, ClockScreenAnchor, Rect};
pub use preferences::{
    AppLanguage, ClockBackgroundStyle, ClockLimits, ClockPreferences,
};
pub use preset::ClockPreset;
pub use resize::{ClockResizeEdge, ClockResizeGeometry};
pub use saved_style::{SavedStyle, SavedStylePosition};

#[cfg(test)]
mod tests {
    use super::*;

    fn with_catalog() -> impl Fn(&str) -> bool {
        |family: &str| matches!(family, "Menlo" | "Georgia" | "Avenir Next" | "Helvetica Neue")
    }

    #[test]
    fn default_preferences_match_mist() {
        let prefs = ClockPreferences::standard();
        assert_eq!(prefs.preset_id.as_deref(), Some("mist"));
        assert_eq!(prefs.font_size, 32.0);
        assert_eq!(prefs.font_family, ClockFontFamily::Rounded);
        assert_eq!(prefs.font_weight, ClockFontWeight::Semibold);
        assert_eq!(prefs.background_style, ClockBackgroundStyle::Glass);
        assert_eq!(prefs.text_color, RGBAColor::from_hex(0xF7F3EA, 1.0));
        assert_eq!(prefs.language, AppLanguage::English);
        assert!(prefs.saved_styles.is_empty());
    }

    #[test]
    fn presets_only_touch_appearance() {
        let mut prefs = ClockPreferences::standard();
        prefs.use_24_hour = false;
        prefs.show_seconds = false;
        prefs.language = AppLanguage::SimplifiedChinese;
        prefs.clock_opacity = 0.7;
        let ink = ClockPreset::preset("ink").unwrap();
        ink.apply(&mut prefs);
        assert_eq!(prefs.preset_id.as_deref(), Some("ink"));
        assert_eq!(prefs.font_family, ClockFontFamily::DinAlternate);
        assert_eq!(prefs.font_weight, ClockFontWeight::Bold);
        assert!(!prefs.use_24_hour);
        assert!(!prefs.show_seconds);
        assert_eq!(prefs.language, AppLanguage::SimplifiedChinese);
        assert_eq!(prefs.clock_opacity, 0.7);
        assert!(ink.uses_light_backdrop());
    }

    #[test]
    fn colors_parse_and_round_trip() {
        let color = RGBAColor::from_hex_string("#FF8A3D").unwrap();
        assert_eq!(color.hex_string(), "#FF8A3D");
        assert_eq!(RGBInput::color_hex("#f83").unwrap().hex_string(), "#FF8833");
        assert_eq!(RGBInput::color("255", "138", "61").unwrap().hex_string(), "#FF8A3D");
        assert!(RGBInput::color("256", "0", "0").is_none());
        assert!(RGBInput::exact_color_hex("#f83").is_none());
        assert!(RGBInput::exact_color_hex("FF8A3D").is_some());
        assert!(RGBAColor::from_hex(0x15161A, 1.0).is_dark());
        assert!(!RGBAColor::from_hex(0xF7F3EA, 1.0).is_dark());
    }

    #[test]
    fn saved_styles_capture_look_and_switch_back() {
        let available = with_catalog();
        let mut prefs = ClockPreferences::standard();
        prefs.text_color = RGBAColor::from_hex(0xFF8A3D, 1.0);
        prefs.font_family = ClockFontFamily::Georgia;
        prefs.font_weight = ClockFontWeight::Bold;
        prefs.font_size = 40.0;
        prefs.letter_spacing = 1.4;
        prefs.background_style = ClockBackgroundStyle::Solid;
        prefs.background_color = RGBAColor::from_hex(0x1F2A36, 1.0);
        prefs.background_opacity = 0.9;
        prefs.corner_radius = 12.0;
        prefs.glow = 0.35;

        let style = SavedStyle::new("  Sunset  ", &prefs, Some(SavedStylePosition::new(120.0, 80.0)));
        prefs.saved_styles.push(style.clone());
        prefs.active_style_id = Some(style.id.clone());
        prefs.preset_id = None;
        prefs.normalize_with(&available);
        let saved = prefs.saved_styles[0].clone();
        assert_eq!(saved.name, "Sunset");
        assert_eq!(saved.text_color, RGBAColor::from_hex(0xFF8A3D, 1.0));
        assert_eq!(saved.font_family, ClockFontFamily::Georgia);
        assert_eq!(saved.font_size, 40.0);
        assert_eq!(saved.position, Some(SavedStylePosition::new(120.0, 80.0)));
        assert!(saved.uses_light_backdrop());

        // Selecting a curated preset deselects the saved style.
        let neon = ClockPreset::preset("neon").unwrap();
        neon.apply(&mut prefs);
        assert_eq!(prefs.active_style_id, None);
        assert_eq!(prefs.preset_id.as_deref(), Some("neon"));

        // Applying the saved style restores the whole look and deselects the preset.
        saved.apply(&mut prefs);
        assert_eq!(prefs.preset_id, None);
        assert_eq!(prefs.active_style_id.as_deref(), Some(saved.id.as_str()));
        assert_eq!(prefs.text_color, RGBAColor::from_hex(0xFF8A3D, 1.0));
        assert_eq!(prefs.font_size, 40.0);
        assert_eq!(prefs.background_style, ClockBackgroundStyle::Solid);
        assert_eq!(prefs.glow, 0.35);
        assert!(saved.matches_appearance_of(&prefs));
    }

    #[test]
    fn normalization_sanitizes_collections_and_stale_ids() {
        let available = with_catalog();
        let mut prefs = ClockPreferences::standard();
        let mut empty = SavedStyle::new("  ", &prefs, None);
        empty.id = "empty".into();
        let mut valid = SavedStyle::new("  Dusk  ", &prefs, None);
        valid.id = "dusk".into();
        valid.font_size = 999.0;
        valid.glow = 5.0;
        let mut duplicate = valid.clone();
        duplicate.name = "Older Dusk".into();
        prefs.saved_styles = vec![empty, valid, duplicate];
        prefs.active_style_id = Some("missing".into());
        prefs.preset_id = None;
        prefs.normalize_with(&available);
        assert_eq!(prefs.saved_styles.len(), 1);
        assert_eq!(prefs.saved_styles[0].name, "Older Dusk");
        assert_eq!(prefs.saved_styles[0].font_size, ClockLimits::FONT_SIZE_MAX);
        assert_eq!(prefs.saved_styles[0].glow, 1.0);
        assert_eq!(prefs.active_style_id, None);

        prefs.active_style_id = Some("dusk".into());
        prefs.normalize_with(&available);
        assert_eq!(prefs.active_style_id.as_deref(), Some("dusk"));

        prefs.preset_id = Some("mist".into());
        prefs.normalize_with(&available);
        assert_eq!(prefs.active_style_id, None);
        assert_eq!(prefs.preset_id.as_deref(), Some("mist"));

        prefs.preset_id = Some("bogus".into());
        prefs.normalize_with(&available);
        assert_eq!(prefs.preset_id, None);
    }

    #[test]
    fn custom_font_is_dropped_when_unavailable() {
        let available = with_catalog();
        let mut prefs = ClockPreferences::standard();
        prefs.custom_font_family = Some("Menlo".into());
        prefs.normalize_with(&available);
        assert_eq!(prefs.custom_font_family.as_deref(), Some("Menlo"));

        prefs.custom_font_family = Some("Not Installed Font".into());
        prefs.normalize_with(&available);
        assert_eq!(prefs.custom_font_family, None);
        assert!(ClockFontFamily::DinAlternate.resolved_weight(ClockFontWeight::Light) == ClockFontWeight::Bold);
    }

    #[test]
    fn recents_are_deduped_and_capped() {
        let mut colors: Vec<RGBAColor> = (0..25)
            .map(|i| RGBAColor::from_hex(0x100000 + i * 0x101, 1.0))
            .collect();
        colors.push(colors[24]);
        let sanitized = preferences::sanitized_recents(&colors);
        assert_eq!(sanitized.len(), ClockLimits::RECENT_COLORS);
        assert_eq!(sanitized.last(), Some(&colors[24]));
        let unique = sanitized.iter().map(|c| c.hex_string()).collect::<std::collections::HashSet<_>>();
        assert_eq!(unique.len(), sanitized.len());
    }

    #[test]
    fn legacy_json_decodes_with_defaults() {
        let json = r##"{"textColor":{"red":1,"green":0.5,"blue":0.2,"alpha":1},"fontSize":44}"##;
        let mut prefs: ClockPreferences = serde_json::from_str(json).unwrap();
        prefs.normalize();
        assert_eq!(prefs.font_size, 44.0);
        assert_eq!(prefs.preset_id.as_deref(), Some("mist"));
        assert_eq!(prefs.active_style_id, None);
        assert!(prefs.saved_styles.is_empty());
        assert_eq!(prefs.language, AppLanguage::English);
        assert_eq!(prefs.text_color, RGBAColor::new(1.0, 0.5, 0.2, 1.0));
    }

    #[test]
    fn preferences_round_trip_through_json() {
        let mut prefs = ClockPreferences::standard();
        prefs.saved_styles.push(SavedStyle::new("Mine", &prefs, Some(SavedStylePosition::new(10.0, 20.0))));
        prefs.active_style_id = Some(prefs.saved_styles[0].id.clone());
        prefs.preset_id = None;
        prefs.language = AppLanguage::SimplifiedChinese;
        let json = serde_json::to_string(&prefs).unwrap();
        assert!(json.contains("\"presetID\":null"));
        assert!(json.contains("\"activeStyleID\""));
        let decoded: ClockPreferences = serde_json::from_str(&json).unwrap();
        assert_eq!(decoded.preset_id, prefs.preset_id);
        assert_eq!(decoded.active_style_id, prefs.active_style_id);
        assert_eq!(decoded.language, prefs.language);
        assert_eq!(decoded.saved_styles.len(), 1);
        assert_eq!(decoded.saved_styles[0].name, "Mine");
        assert_eq!(decoded.saved_styles[0].position, Some(SavedStylePosition::new(10.0, 20.0)));
        assert_eq!(decoded.text_color.hex_string(), prefs.text_color.hex_string());
    }

    #[test]
    fn palette_has_expected_builtins() {
        assert_eq!(ColorPalette::text_colors().len(), 22);
        assert_eq!(ColorPalette::background_colors().len(), 18);
        assert_eq!(ColorPalette::text_colors()[0].hex_string(), "#FFFFFF");
        assert_eq!(ColorPalette::background_colors()[0].hex_string(), "#16181D");
    }

    #[test]
    fn presets_all_have_six_entries() {
        let all = ClockPreset::all();
        assert_eq!(all.len(), 6);
        for id in ["mist", "minimal", "amber", "neon", "paper", "ink"] {
            assert!(ClockPreset::preset(id).is_some(), "missing preset {id}");
        }
        assert_eq!(ClockPreset::preset("mist").unwrap().sample_preferences().blink_colon, false);
    }

    #[test]
    fn deep_links_parse_supported_forms() {
        assert_eq!(DeepLink::parse("lumaclock://settings"), Some(DeepLink::Settings));
        assert_eq!(DeepLink::parse("LUMACLOCK://Settings/"), Some(DeepLink::Settings));
        assert_eq!(DeepLink::parse("  lumaclock://preset/neon?x=1  "), Some(DeepLink::Preset("neon".into())));
        assert_eq!(DeepLink::parse("lumaclock://preset/Ink"), Some(DeepLink::Preset("ink".into())));
        assert_eq!(DeepLink::parse("lumaclock://reset-position"), Some(DeepLink::ResetPosition));
        assert_eq!(DeepLink::parse("lumaclock://preset/bogus"), None);
        assert_eq!(DeepLink::parse("lumaclock://settings/extra"), None);
        assert_eq!(DeepLink::parse("https://example.com"), None);
        assert_eq!(DeepLink::parse("lumaclock:settings"), None);
        let found = DeepLink::first_in_args(["/bin/luma", "--tab", "time", "lumaclock://preset/amber"]);
        assert_eq!(found, Some(DeepLink::Preset("amber".into())));
    }

    #[test]
    fn launch_options_parse_all_flags() {
        let options = LaunchOptions::parse([
            "LumaClock",
            "--settings",
            "--tab",
            "typography",
            "--render",
            "/tmp/out",
            "--profile",
            "8",
            "--profile-label",
            "custom",
            "--profile-close-settings",
            "--export-icon",
            "/tmp/icon.png",
        ]);
        assert!(options.open_settings);
        assert_eq!(options.initial_tab, SettingsTab::Typography);
        assert_eq!(options.render_directory.as_deref(), Some("/tmp/out"));
        assert_eq!(options.profile_seconds, Some(8.0));
        assert_eq!(options.profile_label.as_deref(), Some("custom"));
        assert!(options.profile_close_settings);
        assert_eq!(options.export_icon_path.as_deref(), Some("/tmp/icon.png"));
        assert!(options.uses_isolated_data());

        let inline = LaunchOptions::parse([
            "LumaClock",
            "-s",
            "--tab=general",
            "--profile=2.5",
            "--export-icon=/tmp/i.png",
            "--diagnostics",
        ]);
        assert!(inline.open_settings);
        assert_eq!(inline.initial_tab, SettingsTab::General);
        assert_eq!(inline.profile_seconds, Some(2.5));
        assert_eq!(inline.export_icon_path.as_deref(), Some("/tmp/i.png"));
        assert!(inline.run_diagnostics);
        assert!(inline.uses_isolated_data());

        let plain = LaunchOptions::parse(["LumaClock", "--tab", "bogus"]);
        assert!(!plain.open_settings);
        assert!(!plain.uses_isolated_data());
        assert_eq!(plain.initial_tab, SettingsTab::Appearance);
        assert_eq!(SettingsTab::ALL.len(), 4);
        assert_eq!(SettingsTab::parse("TIME"), Some(SettingsTab::Time));
    }
}
