<p align="center">
  <img src="../docs/icon.png" width="112" alt="LumaClock icon" />
</p>

<h1 align="center">LumaClock</h1>

<p align="center">
  <b>A tiny floating clock that stays exactly where you put it — even over full-screen apps.</b>
</p>

<p align="center">
  <a href="../LICENSE"><img src="https://img.shields.io/badge/License-MITNC--1.0-red.svg" alt="License: MITNC-1.0" /></a>
  <img src="https://img.shields.io/badge/Platform-macOS%2014%2B-black.svg" alt="Platform: macOS 14+" />
  <img src="https://img.shields.io/badge/Swift-6.0-orange.svg" alt="Swift 6.0" />
  <img src="https://img.shields.io/badge/Dependencies-none-brightgreen.svg" alt="Dependencies: none" />
  <img src="https://img.shields.io/badge/Tests-68%20passing-brightgreen.svg" alt="Tests: 68 passing" />
  <img src="https://img.shields.io/badge/Runtime%20checks-102%20passing-blue.svg" alt="Runtime checks: 102 passing" />
</p>

<p align="center">
  <b>English</b> · <a href="README.zh-CN.md">简体中文</a>
</p>

> **Native macOS build.** This is the Swift/AppKit implementation of LumaClock, living in `swift/` alongside the cross-platform Tauri build at the repository root. Both share one version number and one feature set; see the [root README](../README.md) for every download (macOS is published as both `-swift` and `-tauri` archives) and the unified build and release pipeline.

---

LumaClock is a native macOS menu-bar utility that puts a calm, borderless `HH:mm:ss` clock on your desktop. It has no title bar, no window buttons and no chrome — just time. Drag it anywhere, pull any edge or corner to resize it, and it stays above every window and across every Space, including other apps' full-screen Spaces. Six curated presets, a full set of color, background, typography and timing controls, and your own saved styles make it feel like yours, while a typed localization layer keeps the whole interface in English or Simplified Chinese.

<p align="center">
  <img src="../docs/screenshots/en-appearance-dark.jpg" width="760" alt="LumaClock Appearance settings — dark mode, Mist preset" />
</p>

## Download

Prebuilt, ad-hoc signed releases live on the [Releases](../../../releases) page. LumaClock shares one version number across both implementations: every push to `main` refreshes the rolling **Nightly** pre-release, and pushing a `v*` tag publishes a unified release titled `LumaClock <version>` containing the Swift macOS archives alongside the Tauri builds:

| Mac | Asset |
| --- | --- |
| Apple Silicon (M1–M4) | `LumaClock-<version>-macOS-arm64-swift.zip` |
| Intel | `LumaClock-<version>-macOS-x86_64-swift.zip` |

1. Unzip the archive and move `LumaClock.app` into **Applications**.
2. The build is ad-hoc signed (not notarized), so on first launch right-click the app and choose **Open** — or run:
   ```bash
   xattr -dr com.apple.quarantine /Applications/LumaClock.app
   ```
3. Click the stopwatch icon in the menu bar to open Settings; the clock appears in the top-right corner of your main screen.

The native build is packaged by GitHub Actions on macOS 15 (Apple Silicon) and macOS 15 Intel runners through the shared workflow at [`../.github/workflows/release.yml`](../.github/workflows/release.yml). Each build runs the unit tests and the runtime diagnostics before it is packaged, and `SHA256SUMS.txt` is attached to every release. The Tauri build of the same version is published in the same release as `-tauri` archives; on macOS the Swift build is the lighter one (lower CPU and memory) and is the recommended download.

## Why LumaClock?

**Always on top — full-screen apps included.** The clock is a `.statusBar`-level `NSPanel` with `.canJoinAllSpaces`, `.canJoinAllApplications`, `.fullScreenAuxiliary`, `.stationary` and `.ignoresCycle`. It follows you across Spaces, refuses to hide when another app goes full-screen, never shows up in window cycling, and — because it joins other apps' sets — is not swept away by Mission Control's three-finger Space swipes; if the Space does change, the panel re-asserts itself as soon as the transition settles.

