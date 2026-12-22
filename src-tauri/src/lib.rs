mod commands;
mod fonts;
mod platform;
mod state;
mod store;
mod tray;
mod window;

use state::AppState;
use tauri::Manager;

pub fn run() {
    tauri::Builder::default()
        // Single-instance must be registered before any other plugin.
        .plugin(tauri_plugin_single_instance::init(|app, _args, _cwd| {
            window::show_settings(app);
        }))
        .plugin(tauri_plugin_autostart::init(
            tauri_plugin_autostart::MacosLauncher::LaunchAgent,
            None,
        ))
        .manage(AppState::new())
        .on_menu_event(|app, event| tray::handle_menu_event(app, event.id().as_ref()))
        .invoke_handler(tauri::generate_handler![
            commands::get_bootstrap,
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
        .setup(|app| {
            #[cfg(target_os = "macos")]
            app.set_activation_policy(tauri::ActivationPolicy::Accessory);

            let handle = app.handle().clone();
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
            Ok(())
        })
        .on_window_event(|window, event| match event {
            tauri::WindowEvent::Moved(position) => {
                if window.label() == window::CLOCK_LABEL {
                    window::record_clock_moved(window.app_handle(), position.x, position.y);
                }
            }
            tauri::WindowEvent::CloseRequested { api, .. } => {
                if window.label() == window::SETTINGS_LABEL {
                    api.prevent_close();
                    let _ = window.hide();
                }
            }
            _ => {}
        })
        .run(tauri::generate_context!())
        .expect("error while running LumaClock");
}
