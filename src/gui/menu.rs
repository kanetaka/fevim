//! Menu bar (shown while 'guioptions' contains "m", like gvim).
//!
//! GPUI has no native menu bar on Windows, so the bar and its drop-down menus
//! are drawn as elements above the editor grid.

use std::path::{Path, PathBuf};

use gpui::{
    AnyElement, Context, CursorStyle, Hsla, MouseButton, MouseDownEvent, PathPromptOptions, Window, anchored, deferred, div,
    point, prelude::*, px,
};

use super::font::FontSet;
use super::{FeVim, f, hsla, mix};
use crate::editor::Editor;
use crate::editor::highlight::Attr;

/// What a menu item does.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum MenuAction {
    /// Run an Ex command.
    Ex(&'static str),
    /// File dialog, then `:edit`.
    Open,
    /// `:write`; a buffer without a name goes through the "save as" dialog.
    Save,
    /// File dialog, then `:saveas`.
    SaveAs,
}

pub enum MenuItem {
    Item {
        label: &'static str,
        /// The equivalent Ex command, shown right-aligned.
        cmd: &'static str,
        action: MenuAction,
    },
    Separator,
}

pub struct Menu {
    pub title: &'static str,
    pub items: &'static [MenuItem],
}

use MenuAction::*;
use MenuItem::{Item, Separator};

pub const MENUS: &[Menu] = &[
    Menu {
        title: "ファイル",
        items: &[
            Item { label: "新規作成", cmd: ":enew", action: Ex("enew") },
            Item { label: "垂直に分割", cmd: ":vsplit", action: Ex("vsplit") },
            Item { label: "水平に分割", cmd: ":split", action: Ex("split") },
            Item { label: "新しいタブ", cmd: ":tabnew", action: Ex("tabnew") },
            Separator,
            Item { label: "開く...", cmd: ":e", action: Open },
            Separator,
            Item { label: "保存", cmd: ":w", action: Save },
            Item { label: "名前をつけて保存...", cmd: ":sav", action: SaveAs },
            Separator,
            Item { label: "終了", cmd: ":qa", action: Ex("qa") },
        ],
    },
    // gvim's Help.Version runs `:version` as well
    Menu { title: "ヘルプ", items: &[Item { label: "バージョン情報", cmd: ":version", action: Ex("version") }] },
];

/// Horizontal padding of a menu bar title.
const TITLE_PAD: f32 = 8.0;
/// Vertical padding of the menu bar.
const BAR_PAD: f32 = 3.0;

/// Colours shared by the menu bar, its menus and the right-click menu.  They
/// follow the window's Normal colours (the completion Pmenu group defaults to
/// magenta, which looks out of place here).
#[derive(Clone, Copy)]
pub struct MenuColors {
    pub fg: Hsla,
    pub bg: Hsla,
    pub border: Hsla,
    pub dim: Hsla,
    pub sel_bg: Hsla,
    pub sel_fg: Hsla,
}

/// Quote a file name for an Ex command argument (`:edit {file}`).
fn fname_arg(p: &Path) -> String {
    let mut out = String::new();
    for c in p.to_string_lossy().replace('\\', "/").chars() {
        if matches!(c, ' ' | '%' | '#') {
            out.push('\\');
        }
        out.push(c);
    }
    out
}

/// Height of the menu bar (title row, padding and bottom border); 0 while
/// 'guioptions' does not contain "m".
pub(super) fn menubar_height(ed: &Editor, fonts: &FontSet) -> f32 {
    if ed.opt_global("guioptions").as_string().contains('m') { f(fonts.cell_h) + BAR_PAD * 2.0 + 1.0 } else { 0.0 }
}

impl FeVim {
    pub(super) fn menu_colors(&self) -> MenuColors {
        let nfg = self.ed.hl.normal_fg();
        let nbg = self.ed.hl.normal_bg();
        let menu_bg = mix(nbg, nfg, 0.06);
        // hover uses the selection colour, like the highlighted text
        let vis = self.ed.hl.attr("Visual");
        let (sel_bg, sel_fg) = match vis.bg {
            Some(b) if b != nbg && b != menu_bg => (b, vis.fg.unwrap_or(nfg)),
            _ => (mix(menu_bg, nfg, 0.18), nfg),
        };
        MenuColors {
            fg: hsla(nfg),
            bg: hsla(menu_bg),
            border: hsla(mix(nbg, nfg, 0.25)),
            dim: hsla(mix(menu_bg, nfg, 0.4)),
            sel_bg: hsla(sel_bg),
            sel_fg: hsla(sel_fg),
        }
    }