**Nothing between you and the time.** The panel is borderless, non-activating and button-free — there is not a single `NSButton` in its hierarchy. Clicking the clock never steals keyboard focus from the app you are working in, and it never takes a Dock icon.

**Drag to move. Drag an edge to resize.** Hold the clock face to move it anywhere; eight invisible grab zones along the four edges and four corners overlap the visible pill border and scale it proportionally from 14 pt to 160 pt around the opposite anchor. Cursors update the moment the pointer reaches the border — no click needed — switching to the matching resize arrow, and the open hand over the face; the size is clamped so the clock stays on screen, and the new font size is remembered.

**Nine preset spots on whichever display it is on.** **Settings → General → Position** shows a 3 × 3 miniature of the screen — four corners, four edge midpoints and the centre — and clicking a cell moves the clock there, with the current spot highlighted. With multiple displays the clock moves within the display it currently occupies, and the caption names that display; the quick menu offers the same nine spots under **Move to Position**. Dragging still overrides everything, and `lumaclock://reset-position` returns to the top-right spot of the current display.

**Six curated looks, endless custom ones.** Start with Mist, Minimal, Amber, Neon, Paper or Ink, then tune text color (22 everyday swatches), background style (transparent, frosted glass or solid), fill color (18 swatches), tint strength, opacity, corner radius, drop shadow and glow. The custom picker accepts any color, and clicking the hex value opens an RGB / hex editor for exact 0–255 channels. Custom colors are appended after the built-in swatches (up to 20 most recent per row) so they are one click away next time — right-click a saved swatch to remove it; the swatch of the color currently in use stays pinned. Any manual tweak marks the look as *Custom*; timing and behaviour changes keep your active preset.

**Save any look as your own style.** Once you have dragged the clock somewhere you like and dialed in a color, typeface, size, background and glow, click **Save Current as Style** in **Appearance → My Styles** and give it a name. LumaClock snapshots the whole look — colors, typeface (including a chosen system font), weight, size, tracking, background style and fill, tint strength, corner radius, shadow, glow and the clock's on-screen position. Saved styles appear as preview cards right under the curated presets: click one to switch straight back after trying another preset, right-click to update it with the current look, rename or delete it, and the same list is available from the quick menu's **Appearance Presets** submenu. Up to 12 styles are kept, oldest dropped first, and they survive **Reset to Defaults**.

**Typography with taste.** Eight curated typefaces with live samples — System Rounded, System Sans, System Mono, Avenir Next, DIN Alternate, Futura, Georgia and Didot — plus **System Font**, which opens a searchable picker over every font family installed on your Mac with live `19:22` samples. Up to 20 recently used system fonts are remembered as chips below the picker, so switching back is one click; right-click a chip to remove it. Weights adapt to the faces each family actually ships with (including any system font), and size and tracking are one slider away.

**浮光 — light that flows.** The name LumaClock is rendered as "floating light": the app icon, the Settings preview and the menu bar glyph all share one open-dial stopwatch mark with hooked flow tails and five rippling, water-like flow lines that fill the opening — three longer middle lines flanked by two shorter outer lines, mirrored and centred evenly within the opening — drawn in a violet-to-cyan gradient on a transparent background — no card, no squircle — that reads like time streaming past. The menu bar uses a crisp 18 pt template of the same mark, and each Settings sidebar tab gets its own line-art glyph in the same style — a sunrise over water for Appearance, a drawn "A" for Typography, a flowing stopwatch for Time and three sliders for General.

**Your system look, respected from the first frame.** The Appearance preview's Dark / Light switcher starts on whatever your Mac is currently using and follows system appearance changes live, until you pick a side yourself.

**Time your way.** 24-hour or 12-hour, seconds on or off, a blinking colon, a date line and a weekday. Date text and accessibility labels follow the interface language, and the clock window reflows automatically around whatever you show.

**English by default. 简体中文 built in.** Fresh installs start in English. Switch to Simplified Chinese in **Settings → General → Language** and the change is instant — sidebar, controls, menus, status tooltip, window title, date strings and VoiceOver labels all update without a relaunch.

