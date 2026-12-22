<p align="center">
  <img src="docs/icon.png" width="112" alt="LumaClock icon" />
</p>

<h1 align="center">LumaClock</h1>

<p align="center">
  <b>A tiny floating clock that stays exactly where you put it — even over full-screen apps.</b>
</p>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MITNC--1.0-red.svg" alt="License: MITNC-1.0" /></a>
  <img src="https://img.shields.io/badge/Platform-macOS%20%7C%20Windows%20%7C%20Linux-black.svg" alt="Platform: macOS, Windows, Linux" />
  <img src="https://img.shields.io/badge/Tauri-2-24C8DB.svg" alt="Tauri 2" />
  <img src="https://img.shields.io/badge/Swift%20AppKit-68%20tests%20passing-F05138.svg" alt="Swift AppKit: 68 tests passing" />
  <img src="https://img.shields.io/badge/Rust%20core-18%20tests%20passing-brightgreen.svg" alt="Rust core: 18 tests passing" />
  <img src="https://img.shields.io/badge/UI-React%2019%20%2B%20TypeScript-3178C6.svg" alt="UI: React 19 + TypeScript" />
</p>

<p align="center">
  <b>English</b> · <a href="README.zh-CN.md">简体中文</a>
</p>

---

LumaClock puts a calm, borderless `HH:mm:ss` clock on your desktop. It has no title bar, no window buttons and no chrome — just time. Drag it anywhere, pull any edge or corner to resize it, and keep it above every window. Six curated presets, a full set of color, background, typography and timing controls, and your own saved styles make it feel like yours, while a localization layer keeps the whole interface in English or Simplified Chinese.

The app ships as two implementations of the same product, sharing one version number and one feature set:

- **Swift/AppKit (`swift/`)** — the native macOS app. It is the lightest way to run LumaClock on a Mac (noticeably lower CPU and memory use than a webview-based build) and is the recommended macOS download.
- **Tauri v2 (repository root)** — a Rust backend (`lumaclock-core` + `src-tauri`) and a React 19 + TypeScript interface rendered in the system webview, building for **macOS 14+**, **Windows 10/11** and **Linux**.

Feature descriptions below apply to both builds; implementation details describe the Tauri project unless noted. The native macOS app has its own notes in [`swift/README.md`](swift/README.md).

<p align="center">
  <img src="docs/screenshots/en-appearance-dark.jpg" width="760" alt="LumaClock Appearance settings — dark mode, Mist preset" />
</p>

## Download

Prebuilt releases live on the [Releases](../../releases) page. Both implementations share one version number: pushing a `v*` tag such as `v2.0.2` publishes a single GitHub Release titled `LumaClock 2.0.2` containing both macOS builds and the Windows/Linux Tauri builds; tags with a pre-release suffix such as `v2.1.0-beta.1` are published as pre-releases. Every push to `main` refreshes the rolling `nightly` pre-release with the same set of assets.

| Platform | Build | Asset |
| --- | --- | --- |
| macOS (Apple Silicon) | Swift (native) — recommended | `LumaClock-2.0.2-macOS-arm64-swift.zip` |
| macOS (Intel) | Swift (native) — recommended | `LumaClock-2.0.2-macOS-x86_64-swift.zip` |
| macOS (Apple Silicon) | Tauri | `LumaClock-2.0.2-macOS-arm64-tauri.zip` |
| macOS (Intel) | Tauri | `LumaClock-2.0.2-macOS-x86_64-tauri.zip` |
| Windows (x64) | Tauri | `LumaClock-2.0.2-Windows-x64-setup.exe` |
| Linux (x64) | Tauri | `LumaClock-2.0.2-Linux-x86_64.AppImage` · `LumaClock-2.0.2-Linux-x86_64.deb` |

**macOS** — on a Mac prefer the **Swift** archive: it is the native AppKit app and uses less CPU and memory than the WebKit-based Tauri build, with the same features. Unzip either archive and move `LumaClock.app` into **Applications**. The build is ad-hoc signed (not notarized), so on first launch right-click the app and choose **Open** — or run:

```bash
xattr -dr com.apple.quarantine /Applications/LumaClock.app
```

**Windows** — run the installer. If SmartScreen warns about an unknown publisher, choose **More info → Run anyway**.

**Linux** — make the AppImage executable and run it, or install the `.deb`:

```bash
chmod +x LumaClock-*.AppImage && ./LumaClock-*.AppImage
sudo apt install ./LumaClock-*.deb
```

Click the LumaClock icon in the menu bar / system tray to open Settings; the clock appears in the top-right corner of your main screen.