    /// Height of the menu bar, 0 when hidden.
    pub(super) fn menubar_height(&self) -> f32 {
        menubar_height(&self.ed, &self.fonts)
    }

    /// Width of a title in the bar.  Set explicitly on the title, because the
    /// glyphs of a wide character are narrower than its two cells.
    fn menu_title_width(&self, menu: &Menu) -> f32 {
        crate::editor::statusline::display_width(menu.title) as f32 * f(self.fonts.cell_w) + TITLE_PAD * 2.0
    }

    /// Left edge of menu `idx` in the bar.
    fn menu_title_x(&self, idx: usize) -> f32 {
        MENUS[..idx].iter().map(|m| self.menu_title_width(m)).sum()
    }

    fn close_menu(&mut self, cx: &mut Context<Self>) {
        if self.open_menu.take().is_some() {
            cx.notify();
        }
    }

    /// A menu item was chosen.
    fn menu_action(&mut self, action: MenuAction, window: &mut Window, cx: &mut Context<Self>) {
        self.open_menu = None;
        window.focus(&self.focus, cx);
        match action {
            Ex(cmd) => self.run_menu_ex(cmd, window, cx),
            Open => self.open_dialog(window, cx),
            Save if self.ed.buf().path.is_none() => self.save_as_dialog(window, cx),
            Save => self.run_menu_ex("write", window, cx),
            SaveAs => self.save_as_dialog(window, cx),
        }
    }

    fn run_menu_ex(&mut self, cmd: &str, window: &mut Window, cx: &mut Context<Self>) {
        self.sync_clipboard_in(cx);
        self.ed.menu_command(cmd);
        self.ed.after_input();
        self.after_input(window, cx);
    }

    /// Directory the file dialogs start in: the current file's, else the
    /// working directory.
    pub(super) fn dialog_dir(&self) -> PathBuf {
        self.ed
            .buf()
            .path
            .as_ref()
            .and_then(|p| std::path::absolute(p).ok())
            .and_then(|p| p.parent().map(Path::to_path_buf))
            .or_else(|| std::env::current_dir().ok())
            .unwrap_or_else(|| PathBuf::from("."))
    }

    fn open_dialog(&mut self, window: &mut Window, cx: &mut Context<Self>) {
        let rx = cx.prompt_for_paths(PathPromptOptions { files: true, directories: false, multiple: false, prompt: None });
        cx.spawn_in(window, async move |this, cx| {
            let chosen = rx.await;
            this.update_in(cx, |v, window, cx| match chosen {
                Ok(Ok(Some(paths))) => {
                    if let Some(p) = paths.first() {
                        v.run_menu_ex(&format!("edit {}", fname_arg(p)), window, cx);
                    }
                }
                Ok(Err(e)) => {
                    v.ed.emsg(format!("E484: Can't open the file dialog: {e}"));
                    v.after_input(window, cx);
                }
                _ => {}
            })
            .ok();
        })
        .detach();
    }

    fn save_as_dialog(&mut self, window: &mut Window, cx: &mut Context<Self>) {
        let dir = self.dialog_dir();
        let name = self.ed.buf().path.as_ref().and_then(|p| p.file_name()).map(|n| n.to_string_lossy().into_owned());
        let rx = cx.prompt_for_new_path(&dir, name.as_deref());
        cx.spawn_in(window, async move |this, cx| {
            let chosen = rx.await;
            this.update_in(cx, |v, window, cx| match chosen {
                // the dialog has already asked before replacing a file
                Ok(Ok(Some(p))) => v.run_menu_ex(&format!("saveas! {}", fname_arg(&p)), window, cx),
                Ok(Err(e)) => {
                    v.ed.emsg(format!("E484: Can't open the file dialog: {e}"));
                    v.after_input(window, cx);
                }
                _ => {}
            })
            .ok();
        })
        .detach();
    }

