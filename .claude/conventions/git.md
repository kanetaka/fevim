# Git 規約

- メインブランチは `main`。開発ブランチは`dev`、新機能追加は、`feat/`以下にケバブケースで新しい機能名を付ける（例：`feat/new-function`）、バグ修正は`fix/`以下に修正を入れる（例：`fix/camera-operation`）。
- 作業ブランチは `dev` から切り、`dev` に取り込む。例外はパッチリリースの修正で、`main` から `fix/` ブランチを切り、`main` に直接マージする。
- `main` へのマージは、リリースするときだけ行う。プルリクエストは不要（手順は [release.md](release.md)）。
- コミットメッセージは英語の命令形で、1 行目に変更の要約を書く（例: `Add file menu`、`Improve exit flow to show confirmation dialog`）。
- 1 コミットには 1 つのまとまった変更を入れる。コード・テスト・README / `docs/` の更新は同じコミットに含めてよい。
- コミット・プッシュはユーザーに依頼されたときだけ行う。
- `target/` などのビルド成果物はコミットしない。