Releases are built by GitHub Actions on macOS 15 (Apple Silicon), macOS 15 Intel, Windows and Ubuntu 22.04 runners — see [`.github/workflows/release.yml`](.github/workflows/release.yml). Every run executes the Rust core unit tests, the frontend type-check/build and the Swift unit tests before packaging, runs the runtime diagnostics for both macOS builds, and attaches `SHA256SUMS.txt` to every release. Both implementations live on `main`: the Tauri project at the repository root and the Swift package under `swift/`.

## Why LumaClock?

**Always on top — full-screen apps included.** The clock is a borderless, transparent, always-on-top window with no title bar, no window buttons and no taskbar or Dock entry. On macOS it joins every Space, stays visible beside full-screen apps and never appears in window cycling (`canJoinAllSpaces`, `fullScreenAuxiliary`, `stationary`, `ignoresCycle`, `hidesOnDeactivate = false`). On Windows it is a non-activating tool window (`WS_EX_TOOLWINDOW`, `WS_EX_NOACTIVATE`), so clicking it never pulls focus from your work. On Linux it is a taskbar-free, always-on-top window.

**Nothing between you and the time.** The clock window is created hidden and only appears once the interface has measured its natural size and reported it to the backend — so placement, sizing and first paint happen together, with no flash at the wrong size. The Settings window is a separate window, created on demand when you first open it.

**Drag to move. Drag an edge to resize.** Hold the clock face to move it anywhere (the cursor becomes a grab hand and the window uses the OS-native drag); eight invisible grab zones along the four edges and four corners overlap the visible pill border and scale it proportionally from 14 pt to 160 pt around the opposite anchor. Cursors update the moment the pointer reaches the border — no click needed — switching to the matching resize arrow. The size is clamped so the clock stays on screen, and the new font size is remembered.

**Nine preset spots on whichever display it is on.** **Settings → General → Position** shows a 3 × 3 miniature of the screen — four corners, four edge midpoints and the centre — and clicking a cell moves the clock there, with the current spot highlighted. With multiple displays the clock moves within the display it currently occupies, and the caption names that display; the quick menu offers the same nine spots under **Move to Position**. Dragging still overrides everything. The position is saved across launches and clamped back into the usable area if a display disappears.

**Six curated looks, endless custom ones.** Start with Mist, Minimal, Amber, Neon, Paper or Ink, then tune text color (22 everyday swatches), background style (transparent, glass or solid), fill color (18 swatches), tint strength, opacity, corner radius, drop shadow and glow. The custom picker accepts any color, and clicking the hex value opens an RGB / hex editor for exact 0–255 channels. Custom colors are appended after the built-in swatches (up to 20 most recent per row) so they are one click away next time — right-click a saved swatch to remove it; the swatch of the color currently in use stays pinned. Any manual tweak marks the look as *Custom*; timing and behaviour changes keep your active preset.

**Save any look as your own style.** Once you have dragged the clock somewhere you like and dialed in a color, typeface, size, background and glow, click **Save Current as Style** in **Appearance → My Styles** and give it a name. LumaClock snapshots the whole look — colors, typeface (including a chosen system font), weight, size, tracking, background style and fill, tint strength, corner radius, shadow, glow and the clock's on-screen position. Saved styles appear as preview cards right under the curated presets: click one to switch straight back after trying another preset, right-click to update it with the current look, rename or delete it, and the same list is available from the quick menu's **Appearance Presets** submenu. Up to 12 styles are kept, oldest dropped first, and they survive **Reset to Defaults**.

**Typography with taste.** Eight curated typefaces with live samples — System Rounded, System Sans, System Mono, Avenir Next, DIN Alternate, Futura, Georgia and Didot — plus **System Font**, which opens a searchable picker over every font family installed on your machine (enumerated with `fontdb`) with live `19:22` samples. Up to 20 recently used system fonts are remembered as chips below the picker, so switching back is one click; right-click a chip to remove it. Weights adapt to the faces each family actually ships with (including any system font), and size and tracking are one slider away.

**浮光 — light that flows.** The name LumaClock is rendered as "floating light": the app icon, the Settings preview and the tray glyph all share one open-dial stopwatch mark with hooked flow tails and five rippling, water-like flow lines that fill the opening — three longer middle lines flanked by two shorter outer lines, mirrored and centred evenly within the opening — drawn in a violet-to-cyan gradient on a transparent background — no card, no squircle — that reads like time streaming past. Each Settings sidebar tab gets its own line-art glyph in the same style — a sunrise over water for Appearance, a drawn "A" for Typography, a flowing stopwatch for Time and three sliders for General.

**Your system look, respected from the first frame.** The Appearance preview's Dark / Light switcher starts on whatever your system is currently using and follows system appearance changes live, until you pick a side yourself.

