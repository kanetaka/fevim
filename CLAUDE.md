# CLAUDE.md

FeVim は gvim を Rust で再実装したエディタです（UI: GPUI、設定・拡張: Lua 5.4 / mlua）。
概要・ビルド方法・実装状況は [README.md](README.md) を参照してください。

このファイルはエントリーポイントです。規約の本文は `.claude/conventions/` に置いています。

## 規約

@.claude/conventions/coding.md
@.claude/conventions/testing.md
@.claude/conventions/docs.md
@.claude/conventions/git.md
@.claude/conventions/release.md

## よく使うコマンド

```sh
cargo build                          # GUI 込みのビルド
cargo build --no-default-features    # GPUI なし（headless のみ）。editor/ と script/ が GUI 非依存であることの確認
cargo test                           # ユニットテストと挙動テスト（tests/editing.rs）
cargo run -- --headless -u NONE -c "echo 1 + 1"
cargo run -- --transpile path/to/_vimrc
python tools/gen_options.py ../vim/src   # src/editor/options_table.rs の再生成
```

## 資料の置き場所

- 仕様・設計に関する資料はすべて [docs/](docs/) 以下に置く（索引: [docs/README.md](docs/README.md)）。
- リリースノートは [docs/releases/](docs/releases/) に、バージョンごとに 1 ファイルで置く。
- 規約（コードの書き方・テスト・コミット・リリースの決まり）は `.claude/conventions/` に置く。
