# ドキュメント規約

## 置き場所

| 内容 | 場所 |
|------|------|
| 仕様・設計に関する資料（機能仕様、設計方針、Vim との差分、調査メモなど） | `docs/` 以下 |
| リリースノート（バージョンごとに 1 ファイル。書き方は [release.md](release.md)） | `docs/releases/` |
| 利用者向けの概要（ビルド・起動・設定・実装状況・主な制限） | `README.md` |
| 開発規約（コード・テスト・ドキュメント・Git・リリース） | `.claude/conventions/` |
| Claude Code のエントリーポイント | `CLAUDE.md`（規約本文は書かず、`.claude/conventions/` を参照するだけにする） |

- 仕様資料を `docs/` 以外（ルート直下や `src/` 内など）に置かない。
- `docs/` に資料を追加・削除したら [docs/README.md](../../docs/README.md) の索引も更新する。

## 書き方

- 資料は Markdown、日本語で書く（コード中のコメントは英語。[coding.md](coding.md) 参照）。
- ファイル名は英小文字のケバブケース（例: `docs/close-dialog.md`、`docs/vimscript-transpiler.md`）。リリースノートはバージョン番号（例: `docs/releases/0.1.0.md`）。
- Vim の仕様を参照する場合は、該当するヘルプのタグ（`:help 'guioptions'` など）か Vim のソースファイル名を書く。

## 更新のタイミング

- 機能を追加・変更したら README の「実装状況」「主な制限」を合わせて更新する。
- 仕様に関わる変更では、対応する `docs/` 以下の資料も同じコミットで更新する。