**Quiet on resources and permissions.** The floating clock face is drawn directly with CoreText and Core Animation layers rather than SwiftUI, so a clock-only launch never builds a SwiftUI view tree and sits around **0.01% CPU and ~16–17 MB** of physical footprint on the test machine (peak ~19 MB). A single ticker aligned to wall-clock boundaries drives it: once per second while seconds or the colon blink are visible, and a 60-second cadence (one wakeup per minute) when seconds are hidden and the colon blink is off. Ticks whose visible output is unchanged are skipped, time formatting runs once per tick through an integer fast path, and the ticker pauses while the display is asleep or the app is hidden. Typography metrics are cached between ticks. The settings window, its preview ticker and the login-item manager are created lazily on first use and released when Settings closes, with caches trimmed on close. With Settings open the app uses about 0.01% CPU and ~42 MB; macOS keeps SwiftUI and AppKit caches resident after Settings has been opened once, so the footprint settles near 40 MB until the next launch. No network access, no analytics, no accounts, no accessibility or screen-recording permissions, and zero third-party dependencies.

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

- **macOS 14 Sonoma or later** — developed and verified on macOS 27.3.
- **Xcode 16 or later** with a Swift 6 toolchain — built with Xcode 27.3 and Swift 6.4.4.
- A Mac with Apple Silicon or Intel processor. The build script targets the architecture of the Mac it runs on.
- No Homebrew, CocoaPods, npm or other package manager is required. Everything builds with the Swift toolchain that ships with Xcode.

## Quick start

```bash
git clone <repository-url> LumaClock
cd LumaClock

# Build dist/LumaClock.app (release, ad-hoc signed for local use)
make app

# Launch it
open dist/LumaClock.app
```

Or simply run `make run` to build and open the app. On first launch a small stopwatch icon appears in the menu bar and the floating clock settles in the top-right corner of your main screen.

> **Signing:** local builds are ad-hoc signed (`codesign --sign -`), which is enough to run on your Mac and gives the bundle a stable identity for URL schemes and saved state. For distribution outside your machine, sign with a Developer ID certificate and notarize the app.

## How to use

| Action | Gesture |
| --- | --- |
| **Move the clock** | Drag the clock face. The cursor becomes an open hand over the clock. |
| **Resize the clock** | Hover any edge or corner — the cursor turns into the matching resize arrow immediately — then drag. Font size scales proportionally between 14 pt and 160 pt. |
| **Quick menu** | Right-click (or Control-click) the clock, or right-click the menu-bar icon. |
| **Open Settings** | Left-click the menu-bar icon, choose **Open Settings…** from the quick menu, or press `⌘,` while Settings is focused. |
| **Close Settings** | Click the red close button or press `⌘W`. LumaClock keeps running. |
| **Lock position** | Settings → General → Lock position, or the quick menu. Moving and resizing are disabled; right-clicking still opens the menu so you can unlock it. |
| **Move to a preset spot** | Quick menu → Move to Position → pick one of nine spots, or click a cell in Settings → General → Position. The clock moves within the display it currently occupies. |
| **Save and recall a look** | Settings → Appearance → My Styles → **Save Current as Style**, or right-click the clock → Appearance Presets → pick a saved style. Right-click a saved style card to update it with the current look, rename or delete it. |
| **Quit** | Quick menu → Quit LumaClock, or `⌘Q` while Settings is focused. |

LumaClock runs as a menu-bar-only agent (`LSUIElement`), so it has no Dock icon and does not appear in `⌘Tab`. Closing the Settings window never quits the app. The clock is clamped to the usable area of a screen so it cannot get lost under the menu bar or Dock, and its position is remembered across launches and display changes.

## Screenshots

| Appearance — dark | Typography |
| --- | --- |
| ![Appearance tab, dark mode](../docs/screenshots/en-appearance-dark.jpg) | ![Typography tab, dark mode](../docs/screenshots/en-typography-dark.jpg) |
| **Time** | **General & language** |
| ![Time tab, dark mode](../docs/screenshots/en-time-dark.jpg) | ![General tab, dark mode](../docs/screenshots/en-general-dark.jpg) |
| **Ink preset on a light desktop (light UI)** | **Neon preset (dark UI)** |
| ![Ink preset, light mode](../docs/screenshots/en-appearance-light.jpg) | ![Neon preset, dark mode](../docs/screenshots/en-appearance-neon.jpg) |