**Time your way.** 24-hour or 12-hour, seconds on or off, a blinking colon, a date line and a weekday. Date text and accessibility labels follow the interface language, and the clock window reflows automatically around whatever you show.

**English by default. 简体中文 built in.** Fresh installs start in English. Switch to Simplified Chinese in **Settings → General → Language** and the change is instant — sidebar, controls, native tray and quick menus, tray tooltip, window titles, date strings and accessibility labels all update without a relaunch.

**Quiet and local.** No network access, no analytics, no accounts, no special permissions. A single ticker aligned to wall-clock boundaries drives the face: once per second while seconds or the colon blink are visible, and once per minute when seconds are hidden and the blink is off. Ticks whose visible output is unchanged are skipped, and the ticker pauses while the window is hidden. The clock face is a small React component shared with the Settings preview; the Settings window is created lazily on first open and hidden rather than destroyed when closed, so reopening is instant. Native frosted glass comes from the OS (macOS vibrancy, Windows Acrylic); on Linux the glass background uses the translucent fill without native blur.

## Style presets

| Preset | Look | Background | Typeface | Best for |
| --- | --- | --- | --- | --- |
| **Mist** | Warm off-white digits on soft frosted glass | Glass, 55% dark tint | System Rounded · Semibold | Everyday use on any wallpaper |
| **Minimal** | Pure white digits, no chrome | Transparent | System Rounded · Medium | Clean desktops and dark wallpapers |
| **Amber** | Warm amber digits with a soft halo | Transparent | Avenir Next · Semibold | Cozy, low-key setups |
| **Neon** | Mint digits with a neon bloom | Transparent | System Rounded · Bold | Dark wallpapers and playful setups |
| **Paper** | Cream serif digits on a dark card | Solid, 94% warm charcoal | Georgia · Regular | Reading-heavy or retro desktops |
| **Ink** | Near-black DIN digits | Transparent | DIN Alternate · Bold | Light wallpapers |

## Requirements

- **macOS 14 Sonoma or later** (Apple Silicon or Intel). The Swift build needs only the Xcode Command Line Tools; the Tauri build needs the toolchain below to build from source. Prebuilt downloads need nothing extra.
- **Windows 10 or 11 (x64)** with the Microsoft Edge WebView2 runtime — preinstalled on Windows 11 and current Windows 10.
- **Linux (x64)** with WebKitGTK 4.1 and an AppIndicator-compatible tray host (GNOME needs the AppIndicator extension). On Debian/Ubuntu:

  ```bash
  sudo apt install libwebkit2gtk-4.1-0 libayatana-appindicator3-1 librsvg2-2
  ```

- **Building the Tauri build from source:** Node.js 20.19+ (22 LTS recommended), npm and a current stable Rust toolchain. On Debian/Ubuntu also install the build packages:

  ```bash
  sudo apt install build-essential curl wget file libssl-dev libxdo-dev \
    libwebkit2gtk-4.1-dev libayatana-appindicator3-dev librsvg2-dev patchelf
  ```

- **Building the Swift build from source:** macOS 14+ with Xcode / the Xcode Command Line Tools (Swift 6 toolchain, no third-party dependencies).

## Quick start

Tauri build (all platforms):

```bash
git clone <repository-url> LumaClock
cd LumaClock
npm install

# Run in development (Vite dev server on 127.0.0.1:1420 + debug app)
npm run tauri dev

# Build release bundles for the current platform
npm run tauri build
```

Native Swift build (macOS):

```bash
cd swift
make app            # build swift/dist/LumaClock.app (ad-hoc signed)
make run            # build and open it
make test           # 68 Swift unit tests
make diagnostics    # 102 runtime checks against the built app
```

Both builds can also be driven from the repository root:

```bash
make app              # Tauri: src-tauri/target/release/bundle/macos/LumaClock.app (ad-hoc signed)
make run              # build and open the Tauri app
make swift-app        # Swift: swift/dist/LumaClock.app (ad-hoc signed)
make swift-run        # build and open the Swift app
make test             # Tauri core tests + frontend build, then Swift tests on macOS
```

On first launch a small icon appears in the menu bar / system tray and the floating clock settles in the top-right corner of your main screen.

> **Signing:** local macOS builds are ad-hoc signed, which is enough to run on your own Mac. For distribution outside your machine, sign with a Developer ID certificate and notarize the app; on Windows, sign the installer to avoid SmartScreen warnings.

## How to use

