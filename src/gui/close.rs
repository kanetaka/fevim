//! Closing the window (title bar X button) with unsaved changes.
//!
//! Each modified buffer is brought into view and asked about in turn:
//! "はい" writes it, "いいえ" leaves it unsaved, "キャンセル" stops and keeps
//! the window open.  Once every buffer has been answered, FeVim quits.

use std::future::Future;

use gpui::{AsyncWindowContext, Context, PromptButton, PromptLevel, WeakEntity, Window};

use super::FeVim;
use crate::editor::BufId;

/// The user's choice for one buffer.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
enum Answer {
    Save,
    Discard,
    Cancel,
}

/// Buttons of the dialog, in the order `Answer` is decoded from.  The cancel
/// button also answers <Esc> and the dialog's own close button.
fn buttons() -> [PromptButton; 3] {
    [PromptButton::new("はい"), PromptButton::new("いいえ"), PromptButton::cancel("キャンセル")]
}

fn answer_of(clicked: Option<usize>) -> Answer {
    match clicked {
        Some(0) => Answer::Save,
        Some(1) => Answer::Discard,
        _ => Answer::Cancel,
    }
}

/// Question shown for a buffer named `path` (None: no file name yet).
fn question(path: Option<&std::path::Path>) -> String {
    let name = path.and_then(|p| p.file_name()).map(|n| n.to_string_lossy().into_owned()).unwrap_or_else(|| "無題".into());
    format!("変更を\"{name}\"に保存しますか？")
}

impl FeVim {
    /// The window is asked to close.  Returns whether it may close right
    /// away; with unsaved changes the dialogs run first and quit afterwards.
    pub(super) fn on_close_request(&mut self, window: &mut Window, cx: &mut Context<Self>) -> bool {
        if self.closing {
            // the dialogs are already running
            return false;
        }
        let ids = self.ed.modified_buffers_in_order();
        if ids.is_empty() {
            return true;
        }
        self.closing = true;
        cx.spawn_in(window, async move |this, cx| {
            let quit = ask_each(&this, ids, cx).await;
            this.update_in(cx, |v, window, cx| {
                v.closing = false;
                if quit {
                    // every buffer was saved or given up on purpose
                    v.ed.menu_command("qall!");
                }
                v.after_input(window, cx);
            })
            .ok();
        })
        .detach();
        false
    }

    /// Show buffer `id` and open the dialog about it; None when it no longer
    /// has unsaved changes.
    fn prompt_save(&mut self, id: BufId, window: &mut Window, cx: &mut Context<Self>) -> Option<impl Future<Output = Answer> + use<>> {
        if !self.ed.buffers.get(&id).is_some_and(|b| b.modified) {
            return None;
        }
        self.popup = None;
        self.open_menu = None;
        self.ed.leave_to_normal();
        self.ed.show_buffer(id);
        self.after_input(window, cx);
        let path = self.ed.buffers[&id].path.clone();
        let detail = path.as_ref().map(|p| self.ed.full_path(p).to_string_lossy().replace('\\', "/"));
        let rx = window.prompt(PromptLevel::Warning, &question(path.as_deref()), detail.as_deref(), &buttons(), cx);
        Some(async move { answer_of(rx.await.ok()) })
    }

    /// Report a failed save and leave the window open.
    fn close_error(&mut self, msg: String, window: &mut Window, cx: &mut Context<Self>) -> bool {
        self.ed.emsg(msg);
        self.after_input(window, cx);
        false
    }
}

/// Ask about each buffer in `ids`, one dialog at a time.  Returns false when
/// the user cancelled or a save failed.
async fn ask_each(this: &WeakEntity<FeVim>, ids: Vec<BufId>, cx: &mut AsyncWindowContext) -> bool {
    for id in ids {
        let dialog = match this.update_in(cx, |v, window, cx| v.prompt_save(id, window, cx)) {
            Ok(Some(d)) => d,
            Ok(None) => continue,
            Err(_) => return false,
        };
        match dialog.await {
            Answer::Discard => {}
            Answer::Cancel => return false,
            Answer::Save => {
                if !save(this, id, cx).await {
                    return false;
                }
            }
        }
    }
    true
}

/// Write buffer `id`; one without a file name goes through the "save as"
/// dialog first (cancelling it cancels closing).
async fn save(this: &WeakEntity<FeVim>, id: BufId, cx: &mut AsyncWindowContext) -> bool {
    let Ok(path_rx) = this.update_in(cx, |v, _, cx| {
        v.ed.buffers[&id].path.is_none().then(|| cx.prompt_for_new_path(&v.dialog_dir(), None))
    }) else {
        return false;
    };
    let path = match path_rx {
        None => None,
        Some(rx) => match rx.await {
            Ok(Ok(Some(p))) => Some(p),
            Ok(Err(e)) => {
                let msg = format!("E484: Can't open the file dialog: {e}");
                return this.update_in(cx, |v, window, cx| v.close_error(msg, window, cx)).unwrap_or(false);
            }
            _ => return false,
        },
    };
    this.update_in(cx, |v, window, cx| {
        // the dialog has already asked before replacing a file
        let force = path.is_some();
        match v.ed.write_buffer(id, path, None, force, false) {
            Ok(()) => {
                v.after_input(window, cx);
                true
            }
            Err(e) => v.close_error(e, window, cx),
        }
    })
    .unwrap_or(false)
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::path::Path;

    #[test]
    fn question_names_the_file() {
        assert_eq!(question(Some(Path::new("C:/work/memo.txt"))), "変更を\"memo.txt\"に保存しますか？");
        assert_eq!(question(None), "変更を\"無題\"に保存しますか？");
    }

    #[test]
    fn answers_follow_button_order() {
        let b = buttons();
        assert_eq!(b.len(), 3);
        assert_eq!(answer_of(Some(0)), Answer::Save);
        assert_eq!(answer_of(Some(1)), Answer::Discard);
        assert_eq!(answer_of(Some(2)), Answer::Cancel);
        // dialog dismissed without a button
        assert_eq!(answer_of(None), Answer::Cancel);
    }
}