Screenshots are rendered from the real app with its built-in `--render` mode. Chinese-language screenshots are in the [Chinese README](README.zh-CN.md).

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
- **Custom colors:** picking a color with the custom picker — or typing exact values in the RGB / hex editor opened from the hex label — appends it after the built-in swatches of the same row (text and fill have separate histories). Built-in swatches are never removed, re-picking a saved color moves it to the end, and only the 20 most recent custom colors are kept per row. Right-click any saved custom swatch and choose **Remove Color** to delete it; the clock's current color is left untouched.
- **Recent system fonts:** choosing a font from **System Font** records it in a *Recently Used* strip below the picker (newest kept, duplicates moved to the end, at most 20). Click a chip to switch back, right-click and choose **Remove from Recently Used** to forget it — the active font is never changed by a removal.
- **Reset to Defaults:** restores the Mist preset and every timing/behaviour value, but keeps your chosen language, saved custom colors, saved styles, recent system fonts and the clock's current position.
- **Launch at login:** uses `SMAppService.mainApp`. Move LumaClock into `/Applications` before enabling it for the most reliable login item. If macOS requires approval, Settings shows a button that opens **System Settings → General → Login Items**; registration errors are reported inline.
- **Full-screen behaviour:** the clock stays above normal windows and full-screen Spaces, joins other apps' window sets so three-finger Space swipes do not sweep it away, and is re-asserted after the active Space settles. It is clamped to the visible screen frame, so it will not cover the menu bar in normal use.

## Language & localization

- **Default:** English. New installs, fresh preference domains and legacy saved settings without a language field all resolve to English.
- **Switch live:** Settings → General → Language → English / 简体中文. Every SwiftUI surface updates immediately from `ClockStore`; AppKit-owned strings (main menu, quick menu, status tooltip, Settings window title) are rebuilt through `AppDelegate.applyLanguage(_:)`.
- **Localized content:** tab titles and subtitles, sidebar hints, preset names and blurbs, typeface names and taglines, weight names, helper text, dialogs, menus, date text (`Dec 21 · Mon` vs `12月21日 · 周一`) and VoiceOver descriptions.
- **Adding a language:** copy lives in one typed value type, `Sources/LumaClockKit/Models/L10n.swift`. Add a case to `AppLanguage`, add its strings to `L10n`, and the new option appears in the Language picker automatically.

## Deep links & command line

LumaClock registers the `lumaclock://` URL scheme:

| Link | Effect |
| --- | --- |
| `lumaclock://settings` | Opens the Settings window. |
| `lumaclock://preset/<id>` | Applies a preset: `mist`, `minimal`, `amber`, `neon`, `paper` or `ink`. |
| `lumaclock://reset-position` | Moves the clock back to the top-right spot of the display it currently occupies. |

```bash
open "lumaclock://preset/neon"
open "lumaclock://settings"
```

The app binary also accepts flags for automation and QA:

| Flag | Effect |
| --- | --- |
| `--settings` | Opens Settings at launch. |
| `--tab appearance\|typography\|time\|general` | Selects the initial settings tab. |
| `--diagnostics` | Runs 102 runtime checks (window flags, layout, settings window identity, preview-ticker lifecycle and controller release, AppKit face layers, ticker cadence, all nine preset positions and current-display targeting, visible-border hit zones, hover cursor tracking, real mouse-event resizing, locking, language switching, recent color history and removal, system font selection and recent-font memory, saved styles (save, capture, preset deselect, apply, position restore, quick-menu listing, rename, update in place, delete, reset survival), custom menu bar icon, system-matching preview backdrop), prints PASS/FAIL lines, and exits. Uses an isolated preference domain so your real settings are untouched. |
| `--export-icon <path>` | Renders the 1024 × 1024 app icon with the app's own brand-mark renderer to `<path>` (PNG) and exits. Used by `scripts/make_icon.sh` to produce `Resources/AppIcon.icns`. |
| `--profile <seconds>` | Measures its own steady-state CPU, wakeups and physical footprint via `proc_pid_rusage` and prints a summary. Add `--settings` to profile with the settings window open, or `--profile-close-settings` to close it during warm-up. Uses an isolated preference domain. |
| `--render <dir>` | Renders the settings window in English, Chinese, dark and light appearances, plus the floating panel face for every preset and 12-hour/date samples (`panel-*.png`), then exits. Set `LUMACLOCK_RENDER_ROOT_HEIGHT=1120` for full-height documentation captures. |