| Action | Gesture |
| --- | --- |
| **Move the clock** | Drag the clock face. The cursor becomes a grab hand over the clock. |
| **Resize the clock** | Hover any edge or corner — the cursor turns into the matching resize arrow immediately — then drag. Font size scales proportionally between 14 pt and 160 pt. |
| **Quick menu** | Right-click (or Control-click) the clock, or right-click the menu-bar / tray icon. |
| **Open Settings** | Left-click the menu-bar / tray icon, choose **Open Settings…** from the quick menu, or launch LumaClock again (single instance). |
| **Close Settings** | Click the close button or press `⌘W` / `Alt+F4`. LumaClock keeps running. |
| **Lock position** | Settings → General → Lock position, or the quick menu. Moving and resizing are disabled; right-clicking still opens the menu so you can unlock it. |
| **Move to a preset spot** | Quick menu → Move to Position → pick one of nine spots, or click a cell in Settings → General → Position. The clock moves within the display it currently occupies. |
| **Save and recall a look** | Settings → Appearance → My Styles → **Save Current as Style**, or right-click the clock → Appearance Presets → pick a saved style. Right-click a saved style card to update it with the current look, rename or delete it. |
| **Quit** | Quick menu → Quit LumaClock, or `⌘Q` while Settings is focused. |

On macOS LumaClock runs as a menu-bar-only agent (`LSUIElement`), so it has no Dock icon and does not appear in `⌘Tab`; on Windows and Linux it lives in the system tray and the clock stays out of the taskbar. Closing the Settings window never quits the app. The clock is clamped to the usable area of a screen so it cannot get lost under the menu bar or taskbar, and its position is remembered across launches. When Settings is focused, the macOS menu bar offers **LumaClock** (About, Settings `⌘,`, Hide, Quit `⌘Q`), **Edit** (undo, cut, copy, paste, select all) and **Window** (Close `⌘W`, Minimize `⌘M`).

## Deep links & command line

LumaClock registers the `lumaclock://` URL scheme (macOS via `CFBundleURLTypes`; Windows and Linux through the deep-link plugin):

| Link | Effect |
| --- | --- |
| `lumaclock://settings` | Open (or focus) the Settings window |
| `lumaclock://preset/<id>` | Apply a curated preset — `mist`, `minimal`, `amber`, `neon`, `paper` or `ink` |
| `lumaclock://reset-position` | Move the clock back to the top-right spot on its current display |

```bash
open "lumaclock://preset/neon"      # macOS
LumaClock "lumaclock://settings"    # or pass the URL straight on the command line
```

Links work both on a cold launch and while the app is already running; a second launch forwards its arguments to the running instance (single instance).

The binary also accepts automation flags, mirroring the original Swift implementation:

| Flag | Effect |
| --- | --- |
| `--settings`, `-s` | Open Settings on launch |
| `--tab <appearance\|typography\|time\|general>` (or `--tab=…`) | Select the Settings section |
| `--diagnostics` | Run headless PASS/FAIL checks against the real app and exit `0`/`1` |
| `--render <dir>` (or `--render=…`) | Render Settings tabs and the floating clock to PNGs with the real WebView (macOS) |
| `--profile <seconds>` (or `--profile=…`) | Measure steady-state CPU, wakeups and memory footprint; optional `--profile-label <name>` and `--profile-close-settings` (macOS) |
| `--export-icon <path>` (or `--export-icon=…`) | Write the 1024 × 1024 app icon PNG to `path` and exit |

`--diagnostics`, `--render` and `--profile` always run on a throwaway temporary data directory, so they never read or modify your real preferences, saved styles or window position.

```bash
LumaClock --diagnostics
LumaClock --render /tmp/lumaclock-render
LumaClock --profile 10 --settings --profile-close-settings
LumaClock --export-icon /tmp/lumaclock-icon.png
```

## Screenshots

| Appearance — dark | Typography |
| --- | --- |
| ![Appearance tab, dark mode](docs/screenshots/en-appearance-dark.jpg) | ![Typography tab, dark mode](docs/screenshots/en-typography-dark.jpg) |
| **Time** | **General & language** |
| ![Time tab, dark mode](docs/screenshots/en-time-dark.jpg) | ![General tab, dark mode](docs/screenshots/en-general-dark.jpg) |
| **Ink preset on a light desktop (light UI)** | **Neon preset (dark UI)** |
| ![Ink preset, light mode](docs/screenshots/en-appearance-light.jpg) | ![Neon preset, dark mode](docs/screenshots/en-appearance-neon.jpg) |

Screenshots are rendered from the built React frontend. Chinese-language screenshots are in the [Chinese README](README.zh-CN.md).

## Settings reference

