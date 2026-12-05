//! Application icon for macOS.
//!
//! On Windows the icon is embedded as a resource by `build.rs`, but on macOS
//! the Dock / Cmd-Tab icon normally comes from the `.app` bundle's
//! `Info.plist`.  FeVim is usually started as a bare executable
//! (`cargo run`, `target/release/fevim`), which would show the generic
//! executable icon, so the icon is set at run time with
//! `-[NSApplication setApplicationIconImage:]` instead.
//!
//! GPUI does not expose this API, and the Objective-C runtime is called
//! directly through `libobjc` to avoid adding a dependency crate.

/// The `.icns` file, embedded so the icon works wherever the binary is run.
#[cfg(target_os = "macos")]
static ICNS: &[u8] = include_bytes!("../../asset/icon/fevim.icns");

/// Set the Dock / application switcher icon.  Must be called on the main
/// thread after `NSApplication` has been created (i.e. inside
/// `Application::run`).  Does nothing on other platforms.
#[cfg(target_os = "macos")]
pub fn set_app_icon() {
    // SAFETY: called on the main thread from GPUI's launch callback, where
    // `NSApplication` exists and AppKit is loaded; every message is sent with
    // the exact prototype of the corresponding AppKit / Foundation method.
    unsafe { macos::set_icon_from_icns(ICNS) }
}

#[cfg(not(target_os = "macos"))]
pub fn set_app_icon() {}

#[cfg(target_os = "macos")]
mod macos {
    use std::ffi::{c_char, c_void};

    type Id = *mut c_void;
    type Sel = *mut c_void;

    #[link(name = "objc")]
    unsafe extern "C" {
        fn objc_getClass(name: *const c_char) -> Id;
        fn sel_registerName(name: *const c_char) -> Sel;
        fn objc_msgSend();
    }

    // AppKit is already linked by GPUI; naming it here makes the dependency on
    // `NSImage` / `NSApplication` explicit.
    #[link(name = "AppKit", kind = "framework")]
    unsafe extern "C" {}

    unsafe fn sel(name: &std::ffi::CStr) -> Sel {
        // SAFETY: `name` is a valid NUL-terminated selector name.
        unsafe { sel_registerName(name.as_ptr()) }
    }

    /// `objc_msgSend` must be called through a pointer cast to the method's
    /// real signature (it is not variadic on arm64).
    macro_rules! msg {
        ($recv:expr, $sel:expr $(, $arg:expr => $ty:ty)* ; -> $ret:ty) => {{
            let f: unsafe extern "C" fn(Id, Sel $(, $ty)*) -> $ret =
                unsafe { std::mem::transmute(objc_msgSend as unsafe extern "C" fn()) };
            unsafe { f($recv, sel($sel) $(, $arg)*) }
        }};
    }

    /// Create an `NSImage` from `bytes` and install it as the application
    /// icon.  Silently keeps the default icon if the image cannot be decoded.
    ///
    /// # Safety
    /// Must be called on the main thread after `NSApplication` exists.
    pub unsafe fn set_icon_from_icns(bytes: &'static [u8]) {
        let ns_data = unsafe { objc_getClass(c"NSData".as_ptr()) };
        let ns_image = unsafe { objc_getClass(c"NSImage".as_ptr()) };
        let ns_app = unsafe { objc_getClass(c"NSApplication".as_ptr()) };
        if ns_data.is_null() || ns_image.is_null() || ns_app.is_null() {
            return;
        }

        // The bytes are 'static, so NSData can reference them without copying.
        let data: Id = msg!(ns_data, c"alloc"; -> Id);
        let data: Id = msg!(data, c"initWithBytesNoCopy:length:freeWhenDone:",
            bytes.as_ptr() as *mut c_void => *mut c_void, bytes.len() => usize, false => bool; -> Id);
        if data.is_null() {
            return;
        }
        let image: Id = msg!(ns_image, c"alloc"; -> Id);
        let image: Id = msg!(image, c"initWithData:", data => Id; -> Id);
        if !image.is_null() {
            let app: Id = msg!(ns_app, c"sharedApplication"; -> Id);
            if !app.is_null() {
                // NSApplication retains the image.
                msg!(app, c"setApplicationIconImage:", image => Id; -> ());
            }
            msg!(image, c"release"; -> ());
        }
        msg!(data, c"release"; -> ());
    }
}
