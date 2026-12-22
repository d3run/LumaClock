//! Command-line launch options for automation and QA.
//!
//! Mirrors the original Swift `LaunchOptions`: `--settings` / `-s`,
//! `--tab <appearance|typography|time|general>`, `--diagnostics`,
//! `--export-icon <path>`, `--profile <seconds>` (with `--profile-label` and
//! `--profile-close-settings`) and `--render <dir>`.

#[derive(Debug, Clone, Copy, PartialEq, Eq, Default)]
pub enum SettingsTab {
    #[default]
    Appearance,
    Typography,
    Time,
    General,
}

impl SettingsTab {
    pub const ALL: [SettingsTab; 4] = [
        SettingsTab::Appearance,
        SettingsTab::Typography,
        SettingsTab::Time,
        SettingsTab::General,
    ];

    pub fn as_str(self) -> &'static str {
        match self {
            SettingsTab::Appearance => "appearance",
            SettingsTab::Typography => "typography",
            SettingsTab::Time => "time",
            SettingsTab::General => "general",
        }
    }

    pub fn parse(value: &str) -> Option<Self> {
        match value.trim().to_ascii_lowercase().as_str() {
            "appearance" => Some(SettingsTab::Appearance),
            "typography" => Some(SettingsTab::Typography),
            "time" => Some(SettingsTab::Time),
            "general" => Some(SettingsTab::General),
            _ => None,
        }
    }
}

#[derive(Debug, Clone, PartialEq, Default)]
pub struct LaunchOptions {
    pub open_settings: bool,
    pub initial_tab: SettingsTab,
    pub run_diagnostics: bool,
    pub render_directory: Option<String>,
    pub profile_seconds: Option<f64>,
    pub profile_label: Option<String>,
    pub profile_close_settings: bool,
    pub export_icon_path: Option<String>,
}

impl LaunchOptions {
    /// Parses arguments in `CommandLine.arguments` form (program name first).
    pub fn parse<I, S>(arguments: I) -> Self
    where
        I: IntoIterator<Item = S>,
        S: AsRef<str>,
    {
        let args: Vec<String> = arguments
            .into_iter()
            .map(|arg| arg.as_ref().to_string())
            .collect();
        let mut options = LaunchOptions::default();
        let mut index = 1;
        while index < args.len() {
            let argument = args[index].as_str();
            match argument {
                "--settings" | "-s" => options.open_settings = true,
                "--diagnostics" => options.run_diagnostics = true,
                "--tab" => {
                    if let Some(value) = args.get(index + 1) {
                        if let Some(tab) = SettingsTab::parse(value) {
                            options.initial_tab = tab;
                            index += 1;
                        }
                    }
                }
                "--profile" => {
                    if let Some(value) = args.get(index + 1) {
                        if let Ok(seconds) = value.parse::<f64>() {
                            options.profile_seconds = Some(seconds);
                            index += 1;
                        }
                    }
                }
                "--profile-label" => {
                    if let Some(value) = args.get(index + 1) {
                        options.profile_label = Some(value.clone());
                        index += 1;
                    }
                }
                "--profile-close-settings" => options.profile_close_settings = true,
                "--export-icon" => {
                    if let Some(value) = args.get(index + 1) {
                        options.export_icon_path = Some(value.clone());
                        index += 1;
                    }
                }
                "--render" => {
                    if let Some(value) = args.get(index + 1) {
                        options.render_directory = Some(value.clone());
                        options.open_settings = true;
                        index += 1;
                    }
                }
                _ => {
                    if let Some(value) = argument.strip_prefix("--tab=") {
                        if let Some(tab) = SettingsTab::parse(value) {
                            options.initial_tab = tab;
                        }
                    } else if let Some(value) = argument.strip_prefix("--render=") {
                        options.render_directory = Some(value.to_string());
                        options.open_settings = true;
                    } else if let Some(value) = argument.strip_prefix("--profile=") {
                        if let Ok(seconds) = value.parse::<f64>() {
                            options.profile_seconds = Some(seconds);
                        }
                    } else if let Some(value) = argument.strip_prefix("--export-icon=") {
                        options.export_icon_path = Some(value.to_string());
                    }
                }
            }
            index += 1;
        }
        options
    }

    /// Diagnostics, render and profile runs use an isolated data directory so
    /// they never touch the user's real preferences.
    pub fn uses_isolated_data(&self) -> bool {
        self.run_diagnostics || self.render_directory.is_some() || self.profile_seconds.is_some()
    }
}