| Tab | What you can change |
| --- | --- |
| **Appearance** | Six style presets; **My Styles** — save the current look (colors, typeface, size, background, glow and clock position) as a named style, up to 12, click to apply, right-click to update with the current look, rename or delete; text color (22 built-in swatches plus up to 20 saved custom colors); background style (transparent, glass or solid); fill color (18 built-in swatches plus up to 20 saved custom colors); custom color picker with an RGB / hex editor (click the hex value); tint strength or opacity; corner radius (0–44 pt); drop shadow and glow strength (0–100%); preview backdrop that starts on and follows the current system appearance until you choose Dark or Light (and returns to the system setting whenever you save or apply a saved style). |
| **Typography** | Eight curated typefaces with live samples; a System Font row with a searchable picker over all installed font families (the choice persists across launches and is cleared by picking a preset again); up to 20 recently used system fonts shown as one-click chips (right-click to remove); weight segmented control that only offers weights the effective family ships with; font size (14–160 pt); tracking (−1.0 to +6.0 pt). |
| **Time** | 24-hour or 12-hour format; show seconds; blink colon; show date; show weekday. |
| **General** | Language (English / 简体中文); clock opacity (35–100%); lock position; nine preset positions on the current display (3 × 3 grid, current spot highlighted, current display named); launch at login; reset to defaults; quit. |

A few behaviours worth knowing:

- **Custom look:** changing any appearance control clears the selected preset and any active saved style, and shows a *Custom* badge. Choosing a System Font also counts as a custom look; clicking any curated preset card switches back to that preset's typeface. Changing time, language, opacity or lock state keeps the active preset or saved style.
- **Saved styles:** **Save Current as Style** captures the current appearance plus where the clock sits on screen, and marks the new style as active. Applying a saved style restores all of it in one click — including the clock's position — and deselects any curated preset; picking a curated preset deselects the saved style. Up to 12 styles are kept (the oldest is dropped when a 13th is saved); styles are listed oldest to newest, and the right-click menu on each card can update it with the current look and position, rename it, or delete it (deleting the active style leaves the clock's current look in place). Saved styles are kept by **Reset to Defaults** (only the selection is cleared). Saving a style or switching to a saved one — from the cards or from the quick menu — also returns the preview's Dark / Light switcher to the current system appearance and resumes following system changes; saved styles never force a backdrop, while curated presets still pick the backdrop that suits their look (Ink → Light).
- **Custom colors:** picking a color with the custom picker — or typing exact values in the RGB / hex editor opened from the hex label — appends it after the built-in swatches of the same row (text and fill have separate histories). Built-in swatches are never removed, re-picking a saved color moves it to the end, and only the 20 most recent custom colors are kept per row. Right-click any saved custom swatch and choose **Remove Color** to delete it; the swatch of the color currently in use cannot be removed, and removing another swatch never changes the clock's current color.
- **Recent system fonts:** choosing a font from **System Font** records it in a *Recently Used* strip below the picker (newest kept, duplicates moved to the end, at most 20). Click a chip to switch back, right-click and choose **Remove from Recently Used** to forget it — the active font is never changed by a removal.
- **Reset to Defaults:** restores the Mist preset and every timing/behaviour value, but keeps your chosen language, saved custom colors, saved styles, recent system fonts and the clock's current position.
- **Launch at login:** uses the platform's login-item mechanism (a LaunchAgent on macOS, the Run key on Windows, an XDG autostart entry on Linux). Move LumaClock into `/Applications` before enabling it on macOS for the most reliable login item.
- **Full-screen behaviour:** on macOS the clock stays above normal windows and full-screen Spaces, joins other apps' window sets so three-finger Space swipes do not sweep it away, and is clamped to the visible screen frame so it will not cover the menu bar in normal use. On Windows and Linux it is a borderless always-on-top window kept inside the screen's work area.

## Language & localization

- **Default:** English. New installs and preference files without a language field resolve to English.
- **Switch live:** Settings → General → Language → English / 简体中文. The UI updates immediately from the shared preferences state; native tray and quick-menu labels are rebuilt from the same change.
- **Localized content:** tab titles and subtitles, sidebar hints, preset names and blurbs, typeface names and taglines, weight names, helper text, dialogs, menus, tray tooltip, date text (`Dec 21 · Mon` vs `12月21日 · 周一`) and accessibility labels.
- **Adding a language:** UI copy lives in `src/i18n.ts`, native menu and tray strings in `src-tauri/src/tray.rs`, and the language enum in `crates/lumaclock-core/src/preferences.rs` (`AppLanguage`). Add a variant, fill in the strings, and the Language picker picks it up.

## Data & privacy

LumaClock stores everything locally and talks to nothing.