    pub(super) fn render_menubar(&self, cx: &mut Context<Self>) -> AnyElement {
        let c = self.menu_colors();
        let font = self.fonts.font_for(&Attr::default(), false);
        let mut bar = div()
            .id("fevim-menubar")
            .flex()
            .flex_row()
            .flex_none()
            .w_full()
            .h(px(self.menubar_height()))
            .px(px(2.))
            .py(px(BAR_PAD))
            .bg(c.bg)
            .text_color(c.fg)
            .font(font)
            .text_size(self.fonts.size)
            .border_b_1()
            .border_color(c.border)
            .cursor(CursorStyle::Arrow)
            // clicks on the bar never reach the editor; an empty part closes the menu
            .on_mouse_down(
                MouseButton::Left,
                cx.listener(|v, _ev: &MouseDownEvent, window, cx| {
                    cx.stop_propagation();
                    window.focus(&v.focus, cx);
                    v.close_menu(cx);
                }),
            )
            .on_mouse_down(MouseButton::Right, cx.listener(|_, _ev: &MouseDownEvent, _w, cx| cx.stop_propagation()));
        for (idx, menu) in MENUS.iter().enumerate() {
            let open = self.open_menu == Some(idx);
            let mut title = div()
                .id(menu.title)
                .flex()
                .items_center()
                .justify_center()
                .flex_none()
                .w(px(self.menu_title_width(menu)))
                .rounded_sm()
                .child(menu.title)
                .hover(move |s| s.bg(c.sel_bg).text_color(c.sel_fg))
                .on_mouse_down(
                    MouseButton::Left,
                    cx.listener(move |v, _ev: &MouseDownEvent, window, cx| {
                        cx.stop_propagation();
                        window.focus(&v.focus, cx);
                        v.popup = None;
                        v.open_menu = if v.open_menu == Some(idx) { None } else { Some(idx) };
                        cx.notify();
                    }),
                )
                // while a menu is open, hovering another title switches to it
                .on_mouse_move(cx.listener(move |v, _ev, _w, cx| {
                    if v.open_menu.is_some_and(|o| o != idx) {
                        v.open_menu = Some(idx);
                        cx.notify();
                    }
                }));
            if open {
                title = title.bg(c.sel_bg).text_color(c.sel_fg);
            }
            bar = bar.child(title);
        }
        bar.into_any_element()
    }

    /// The drop-down list of the open menu.
    pub(super) fn render_menu(&self, idx: usize, cx: &mut Context<Self>) -> AnyElement {
        let c = self.menu_colors();
        let font = self.fonts.font_for(&Attr::default(), false);
        let menu = &MENUS[idx];
        let mut list = div()
            .id("fevim-menu")
            .occlude()
            .flex()
            .flex_col()
            .min_w(px(f(self.fonts.cell_w) * 20.0))
            .py(px(3.))
            .bg(c.bg)
            .text_color(c.fg)
            .font(font)
            .text_size(self.fonts.size)
            .border_1()
            .border_color(c.border)
            .shadow_md()
            .cursor(CursorStyle::Arrow)
            // a click outside is consumed by the window's handler, which closes
            // the menu; one on a separator or the border keeps it open
            .on_mouse_down(MouseButton::Left, cx.listener(|_, _ev: &MouseDownEvent, _w, cx| cx.stop_propagation()));
        for (i, item) in menu.items.iter().enumerate() {
            match *item {
                Separator => {
                    list = list.child(div().id(("sep", i)).h(px(1.)).mx(px(6.)).my(px(3.)).bg(c.border));
                }
                Item { label, cmd, action } => {
                    let row = div()
                        .id(("item", i))
                        .flex()
                        .flex_row()
                        .justify_between()
                        .gap(px(f(self.fonts.cell_w) * 3.0))
                        .mx(px(3.))
                        .px(px(10.))
                        .py(px(3.))
                        .rounded_sm()
                        .child(div().child(label))
                        .child(div().text_color(c.dim).child(cmd))
                        .hover(move |s| s.bg(c.sel_bg).text_color(c.sel_fg))
                        .on_mouse_down(
                            MouseButton::Left,
                            cx.listener(move |v, _ev: &MouseDownEvent, window, cx| {
                                cx.stop_propagation();
                                v.menu_action(action, window, cx);
                            }),
                        );
                    list = list.child(row);
                }
            }
        }
        let pos = point(px(self.menu_title_x(idx) + 2.0), px(self.menubar_height()));
        deferred(anchored().position(pos).snap_to_window().child(list)).with_priority(1).into_any_element()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn fname_arg_escapes_ex_specials() {
        assert_eq!(fname_arg(Path::new(r"C:\My Files\a#1%.txt")), r"C:/My\ Files/a\#1\%.txt");
    }

    #[test]
    fn menu_commands_are_real_ex_commands() {
        for m in MENUS {
            for it in m.items {
                if let Item { cmd, action: Ex(ex), .. } = it {
                    assert_eq!(*cmd, format!(":{ex}"));
                }
            }
        }
    }

    #[test]
    fn help_menu_shows_the_version() {
        let help = MENUS.last().unwrap();
        assert_eq!(help.title, "ヘルプ");
        let Item { label: "バージョン情報", action: Ex(cmd), .. } = help.items[0] else { panic!("no version item") };
        let mut ed = crate::new_editor();
        ed.menu_command(cmd);
        let shown = format!("FeVim {} ", env!("CARGO_PKG_VERSION"));
        assert!(ed.output.iter().any(|m| m.text.starts_with(&shown)), "{:?}", ed.output);
    }
}
