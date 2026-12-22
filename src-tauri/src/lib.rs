mod commands;
mod diagnostics;
mod export;
mod fonts;
mod platform;
mod profile;
mod render;
mod state;
mod store;
mod tray;
mod window;

use lumaclock_core::{ClockScreenAnchor, DeepLink, LaunchOptions};
use state::AppState;
use tauri::Manager;
use tauri_plugin_deep_link::DeepLinkExt;

pub fn run() {
    let options = LaunchOptions::parse(std::env::args());

    // `--export-icon` is a pure asset export: no windows, tray or event loop needed.
    if let Some(path) = &options.export_icon_path {
        let written = export::write_icon(path);
        if written {
            println!("Wrote {path}");
        } else {
            println!("FAILED to write {path}");
        }
        std::process::exit(if written { 0 } else { 1 });
    }

    // Diagnostics, render and profile runs work on a throwaway data directory so
    // they never touch the user's real preferences, window state or styles.
    if options.uses_isolated_data() {
        isolate_data_directory();
    }

    let setup_options = options.clone();
    let app = tauri::Builder::default()
        // Single-instance must be registered before any other plugin.
        .plugin(tauri_plugin_single_instance::init(|app, args, _cwd| {
            handle_second_instance(app, &args);
        }))
        .plugin(tauri_plugin_autostart::init(
            tauri_plugin_autostart::MacosLauncher::LaunchAgent,
            None,
        ))
        .plugin(tauri_plugin_deep_link::init())
        .manage(AppState::new())
        .on_menu_event(|app, event| tray::handle_menu_event(app, event.id().as_ref()))
        .invoke_handler(tauri::generate_handler![
            commands::get_bootstrap,
            commands::frontend_ready,
            commands::get_font_weights,
            commands::set_color,
            commands::remove_recent_color,
            commands::set_font_family,
            commands::set_font_weight,
            commands::set_font_size,
            commands::set_letter_spacing,
            commands::set_background_style,
            commands::set_background_opacity,
            commands::set_corner_radius,
            commands::set_drop_shadow,
            commands::set_glow,
            commands::set_clock_opacity,
            commands::set_lock_position,
            commands::set_use_24_hour,
            commands::set_show_seconds,
            commands::set_blink_colon,
            commands::set_show_date,
            commands::set_show_weekday,
            commands::set_language,
            commands::select_preset,
            commands::apply_saved_style,
            commands::save_style,
            commands::update_style,
            commands::rename_style,
            commands::delete_style,
            commands::select_system_font,
            commands::clear_system_font,
            commands::remember_recent_font,
            commands::remove_recent_font,
            commands::reset_defaults,
            commands::move_clock,
            commands::reset_clock_position,
            commands::get_clock_origin,
            commands::resize_clock,
            commands::resize_clock_frame,
            commands::get_clock_placement,
            commands::commit_clock_resize,
            commands::start_clock_drag,
            commands::show_clock_menu,
            commands::get_autostart,
            commands::set_autostart,
            commands::open_settings,
            commands::quit_app,
        ])
        .setup(move |app| {
            #[cfg(target_os = "macos")]
            app.set_activation_policy(tauri::ActivationPolicy::Accessory);

            let handle = app.handle().clone();

            // Deep links that arrive while the app is already running (macOS delivers
            // them as Apple Events; Windows/Linux spawn a second instance handled below).
            let link_handle = handle.clone();
            handle.deep_link().on_open_url(move |event| {
                for url in event.urls() {
                    handle_deep_link(&link_handle, url.as_str());
                }
            });
            #[cfg(any(target_os = "windows", target_os = "linux"))]
            {
                // Register the scheme with the OS on platforms that do it at runtime.
                let _ = handle.deep_link().register_all();
            }

            window::create_clock_window(&handle)?;
            tray::setup_tray(&handle)?;

            let preferences = handle
                .state::<AppState>()
                .store
                .lock()
                .unwrap()
                .preferences
                .clone();
            window::apply_effects_for_preferences(&handle, &preferences);

            // Deep links passed straight on the command line (e.g. a launcher
            // invoking `LumaClock lumaclock://preset/neon`).
            for argument in std::env::args() {
                handle_deep_link(&handle, &argument);
            }

            if setup_options.open_settings {
                window::show_settings_with_tab(&handle, Some(setup_options.initial_tab));
            }

            if let Some(directory) = setup_options.render_directory.clone() {
                render::run(handle.clone(), directory);
            } else if setup_options.run_diagnostics {
                diagnostics::run(handle.clone());
            } else if let Some(seconds) = setup_options.profile_seconds {
                let label = setup_options.profile_label.clone().unwrap_or_else(|| {
                    if setup_options.open_settings {
                        "settings-open".to_string()
                    } else {
                        "clock-only".to_string()
                    }
                });
                profile::run(
                    handle.clone(),
                    seconds,
                    label,
                    setup_options.profile_close_settings,
                );
            }
            Ok(())
        })
        .on_window_event(|window, event| match event {
            tauri::WindowEvent::Moved(position) => {
                match window.label() {
                    window::CLOCK_LABEL => {
                        window::record_clock_moved(window.app_handle(), position.x, position.y);
                    }
                    window::SETTINGS_LABEL => {
                        window::record_settings_frame(window.app_handle());
                    }
                    _ => {}
                }
            }
            tauri::WindowEvent::Resized(_) => {
                if window.label() == window::SETTINGS_LABEL {
                    window::record_settings_frame(window.app_handle());
                }
            }
            tauri::WindowEvent::CloseRequested { api, .. } => {
                if window.label() == window::SETTINGS_LABEL {
                    api.prevent_close();
                    window::record_settings_frame(window.app_handle());
                    let _ = window.hide();
                }
            }
            _ => {}
        })
        .build(tauri::generate_context!())
        .expect("error while building LumaClock");

    app.run(|app, event| {
        #[cfg(target_os = "macos")]
        if let tauri::RunEvent::Reopen { .. } = event {
            window::show_settings(app);
        }
        #[cfg(not(target_os = "macos"))]
        let _ = (app, event);
    });
}