```bash
dist/LumaClock.app/Contents/MacOS/LumaClock --diagnostics
dist/LumaClock.app/Contents/MacOS/LumaClock --render /tmp/lumaclock-shots
dist/LumaClock.app/Contents/MacOS/LumaClock --profile 8
```

## Data & privacy

LumaClock stores everything locally and talks to nothing.

- **Preferences:** JSON-encoded `ClockPreferences` under `LumaClock.preferences.v1` in the app's `UserDefaults` domain (`com.lumaclock.app`) — including `savedStyles` and `activeStyleID` — together with `LumaClock.clockOriginX.v1` / `LumaClock.clockOriginY.v1` for the clock position and the Settings window frame.
- **Network:** none. No analytics, crash reporting, accounts or update checks.
- **Permissions:** none requested. No Accessibility, Screen Recording, Camera, Microphone or Full Disk Access entitlements.
- **Reset everything:** quit LumaClock, then run `defaults delete com.lumaclock.app` to clear preferences and saved positions. The in-app **Reset to Defaults** button restores settings but keeps your language, saved custom colors, saved styles, recent system fonts and the clock's position.

## Architecture

```text
swift/                             # Native macOS app (this directory)
├── Package.swift                  # Swift tools 6.0, macOS 14+, zero dependencies
├── Sources/
│   ├── LumaClock/                 # Thin @main AppKit entry (NSApplication)
│   └── LumaClockKit/
│       ├── App/                   # AppDelegate: lifecycle, status item, menus, deep links,
│       │                          # MemoryTrim, StatusItemIcon, BrandIconRenderer
│       ├── Clock/                 # ClockPanel, ClockCanvasView, ClockPanelController,
│       │                          # ClockFaceRenderer, ClockFaceView, ClockTicker
│       ├── Models/                # Preferences, presets, saved styles, formatter,
│       │                          # resize geometry, preset positions, L10n, fonts,
│       │                          # colors, app info, ClockBrandMark
│       ├── Settings/              # SwiftUI settings window, preview, components, palette,
│       │                          # BrandMarkView, SettingsGlyph, DesktopBackdrop
│       ├── Store/                 # ClockStore (JSON-backed), LaunchAtLoginManager
│       └── Diagnostics/           # --diagnostics and --render harness
├── Tests/LumaClockTests/          # 68 unit tests
├── Resources/                     # Info.plist, AppIcon.icns, icon_1024.png
├── scripts/                       # build_app.sh, make_icon.sh, render_screenshots.sh
├── Makefile
├── README.md                      # English (default)
└── README.zh-CN.md                # Simplified Chinese

repository root
├── src/, src-tauri/, crates/      # Tauri build (macOS, Windows, Linux)
├── scripts/set-version.sh         # Shared version bump / check
├── .github/workflows/             # release.yml: CI tests, Swift + Tauri builds, Releases
├── docs/                          # icon.png and rendered screenshots
└── LICENSE                        # MITNC-1.0
```

A few design decisions keep the app small and predictable:

