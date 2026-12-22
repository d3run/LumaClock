use tauri::WebviewWindow;

/// Platform-specific window tweaks for the floating clock.
pub fn configure_clock_window(window: &WebviewWindow) {
    #[cfg(target_os = "macos")]
    {
        use objc2_app_kit::{NSStatusWindowLevel, NSWindow, NSWindowCollectionBehavior};
        if let Ok(ptr) = window.ns_window() {
            // SAFETY: Tauri owns the NSWindow for the lifetime of the window; the pointer
            // is valid here and we only call main-thread AppKit setters.
            let ns_window: &NSWindow = unsafe { &*(ptr as *const NSWindow) };
            ns_window.setHidesOnDeactivate(false);
            // Same level as the original NSPanel: above ordinary floating windows and
            // alongside full-screen apps.
            ns_window.setLevel(NSStatusWindowLevel);
            ns_window.setCollectionBehavior(
                NSWindowCollectionBehavior::CanJoinAllSpaces
                    | NSWindowCollectionBehavior::FullScreenAuxiliary
                    | NSWindowCollectionBehavior::Stationary
                    | NSWindowCollectionBehavior::IgnoresCycle,
            );
        }
    }
    #[cfg(target_os = "windows")]
    {
        use windows::Win32::Foundation::HWND;
        use windows::Win32::UI::WindowsAndMessaging::{
            GetWindowLongPtrW, SetWindowLongPtrW, GWL_EXSTYLE, WS_EX_NOACTIVATE, WS_EX_TOOLWINDOW,
        };
        if let Ok(hwnd) = window.hwnd() {
            let handle = HWND(hwnd.0 as _);
            unsafe {
                let style = GetWindowLongPtrW(handle, GWL_EXSTYLE);
                SetWindowLongPtrW(
                    handle,
                    GWL_EXSTYLE,
                    style | WS_EX_NOACTIVATE.0 as isize | WS_EX_TOOLWINDOW.0 as isize,
                );
            }
        }
    }
    #[cfg(not(any(target_os = "macos", target_os = "windows")))]
    {
        let _ = window;
    }
}