/// Points the store and window state at a fresh temporary directory.
fn isolate_data_directory() {
    let dir = std::env::temp_dir().join(format!("lumaclock-automation-{}", std::process::id()));
    let _ = std::fs::remove_dir_all(&dir);
    let _ = std::fs::create_dir_all(&dir);
    std::env::set_var("LUMACLOCK_DATA_DIR", &dir);
}

/// Applies one `lumaclock://` URL to the running app.
pub fn handle_deep_link(app: &tauri::AppHandle, url: &str) {
    match DeepLink::parse(url) {
        Some(DeepLink::Settings) => window::show_settings(app),
        Some(DeepLink::Preset(id)) => {
            app.state::<AppState>().store.lock().unwrap().apply_preset(&id);
            commands::broadcast(app);
        }
        Some(DeepLink::ResetPosition) => {
            window::move_clock_to_anchor(app, ClockScreenAnchor::TopRight);
        }
        None => {}
    }
}

/// Handles a second launch: deep links and `--settings`/`--tab` are forwarded to
/// the running instance, and a bare relaunch brings up Settings.
fn handle_second_instance(app: &tauri::AppHandle, args: &[String]) {
    let mut opened_link = false;
    for argument in args {
        if DeepLink::parse(argument).is_some() {
            handle_deep_link(app, argument);
            opened_link = true;
        }
    }
    // `LaunchOptions` expects the program name first; prepend a placeholder so the
    // second instance's own argv[0] (if present) is skipped as an unknown argument.
    let options = LaunchOptions::parse(
        std::iter::once("LumaClock".to_string()).chain(args.iter().cloned()),
    );
    if options.open_settings {
        window::show_settings_with_tab(app, Some(options.initial_tab));
    } else if !opened_link {
        window::show_settings(app);
    }
}
