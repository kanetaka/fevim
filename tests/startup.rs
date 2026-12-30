//! Which configuration files are read at start up.

use fevim::StartOptions;
use std::path::PathBuf;

/// The only test of this file: it changes the environment of the process.
#[test]
fn default_gvimrc_is_skipped_after_a_lua_vimrc() {
    let dir = std::env::temp_dir().join(format!("fevim_startup_{}", std::process::id()));
    std::fs::create_dir_all(&dir).unwrap();
    let file = |name: &str| {
        let p = dir.join(name);
        std::fs::write(&p, "").unwrap();
        p
    };
    let (lua, vim, ginit, other) = (file("my.lua"), file("my.vim"), file("ginit.lua"), file("other.lua"));
    // SAFETY: no other thread of this test binary uses the environment.
    unsafe { std::env::set_var("FEVIM_CONFIG", &dir) };

    let load = |vimrc: Option<&PathBuf>, gvimrc: Option<&PathBuf>| {
        let s = |p: &PathBuf| p.to_string_lossy().into_owned();
        let o = StartOptions { gui: true, vimrc: vimrc.map(s), gvimrc: gvimrc.map(s), ..Default::default() };
        fevim::load_config(&mut fevim::new_editor(), &o)
    };
    assert_eq!(load(Some(&lua), None), [lua.clone()]);
    assert_eq!(load(Some(&lua), Some(&other)), [lua.clone(), other.clone()]);
    // a Vim script vimrc behaves like in Vim
    assert_eq!(load(Some(&vim), None), [vim.clone(), ginit.clone()]);
    // init.lua and ginit.lua are still a pair
    let init = file("init.lua");
    assert_eq!(load(None, None), [init, ginit]);

    std::fs::remove_dir_all(&dir).unwrap();
}