- **Preferences:** the Tauri build keeps `preferences.json` in the platform data directory under `LumaClock/` — `~/Library/Application Support/LumaClock/` on macOS, `%APPDATA%\LumaClock\` on Windows, `~/.local/share/LumaClock/` on Linux — including `savedStyles`, `activeStyleID` and recent colors/fonts. The clock's last top-left position is stored next to it in `window.json`, and the Settings window frame in `settings-window.json`. The Swift build keeps the same preferences in `UserDefaults` under `com.lumaclock.app`.
- **Network:** none. No analytics, crash reporting, accounts or update checks.
- **Permissions:** none requested. No Accessibility, Screen Recording, Camera, Microphone or Full Disk Access entitlements.
- **Reset everything:** quit LumaClock and delete the `LumaClock` folder in the data directory above. The in-app **Reset to Defaults** button restores settings but keeps your language, saved custom colors, saved styles, recent system fonts and the clock's position.

## Architecture

```text
clock/
├── crates/
│   └── lumaclock-core/            # Pure Rust models — no UI, no platform code
│       └── src/                   # preferences, presets, saved styles, palette, colors,
│                                  # fonts & weights, time formatting, position and
│                                  # edge-resize geometry, deep links, launch options
│                                  # (18 unit tests)
├── src-tauri/                     # Tauri v2 backend (lumaclock_lib)
│   ├── src/
│   │   ├── lib.rs                 # App setup: plugins, deep links, windows, tray, menu events
│   │   ├── window.rs              # Clock/settings windows, placement, frame persistence,
│   │   │                          # edge resize, glass effects, monitor work areas
│   │   ├── tray.rs                # Tray icon, native quick menu and macOS app menu (EN/ZH)
│   │   ├── commands.rs            # IPC commands + preferences broadcast
│   │   ├── store.rs               # ClockPreferences persistence (preferences.json)
│   │   ├── state.rs               # AppState: store, saved window origin and settings frame
│   │   ├── diagnostics.rs         # --diagnostics headless checks
│   │   ├── render.rs              # --render WKWebView snapshots
│   │   ├── profile.rs             # --profile CPU / wakeups / memory probe
│   │   ├── export.rs              # --export-icon 1024 px PNG export
│   │   ├── fonts.rs               # Installed font catalog (fontdb) and weights
│   │   └── platform.rs            # Per-OS window tweaks (Spaces, no-activate, …)
│   ├── capabilities/              # Tauri permission scopes
│   ├── icons/                     # App, 1024 px export and template tray icons
│   ├── Info.plist                 # LSUIElement + lumaclock:// URL scheme on macOS
│   └── tauri.conf.json
├── src/                           # React 19 + TypeScript frontend (Vite)
│   ├── ClockView.tsx              # Floating clock window: drag, edge resize, menu
│   ├── ClockFace.tsx              # Clock face shared by the clock and previews
│   ├── SettingsView.tsx           # Settings shell, sidebar, backdrop logic, tab events
│   ├── PreviewCard.tsx            # Live preview and Dark / Light switcher
│   ├── tabs/                      # Appearance, Typography, Time, General
│   ├── components.tsx             # Controls, dialogs, color editor, position grid
│   ├── clock.ts                   # Formatting, colors, font stacks, sample states
│   ├── i18n.ts                    # English and Simplified Chinese copy
│   ├── api.ts / state.tsx / types.ts
│   └── styles.css                 # Light and dark themes
├── swift/                         # Native macOS app (Swift 6, AppKit + SwiftUI settings)
│   ├── Package.swift
│   ├── Sources/                   # LumaClock entry + LumaClockKit (App, Clock, Models,
│   │                              # Settings, Store, Diagnostics)
│   ├── Tests/LumaClockTests/      # 68 unit tests
│   ├── Resources/                 # Info.plist, AppIcon.icns, icon_1024.png
│   ├── scripts/                   # build_app.sh, make_icon.sh, render_screenshots.sh
│   ├── Makefile                   # app, run, test, diagnostics, render, icon, clean
│   └── README.md / README.zh-CN.md  # Native-build notes
├── scripts/set-version.sh         # Bump / check the shared version across both builds
├── public/icon.png
├── index.html                     # ?view=clock and ?view=settings entry
├── docs/                          # Icon and screenshots
├── .github/workflows/release.yml  # Shared CI: tests, Swift + Tauri builds, Releases
├── Makefile                       # Root targets for both builds
├── LICENSE
├── README.md
└── README.zh-CN.md
```

A few design decisions keep the app small and predictable:

- **Two implementations, one version.** The Tauri and Swift builds live side by side on `main` and share one version number (`scripts/set-version.sh <version>` updates every manifest; `--check` verifies them in CI). macOS is published as both a `-swift` and a `-tauri` archive, and Windows/Linux use the Tauri build.
- **Pure core crate.** Every rule — presets, saved styles, palette, weight resolution, time formatting, preset-position and edge-resize geometry, deep-link parsing and launch-option parsing — lives in `lumaclock-core`, with no Tauri or UI dependencies, and is covered by 18 unit tests. The backend and the frontend both mirror those rules.
- **Single source of truth in the backend.** `Store` owns one `ClockPreferences` value and persists it as JSON on every change. Each mutation broadcasts `preferences-changed` to both windows, rebuilds the tray menu and updates the native glass effect, so the clock, Settings and the tray never disagree.
- **Two views, one frontend bundle.** `index.html?view=clock` renders the floating clock and `index.html?view=settings` renders Settings. The clock window starts hidden; once the frontend measures its natural size it calls `resize_clock`, and the backend places the window (saved origin or the primary display's top-right spot), sizes it and shows it in one step.
- **Native where it matters.** Window transparency, always-on-top, drag-to-move, edge-resize frames, frosted glass (macOS vibrancy, Windows Acrylic), the tray icon and both native menus are OS-native; the webview only draws the clock face and the settings interface.
- **Everything scales with the font size.** Padding, shadow radii, corner radius, date size and tracking are all derived from `fontSize`, and the same geometry drives the floating clock and the Settings previews.
- **Typed localization.** `src/i18n.ts` builds the UI strings from the language value; `tray.rs` does the same for native menu labels.
- **Self-contained.** No telemetry, no network calls, no runtime permissions; the only data written is the two JSON files described above.

## Development

```bash
# Tauri build (repository root)
npm install
npm run tauri dev      # Vite dev server + debug app
npm run build          # tsc --noEmit && vite build → dist-ui/
npm run tauri build    # release bundles for the current platform
cargo test --manifest-path crates/lumaclock-core/Cargo.toml   # 18 core unit tests