- **Library + thin executable.** `LumaClockKit` contains all logic and views; the `LumaClock` executable is a pure AppKit `@main` that starts `NSApplication` with `AppDelegate` — deliberately not a SwiftUI `App` with a `Settings` scene, so macOS never restores a blank system settings window on relaunch. Tests import the library directly.
- **AppKit all the way for the clock, SwiftUI only for Settings.** `ClockPanel` owns the borderless, non-activating window behaviour. `ClockFaceNSView` draws the face with CoreText and a small Core Animation layer tree (plus `NSVisualEffectView` for frosted glass) and is shared by the floating panel and Settings previews via `NSViewRepresentable`. A `ClockCanvasView` overlays eight transparent resize handles on the perimeter and turns interior drags into `window.performDrag(with:)`. SwiftUI is only instantiated when Settings opens, keeping the default clock-only launch lean.
- **Everything scales with the font size.** Padding, shadow radii, corner radius, date size and tracking are all derived from `preferences.fontSize` in `ClockMetrics`. Dragging an edge therefore just scales the panel around its opposite anchor; `ClockResizeGeometry` is pure and unit-tested.
- **Single source of truth.** `ClockStore` publishes one `ClockPreferences` value and persists it as JSON. Presets and saved styles touch only appearance fields; manual appearance edits clear the active preset or saved style; timing, language and behaviour edits preserve it.
- **One mark, three renderers.** `ClockBrandMark.geometry(radius:)` is the single source for the stopwatch artwork — including the rippling flow lines, drawn as smooth sine waves with a tapered envelope. `BrandIconRenderer` paints the 1024 pt transparent app icon, `BrandMarkView` draws the Settings preview in SwiftUI `Canvas`, and `StatusItemIcon` fills a stroked 18 pt template for the menu bar. `make_icon.sh` asks the built app itself for the icon PNG (`--export-icon`), so the `.icns` can never drift from the mark in the UI.
- **Typed localization.** `L10n` is a plain value type built from `AppLanguage`, so there are no missing-key lookups at runtime and every surface re-renders from the same store change.
- **Self-verifying.** The `--diagnostics` and `--render` modes drive the real app bundle, so behaviour and documentation screenshots can be verified on headless machines or CI without screen-capture permission.

## Development

```bash
make app          # Build dist/LumaClock.app (release, ad-hoc signed)
make run          # Build and open the app
make test         # Run 68 unit tests
make diagnostics  # Run 102 runtime checks against the built app
make render       # Regenerate the repository docs/screenshots and docs/icon.png
make icon         # Regenerate Resources/AppIcon.icns
make clean        # Remove .build (keeps dist/LumaClock.app)
```

**Test coverage:** 68 unit tests cover time formatting (24/12-hour, midnight/noon, English and Chinese dates, VoiceOver text), edge-resize geometry (anchors, proportional scaling, clamping, monotonicity for all eight edges), preset-position geometry (all nine anchors, exact centring, edge margins, oversized clamping, secondary-display origins, grid coordinates, localized names), preferences (defaults, Codable round-trip, legacy payloads, normalization, weight resolution, preset isolation, persistence, reset semantics), built-in palette completeness and uniqueness, recent custom-color history (append, dedupe, 20-entry cap, removal, reset and restart persistence), RGB / hex input parsing, system font catalog resolution and selection/persistence, recent system-font history (record, dedupe, 20-entry cap, removal, legacy decode, survival across reset), saved styles (saving the current look, switching back after a preset, editing clears the active style, updating in place, rename/delete/12-style cap, normalization and stale-id cleanup, legacy decode, survival across reset, preview samples and backdrop), brand assets (template menu bar icon pixels, app icon gradient palette and PNG signature, shared stopwatch geometry bounds, sidebar glyph bounds, system-matching preview backdrop, `.canJoinAllApplications` panel behaviour), ticker redraw gating and wall-clock boundary alignment, proportional scaling of the rendered face scene, and localization copy. The 102 runtime diagnostics check the real window's style mask, level, collection behaviour, transparency, focus behaviour, absence of buttons, compact default size, font-size layout updates, AppKit face layers, one-second and minute-only ticker cadence, all nine preset positions with current-anchor tracking and current-display targeting, visible-border hit zones, hover cursor tracking without a click, real mouse-event resizing, all resize anchors, minimum-size clamping, lock/unlock handle state, position reset, default English language, live Chinese switching, window-title updates, recent color history, color removal, system font selection, recent-font memory and removal, saved styles (saving, captured fields, preset deselection, full-look and position restore, quick-menu listing, rename, update in place, edit-after-apply, delete, reset survival), the custom menu bar icon, the system-matching preview backdrop, the single real settings window, the preview-ticker lifecycle and controller release, and reset semantics.

