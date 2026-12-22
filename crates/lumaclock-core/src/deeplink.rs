//! `lumaclock://` deep links.
//!
//! Supported links:
//! - `lumaclock://settings` — open the Settings window
//! - `lumaclock://preset/<id>` — apply a curated preset
//! - `lumaclock://reset-position` — move the clock to the top-right spot

use crate::preset::ClockPreset;

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum DeepLink {
    Settings,
    Preset(String),
    ResetPosition,
}

impl DeepLink {
    /// Parses a `lumaclock://` URL. Scheme, host and preset ids are matched
    /// case-insensitively; query strings and fragments are ignored.
    pub fn parse(url: &str) -> Option<Self> {
        let trimmed = url.trim();
        let (scheme, rest) = trimmed.split_once("://")?;
        if !scheme.eq_ignore_ascii_case("lumaclock") {
            return None;
        }
        let rest = rest.split(['?', '#']).next().unwrap_or("");
        let mut parts = rest.split('/').filter(|part| !part.is_empty());
        let host = parts.next()?;
        let path = parts.next();
        if parts.next().is_some() {
            return None;
        }
        if host.eq_ignore_ascii_case("settings") && path.is_none() {
            Some(DeepLink::Settings)
        } else if host.eq_ignore_ascii_case("reset-position") && path.is_none() {
            Some(DeepLink::ResetPosition)
        } else if host.eq_ignore_ascii_case("preset") {
            let id = path?.to_ascii_lowercase();
            if ClockPreset::preset(&id).is_some() {
                Some(DeepLink::Preset(id))
            } else {
                None
            }
        } else {
            None
        }
    }

    /// Parses the first deep link found among command-line arguments.
    pub fn first_in_args<I, S>(args: I) -> Option<Self>
    where
        I: IntoIterator<Item = S>,
        S: AsRef<str>,
    {
        args.into_iter().find_map(|arg| Self::parse(arg.as_ref()))
    }
}
