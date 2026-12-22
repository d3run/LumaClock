//! `--profile <seconds>`: measures steady-state CPU, wakeups and physical
//! footprint in-process so runtime cost can be checked without external tools.

use std::time::{Duration, Instant};
use tauri::AppHandle;

/// Runs the profile probe after a short warm-up and exits the process with the
/// probe result. `label` names the measured mode in the summary.
pub fn run(app: AppHandle, seconds: f64, label: String, close_settings: bool) {
    #[cfg(target_os = "macos")]
    macos::run(app, seconds, label, close_settings);
    #[cfg(not(target_os = "macos"))]
    {
        let _ = (app, seconds, label, close_settings);
        println!("PROFILE FAILED: --profile is only supported on macOS");
        std::process::exit(1);
    }
}

#[cfg(target_os = "macos")]
mod macos {
    use super::*;
    use tauri::Manager;

    #[derive(Clone, Copy)]
    struct Sample {
        user_nanoseconds: u64,
        system_nanoseconds: u64,
        phys_footprint: u64,
        peak_footprint: u64,
        idle_wakeups: u64,
        interrupt_wakeups: u64,
    }

    fn sample() -> Option<Sample> {
        let mut info = unsafe { std::mem::zeroed::<libc::rusage_info_v4>() };
        let result = unsafe {
            libc::proc_pid_rusage(
                libc::getpid(),
                libc::RUSAGE_INFO_V4,
                &mut info as *mut libc::rusage_info_v4 as *mut libc::rusage_info_t,
            )
        };
        if result != 0 {
            return None;
        }
        Some(Sample {
            user_nanoseconds: info.ri_user_time,
            system_nanoseconds: info.ri_system_time,
            phys_footprint: info.ri_phys_footprint,
            peak_footprint: info.ri_lifetime_max_phys_footprint,
            idle_wakeups: info.ri_pkg_idle_wkups,
            interrupt_wakeups: info.ri_interrupt_wkups,
        })
    }

    fn megabytes(bytes: u64) -> String {
        format!("{:.1} MB", bytes as f64 / (1024.0 * 1024.0))
    }

    pub fn run(app: AppHandle, seconds: f64, label: String, close_settings: bool) {
        std::thread::spawn(move || {
            // Warm-up so caches, the webview and the clock placement have settled.
            std::thread::sleep(Duration::from_millis(1500));
            if close_settings {
                // Destroying (not hiding) the Settings window frees its webview so the
                // steady window reflects a true clock-only launch.
                if let Some(window) = app.get_webview_window(crate::window::SETTINGS_LABEL) {
                    let _ = window.destroy();
                }
            }
            std::thread::sleep(Duration::from_millis(250));
            let Some(start) = sample() else {
                println!("PROFILE FAILED: proc_pid_rusage unavailable");
                std::process::exit(1);
            };
            let started = Instant::now();
            std::thread::sleep(Duration::from_secs_f64(seconds.max(0.1)));
            let Some(end) = sample() else {
                println!("PROFILE FAILED: proc_pid_rusage unavailable");
                std::process::exit(1);
            };
            let elapsed = started.elapsed().as_secs_f64();
            let elapsed_ns = elapsed * 1_000_000_000.0;
            let user = end.user_nanoseconds.saturating_sub(start.user_nanoseconds);
            let system = end.system_nanoseconds.saturating_sub(start.system_nanoseconds);
            let cpu_percent = (user + system) as f64 / elapsed_ns * 100.0;
            let user_percent = user as f64 / elapsed_ns * 100.0;
            let system_percent = system as f64 / elapsed_ns * 100.0;
            let idle_wakeups = end.idle_wakeups.saturating_sub(start.idle_wakeups);
            let interrupt_wakeups = end.interrupt_wakeups.saturating_sub(start.interrupt_wakeups);
            let wakeups_per_second = (idle_wakeups + interrupt_wakeups) as f64 / elapsed;

            println!("PROFILE {label} — {elapsed:.1}s steady window");
            println!(
                "  CPU: {cpu_percent:.2}% (user {user_percent:.2}%, system {system_percent:.2}%)"
            );
            println!(
                "  Wakeups: {wakeups_per_second:.1}/s (idle {idle_wakeups}, interrupt {interrupt_wakeups})"
            );
            println!(
                "  Memory: footprint {}, peak {}",
                megabytes(end.phys_footprint),
                megabytes(end.peak_footprint)
            );
            std::process::exit(0);
        });
    }
}