Both suites pass on macOS 27.3 with Xcode 27.3 / Swift 6.4.4 (`swift test`: 68 tests, 0 failures; `--diagnostics`: 102 checks passed).

**Continuous integration & releases:** the shared workflow [`../.github/workflows/release.yml`](../.github/workflows/release.yml) runs on every push to `main`, every `v*` tag, pull requests and manual dispatches. Its Swift jobs run on both `macos-15` (arm64) and `macos-15-intel` (x86_64), run the runtime diagnostics on the Apple Silicon runner (the Intel runner VM has no usable Metal device for AppKit/SwiftUI rendering), and zip the app with `ditto`; the Tauri jobs build the cross-platform bundles in parallel, and then:

- a push to `main` (or a manual run) creates or updates the rolling **Nightly** pre-release with the Swift archives plus the Tauri builds;
- pushing a version tag such as `v2.0.2` publishes one unified release titled `LumaClock 2.0.2`, stamps the tag version into the bundled `Info.plist` (so the app reports the released version and the workflow run as its build number), and attaches the Swift zips as `LumaClock-<version>-macOS-<arch>-swift.zip` alongside the Tauri assets plus `SHA256SUMS.txt`.

```bash
git tag v2.0.2
git push origin v2.0.2   # builds and publishes the release
```

Pull requests run the same tests and builds but never publish anything. The workflow uses the built-in `GITHUB_TOKEN` with `contents: write` on the release job, so no extra secrets are required. To ship notarized builds later, add Developer ID signing and `xcrun notarytool` steps after `scripts/build_app.sh`; the packaging steps already keep the bundle intact with `ditto`.

## Contributing

Issues and pull requests are welcome. A few guidelines keep the project coherent:

1. Run `make test` and `make diagnostics` before opening a PR.
2. Add new interface copy to both English and Simplified Chinese in `Sources/LumaClockKit/Models/L10n.swift`.
3. Keep the panel borderless, non-activating and free of buttons; window-level features belong in `ClockPanel` / `ClockCanvasView`.
4. Keep the runtime free of third-party dependencies and network access.
5. For visual changes, regenerate screenshots with `make render` and include them in the PR.
6. Keep pull requests focused; small, reviewable changes are merged fastest.

By contributing, you agree that your contribution is licensed under the same MITNC-1.0 terms as the rest of the project, and that you have the right to submit it.

## License

[![License: MITNC-1.0](https://img.shields.io/badge/License-MITNC--1.0-red.svg)](../LICENSE)

LumaClock is released under the **MIT + NO CLAUDE License (MITNC-1.0)**, SPDX identifier `LicenseRef-MITNC-1.0`. See [LICENSE](../LICENSE) for the full text.

In short: MIT-style permissive terms — use, copy, modify, merge, publish, distribute, sublicense and sell — for everyone **except Anthropic, PBC** and its affiliates, personnel acting on its behalf, and its crawlers, training/evaluation pipelines, products and internal models, against which all rights are reserved. The exclusion and reserved text-and-data-mining rights are in Section 2 of the license and must be preserved in copies and derivative works. Upstream license and rationale: [the-shop/mitnc](https://github.com/the-shop/mitnc).

> **Note:** MITNC-1.0 is **source-available**, not OSI-approved open source, because the Open Source Definition forbids restrictions targeting specific persons or organizations (OSD §5). It is derived from MIT. This summary is not legal advice; read the [full license](../LICENSE) or consult counsel for your jurisdiction. If you fork the project, replace the copyright line in `LICENSE` with your own name or organization.

LumaClock bundles no third-party code or fonts; the typefaces it offers are system fonts provided by macOS. LumaClock is an independent project and is not affiliated with Apple Inc. macOS is a trademark of Apple Inc.

---

<p align="center"><sub>Built by d3run · <a href="README.zh-CN.md">阅读中文文档</a></sub></p>