# Tauri automation modes (isolated temp data directory, never touch real settings)
BIN=src-tauri/target/release/bundle/macos/LumaClock.app/Contents/MacOS/LumaClock
$BIN --diagnostics                                   # 73 headless PASS/FAIL checks
$BIN --render /tmp/lumaclock-render                  # 21 PNG snapshots (macOS)
$BIN --profile 10 --settings --profile-close-settings
$BIN --export-icon /tmp/lumaclock-icon.png

# Native Swift build (swift/)
cd swift
swift test --disable-sandbox                         # 68 unit tests
make app && make diagnostics                         # build + 102 runtime checks
```

| Make target | Effect |
| --- | --- |
| `make app` | Build the Tauri macOS release app bundle and ad-hoc sign it |
| `make run` | Build and open the Tauri macOS app bundle |
| `make dev` | Run the Tauri app in development mode |
| `make test` | Tauri core unit tests + frontend type-check/build, then Swift unit tests on macOS |
| `make test-tauri` / `make test-swift` | Run only the Tauri or only the Swift test suite |
| `make swift-app` / `make swift-run` | Build (and open) the native Swift macOS app bundle |
| `make swift-diagnostics` | Run the 102 Swift runtime checks against the built app |
| `make clean` | Remove frontend, Rust and Swift build artifacts |

The Swift package also has its own targets in `swift/Makefile` (`app`, `run`, `test`, `diagnostics`, `render`, `icon`, `clean`).

**Test coverage:** the 18 Rust unit tests cover time formatting (24/12-hour, midnight/noon, English and Chinese dates), edge-resize geometry (anchors, proportional scaling, clamping, monotonicity for all eight edges), preset-position geometry (all nine anchors, exact centring, edge margins, oversized clamping, secondary-display origins, grid coordinates, localized names), preferences (defaults, round-trip, legacy payloads, normalization, weight resolution, preset isolation, reset semantics), built-in palette completeness and uniqueness, recent custom-color history (append, dedupe, 20-entry cap, removal), RGB / hex input parsing, font/weight resolution, saved styles (saving the current look, switching back after a preset, editing clears the active style, updating in place, rename/delete/12-style cap, normalization and stale-id cleanup, survival across reset), `lumaclock://` deep-link parsing and CLI launch-option parsing. The frontend is type-checked with `tsc --noEmit` and built by Vite on every CI run; on macOS `--diagnostics` runs 73 headless checks against the real Tauri app. The native Swift build adds 68 unit tests and 102 runtime diagnostics covering the same feature set; see [`swift/README.md`](swift/README.md) for the full breakdown.

