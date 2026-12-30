# リリース規約

## バージョン番号

- 形式は `メジャー.マイナー.パッチ`（例: `0.1.0`）。
- 番号の定義元は [Cargo.toml](../../Cargo.toml) の `version` だけにする。コードでは `env!("CARGO_PKG_VERSION")` で参照し、番号を直接書かない（`:version`、`--version`、「ヘルプ」→「バージョン情報」はこれを表示する）。
- どの番号を上げるかはユーザーが決める。指示なしに変更しない。

## ブランチの扱い

| リリースの種類 | 例 | `main` にマージするブランチ |
|----------------|----|-----------------------------|
| メジャー | `0.1.0` → `1.0.0` | `dev` |
| マイナー | `0.1.0` → `0.2.0` | `dev` |
| パッチ | `0.1.0` → `0.1.1` | `patch` |

- `patch` は、リリース済みのバージョンの不具合を直すためのブランチ。`main` から作り、リリースのたびに `main` と同じ状態に進める。
- リリース版の不具合修正は、`patch` から `fix/...` を切り、`patch` 向けのプルリクエストで取り込む。`patch` に直接コミットするのは、リリース時の更新（`version` やリリースノート）だけにする。
- `main` へは、どの種類も `dev` または `patch` から直接マージし、プルリクエストは作らない。
- パッチの修正は `dev` を経由しない。`dev` にはリリース前の他の変更が入っている可能性があるため、`dev` からブランチを切ったり、`dev` を `patch` や修正ブランチに取り込んだりしない。
- `main` へのマージとプッシュ、タグ付け、Releases ページへの公開は、ユーザーにリリースを依頼されたときだけ行う。

## タグ

- リリースごとに、`main` のマージコミットへ注釈付きタグ `v{バージョン}`（例: `v0.1.0`）を付けてプッシュする。`dev` や `patch` のコミットには付けない。
- `Cargo.toml` の `version` と同じ番号にする。
- プッシュしたタグは、付け直したり削除したりしない。リリース後に問題が見つかったら、パッチバージョンを上げて直す。

## リリースノート

- `docs/releases/{バージョン}.md` に、パッチを含めバージョンごとに 1 ファイルで書く。
- 読み手は FeVim の利用者。日本語で、使い方や見え方がどう変わるかを書く。内部のリファクタリングや CI の変更は書かない。
- 見出しは「追加」「変更」「修正」「既知の制限」から必要なものだけを使う。既存の設定や操作に影響する変更は「変更」の先頭に書く。
- リリース前は、リリース日を「未リリース」とする。
- [docs/README.md](../../docs/README.md) のリリースノートの表にも、新しいものを上にして追加する。

## Releases ページへの公開

タグをプッシュしたら、種類を問わず GitHub の Releases ページに公開する。

- タイトルは `FeVim {バージョン}`、本文はリリースノートと同じ内容にする。先頭の見出し（`# FeVim ...`）はタイトルと重なるため除く。
- リリースノートの相対リンクは Releases ページでは開けないため、そのタグを指す URL（`https://github.com/kanetaka/fevim/blob/v{バージョン}/...`）に置き換える。
- 実行ファイルは添付しない（ソースコードは GitHub が自動で付ける）。

```sh
V=0.2.0
git show v$V:docs/releases/$V.md | sed '1,2d' \
  | sed "s#(../../#(https://github.com/kanetaka/fevim/blob/v$V/#g" > target/release-notes.md
grep -n '](\.' target/release-notes.md   # 何も出なければ、相対リンクは残っていない
gh release create v$V --verify-tag --latest --title "FeVim $V" --notes-file target/release-notes.md
```

公開後にページを開き、本文とリンクを確認する。

## リリース前の更新と確認

リリースするブランチ（メジャー / マイナーは `dev`、パッチは `patch`）で行う。

1. 次を更新する。
   - `Cargo.toml` の `version`（`cargo build` で `Cargo.lock` にも反映する）
   - リリースノートと `docs/README.md` の表（リリース日を入れる）
   - `README.md` の「実装状況」「主な制限」（変更があるとき）
2. [testing.md](testing.md) の「変更後に確認すること」を実行し、すべて成功することを確認する。
3. リリースするブランチに入れたプルリクエストの CI が、3 つの OS で成功していることを確認する。CI はプルリクエストでしか動かないため、`main` への直接のマージでは動かない。

失敗したら `main` へのマージもタグ付けも公開もせず、内容をユーザーに報告する。

## 手順: メジャー / マイナー

1. `dev` に過去のパッチがすべて入っていること、`patch` に未リリースの修正が残っていないことを確認する。`git log dev..origin/main --no-merges` と `git log origin/main..origin/patch --no-merges` に何も出なければよい。
2. `dev` で「リリース前の更新と確認」を行い、コミットしてプッシュする（メッセージの例: `Release 0.2.0`）。
3. `dev` を `main` にマージし、タグを付けてプッシュする。続けて `patch` を `main` と同じ状態に進め、`dev` に戻る（`patch` がまだなければ `git switch -c patch main` で作る）。

   ```sh
   git switch main
   git pull --ff-only
   git merge --no-ff dev -m "Release 0.2.0"
   git tag -a v0.2.0 -m "FeVim 0.2.0"
   git push origin main v0.2.0
   git switch patch
   git merge --ff-only main
   git push origin patch
   git switch dev
   ```

4. 「Releases ページへの公開」を行う。

## 手順: パッチ

1. 最新の `patch` から修正ブランチを切る。

   ```sh
   git switch patch
   git pull --ff-only
   git switch -c fix/bug-name
   ```

2. 修正してコミットし、`patch` 向けのプルリクエストを作る。CI が 3 つの OS で成功したら `patch` にマージする。
3. リリースする修正がそろったら、`patch` で「リリース前の更新と確認」を行い、コミットしてプッシュする（メッセージの例: `Release 0.1.1`）。
4. `patch` を `main` にマージし、タグを付けてプッシュする。続けて `patch` を `main` と同じ状態に進める。

   ```sh
   git switch main
   git pull --ff-only
   git merge --no-ff patch -m "Release 0.1.1"
   git tag -a v0.1.1 -m "FeVim 0.1.1"
   git push origin main v0.1.1
   git switch patch
   git merge --ff-only main
   git push origin patch
   ```

5. 「Releases ページへの公開」を行う。
6. 同じ不具合が次のリリースで再発しないよう、`main` を `dev` に取り込む（`main` から `dev` へのプルリクエスト）。`version` が競合したら、大きいほうの番号を残す。
