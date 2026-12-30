# コーディング規約

## 名前

- 文章・UI・メッセージでは **FeVim**。**fevim** はクレート名・バイナリ名・パス・識別子・環境変数（`FEVIM_*`）のみ。
- Rust の命名は標準どおり（型・トレイトは `UpperCamelCase`、関数・変数・モジュールは `snake_case`、定数は `SCREAMING_SNAKE_CASE`）。
- Vim の概念を実装する関数・型は、可能な限り Vim の用語・ソースの名前に合わせる（例: `emsg`、`do_autocmd`、`textobject.c` 準拠のモーション）。

## モジュール構成と依存の向き

- `src/editor/` はエディタコア。**GUI に依存しない**（`gpui` を import しない）。
- `src/script/` は Lua ホストと Vim script → Lua 変換器。これも GUI に依存しない。
- `src/gui/` は GPUI フロントエンドで、feature `gui` の下にだけ置く。依存は `gui → editor / script` の一方向。
- GUI の処理でも、判断ロジック（ボタン番号 → 選択肢の変換など）は GPUI に依存しない関数に分け、単体テストできるようにする（例: [src/gui/close.rs](../../src/gui/close.rs) の `answer_of`）。
- `cargo build --no-default-features` が通る状態を保つ。

## Vim 互換性

- 挙動は Vim（gvim）に合わせることを第一とする。仕様に迷ったら Vim の動作・ヘルプ・ソースを正とする。
- 意図的に Vim と違う挙動にする場合や未対応の機能は、コメントで理由を残し、README の「主な制限」にも記載する。
- エラーメッセージは Vim と同じ番号・英文にする（例: `"E35: No previous regular expression"`）。FeVim 独自のエラーは `FeVim: ...` で始める。
- 未実装のコマンドは「受け付けて無視」か「エラー表示」のどちらかにし、パニックさせない。

## エラー処理

- 失敗しうる処理は `Result<T, String>` を返し、エラー文字列はそのままユーザーに表示できる文面にする。
- ユーザーへのエラー表示は `Editor::emsg`、通常メッセージは既存の message 系 API を使う。`println!` / `eprintln!` は使わない。
  - 例外: headless 出力（`lib.rs`）と、環境変数 `FEVIM_DEBUG_*` で有効になるデバッグ出力。
- ユーザー入力・ファイル内容・スクリプトから到達しうる経路では `unwrap()` / `expect()` / 範囲外インデックスでパニックさせない。不変条件で保証される箇所に限って使う。
- `unsafe` は OS API 呼び出しなど必要最小限にし、直前に `// SAFETY:` コメントで前提を書く。

## コメントとドキュメント

- コード中のコメント・doc コメントは **英語** で書く。
- 各ファイルの先頭に `//!` でモジュールの役割を書く。
- `pub` な型・関数には `///` を付ける。Vim のオプション名やコマンドは `'guioptions'`、`` `:tabnew` `` のように表記する。
- コメントには「何をするか」より「なぜそうするか」（Vim の挙動との対応、GPUI の制約など）を書く。

## UI 文字列

- メニュー・ダイアログなど GUI に表示する文言は **日本語**（日本語版 gvim に合わせる。例: 「ファイル」「名前をつけて保存...」「はい / いいえ / キャンセル」）。
- Vim 由来のメッセージ（エラー番号付きのもの、`--help` の出力など）は英語のまま。

## フォーマット

- rustfmt の設定は無く、既存コードは rustfmt 既定の整形になっていない。**ファイル全体に `cargo fmt` をかけない**（無関係な差分が大量に出るため）。
- 周囲のコードの書き方に合わせる: 1 行は概ね 120 桁まで、短い式・構造体リテラルは 1 行にまとめる。
- `use` は `std` → 外部クレート → `crate` / `super` の順にグループを分ける。

## 生成ファイル・アセット

- [src/editor/options_table.rs](../../src/editor/options_table.rs) は `tools/gen_options.py` の生成物。手で編集せず、スクリプトを直して再生成する。
- 設定ファイルの例は [assets/vimrc/vimrc.lua](../../assets/vimrc/vimrc.lua)。ビルド時にはコピーしない（`-u` で指定するか、実行ファイルの隣に置いて使う）。

## 依存クレート

- 依存の追加は最小限にし、追加する場合は事前にユーザーに確認する。
- GUI 専用の依存は `optional = true` にして feature `gui` に紐づける。
- edition は 2024。