**Continuous integration & releases:** [`.github/workflows/release.yml`](.github/workflows/release.yml) runs on every push to `main`, every `v*` tag, pull requests and manual dispatches. A test job runs the core unit tests, the frontend build and `scripts/set-version.sh --check` on Ubuntu; a Tauri build matrix then produces bundles on `macos-15` (arm64), `macos-15-intel` (x86_64), `windows-latest` (x64, NSIS installer) and `ubuntu-22.04` (x64, AppImage and `.deb`), while a Swift matrix builds the native app on `macos-15` and `macos-15-intel` (running the unit tests and, on arm64, the runtime diagnostics), and:

- a push to `main` refreshes the rolling **Nightly** pre-release (`nightly`) with all six assets: both macOS builds (Swift and Tauri) and the Windows/Linux Tauri installers;
- pushing a version tag such as `v2.0.2` publishes one GitHub Release titled `LumaClock 2.0.2`, merges the tag version into the Tauri config and stamps it into the Swift `Info.plist` for that build (so every platform reports the released version), and attaches `LumaClock-2.0.2-macOS-<arch>-swift.zip`, `LumaClock-2.0.2-macOS-<arch>-tauri.zip`, the Windows/Linux Tauri assets and `SHA256SUMS.txt`. Tags with a pre-release suffix such as `v2.1.0-beta.1` are published as GitHub pre-releases.

```bash
git tag v2.0.2
git push origin v2.0.2   # builds and publishes the release
```

Pull requests run the same tests and builds but never publish anything. The workflow uses the built-in `GITHUB_TOKEN` with `contents: write` on the release job, so no extra secrets are required. To ship notarized macOS builds later, add Developer ID signing and `xcrun notarytool` steps after the bundles are built; the packaging steps already keep the app bundles intact with `ditto`.

> **Repository layout & versioning:** both implementations live on `main` — the Tauri project at the repository root and the native Swift package under `swift/`. They share one version number (currently 2.0.2): `scripts/set-version.sh <version>` updates every manifest, `swift/Resources/Info.plist` and `swift/Sources/LumaClockKit/Models/AppInfo.swift` together, and CI verifies they agree. A release is one tag, one GitHub Release, and two macOS builds plus the Windows/Linux Tauri builds.

## Contributing

Issues and pull requests are welcome. A few guidelines keep the project coherent:

1. Run `make test` (Tauri core tests + frontend build, plus the Swift unit tests on macOS) before opening a PR.
2. Add new interface copy to both English and Simplified Chinese in `src/i18n.ts` and `src-tauri/src/tray.rs` (Tauri), and in `swift/Sources/LumaClockKit/Models/L10n.swift` (Swift). Changes that affect behaviour should normally land in both implementations so they stay at feature parity.
3. Keep the clock window borderless, transparent, always-on-top and free of chrome; window-level behaviour belongs in `src-tauri/src/window.rs` / `platform.rs` (Tauri) and `swift/Sources/LumaClockKit/Clock/` (Swift).
4. Keep the runtime offline and free of telemetry.
5. Keep pull requests focused; small, reviewable changes are merged fastest.

By contributing, you agree that your contribution is licensed under the same MITNC-1.0 terms as the rest of the project, and that you have the right to submit it.

## License

[![License: MITNC-1.0](https://img.shields.io/badge/License-MITNC--1.0-red.svg)](LICENSE)

LumaClock is released under the **MIT + NO CLAUDE License (MITNC-1.0)**, SPDX identifier `LicenseRef-MITNC-1.0`. See [LICENSE](LICENSE) for the full text.

In short: MIT-style permissive terms — use, copy, modify, merge, publish, distribute, sublicense and sell — for everyone **except Anthropic, PBC** and its affiliates, personnel acting on its behalf, and its crawlers, training/evaluation pipelines, products and internal models, against which all rights are reserved. The exclusion and reserved text-and-data-mining rights are in Section 2 of the license and must be preserved in copies and derivative works. Upstream license and rationale: [the-shop/mitnc](https://github.com/the-shop/mitnc).

> **Note:** MITNC-1.0 is **source-available**, not OSI-approved open source, because the Open Source Definition forbids restrictions targeting specific persons or organizations (OSD §5). It is derived from MIT. This summary is not legal advice; read the [full license](LICENSE) or consult counsel for your jurisdiction. If you fork the project, replace the copyright line in `LICENSE` with your own name or organization.

LumaClock is built with open-source software — Tauri, React, Vite and their dependencies (see `package.json` and `Cargo.lock`) — for the cross-platform build; the native Swift build uses only Apple frameworks. The typefaces it offers are system fonts supplied by your operating system. LumaClock is an independent project and is not affiliated with Apple Inc. or Microsoft Corporation; macOS and Windows are trademarks of their respective owners, and Linux is the registered trademark of Linus Torvalds.

---

<p align="center"><sub>Built by d3run · <a href="README.zh-CN.md">阅读中文文档</a></sub></p>
