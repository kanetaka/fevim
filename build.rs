//! Build script.
//!
//! * Embeds the application icon into the Windows executable.  GPUI's Windows
//!   backend loads the window/taskbar icon from the executable's icon resource
//!   with ID 1, which is what `winresource::WindowsResource::set_icon` produces.
//!   (On macOS the icon is set at run time instead; see `src/gui/app_icon.rs`.)
//! * Copies `asset/vimrc/vimrc.lua` next to the executable
//!   (`target/<profile>/vimrc.lua`); FeVim loads it from there at start up.

use std::path::{Path, PathBuf};

const VIMRC: &str = "asset/vimrc/vimrc.lua";

fn main() {
    println!("cargo:rerun-if-changed=asset/icon/fevim.ico");
    println!("cargo:rerun-if-changed={VIMRC}");

    if std::env::var("CARGO_CFG_TARGET_OS").as_deref() == Ok("windows") {
        let mut res = winresource::WindowsResource::new();
        res.set_icon("asset/icon/fevim.ico");
        if let Err(e) = res.compile() {
            println!("cargo:warning=failed to embed application icon: {e}");
        }
    }

    copy_vimrc();
}

/// The directory the final executable is written to.  `OUT_DIR` lies under
/// `<target>/<profile>/build/` (`build/<pkg>-<hash>/out` or, with newer Cargo,
/// `build/<pkg>/<hash>/out`), so it is the parent of the nearest `build`.
fn exe_dir() -> Option<PathBuf> {
    let out = PathBuf::from(std::env::var_os("OUT_DIR")?);
    out.ancestors()
        .skip(1)
        .find(|p| p.file_name().is_some_and(|n| n == "build"))
        .and_then(Path::parent)
        .map(Path::to_path_buf)
}

fn copy_vimrc() {
    let Some(dir) = exe_dir() else {
        println!("cargo:warning=could not determine the executable directory; {VIMRC} not copied");
        return;
    };
    if let Err(e) = std::fs::copy(VIMRC, dir.join("vimrc.lua")) {
        println!("cargo:warning=failed to copy {VIMRC} to {}: {e}", dir.display());
    }
}
