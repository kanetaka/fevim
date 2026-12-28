#![cfg_attr(all(windows, feature = "gui"), windows_subsystem = "windows")]

/// Re-attach to the parent console when launched from a terminal (e.g. for
/// `--headless`, `--help`, or `FEVIM_DEBUG_*` logs) without opening a new
/// console window when started from Explorer or a shortcut.
#[cfg(all(windows, feature = "gui"))]
fn attach_parent_console() {
    const ATTACH_PARENT_PROCESS: u32 = u32::MAX;
    #[link(name = "kernel32")]
    unsafe extern "system" {
        fn AttachConsole(dw_process_id: u32) -> i32;
    }
    // SAFETY: `AttachConsole(ATTACH_PARENT_PROCESS)` takes only a constant
    // sentinel value; failure simply means there is no parent console.
    unsafe {
        let _ = AttachConsole(ATTACH_PARENT_PROCESS);
    }
}

fn main() {
    #[cfg(all(windows, feature = "gui"))]
    attach_parent_console();
    fevim::run();
}
