# Nix の設計とレビュー

English: [English](nix.md)

## 1. パッケージの境界を明示する

[flake.nix](../../flake.nix) は x86_64-linux と aarch64-linux を明示的に列挙し、[package.nix](../../package.nix) が derivation を担当する。lib.mkAuth { pkgs, checkJdk ? pkgs.jdk25 }、`packages.<system>.default`、formatter、devShells、checks を維持する。pkgs は呼び出し側が選択し、checkJdk はパッケージ試験用であってゲーム実行時の Java ではない。このパッケージ作業だけのためにホスト固有方針、暗黙の imports、再帰的なモジュール探索、NixOS・Home Manager モジュールを導入しない。

依存、ビルド・試験・実行時の責務、ソース fileset を明示する。ソース・試験ファイルの追加時は package と lint の fileset、配布エントリーポイント、pyproject.toml を確認する。既存のバージョン参照元（pyproject）、実行時の SecretStorage、ラッパーで解決する GUI ツール、置換対象が見つからない場合の失敗、配布コマンドの契約を維持する。必要性なしに試験専用ツールを実行時の closure に混ぜない。

## 2. 設定と不変条件を見えるようにする

既存のパッケージ API には簡潔で明示的な関数引数を使う。同じ契約を共有する関連値は一つの定義から導出するが、独立して選べる pkgs・checkJdk とゲーム実行時 Java は分ける。将来、承認済みのモジュールで構造化オプションを追加する場合は lib.mkOption の適切な型、閉じた選択肢には enum、同構造の項目には attrsOf/submodule、オプション間制約には assertions を用いる。NixOS を模倣するためだけに現行 flake にこれらを追加しない。

Nix の評価・ビルドをログイン、実キーリング、ゲーム・利用者のファイルから独立させる。Secret Service の統合試験は package.nix と tests/session.conf が定義する専用 D-Bus セッション・使い捨て環境で行う。リファクタリングに伴いホスト、認証情報、Trust 設定、flake.lock を変更しない。

## 3. 検証

承認済みのコード・パッケージ変更では該当する検査を選び、プラットフォーム、SHA、結果を記録する。Python と Nix のツールはリポジトリルートの開発シェル（`nix develop`）で実行する。

```sh
ruff check .
ruff format --check .
pyright --pythonpath "$(command -v python3)"
nixfmt --check flake.nix package.nix
statix check .
deadnix --fail flake.nix package.nix
```

意図的な Nix の整形には `nix fmt` を用い、無関係な整形差分を避ける。[flake.nix](../../flake.nix) の `checks.<system>.lint` は `lint-python`、`lint-nix`、`lint-workflows` に依存する。両拡張子のワークフローは `lint-workflows` で actionlint、固定した ShellCheck、オフラインの zizmor を使って検査する。個別コマンドと fileset は [CI 検査](ci-jp.md) を参照する。

`checks.<system>.default` は合成認証、実 Java probe、Xvfb GUI、専用 D-Bus キーリングの試験付きパッケージをビルドする。ローカルの全体検査と配布コマンドの確認には次を使う。

```sh
nix flake check --no-update-lock-file --print-build-logs
nix run --no-update-lock-file . -- --help
```

これは後日の承認済み検証用コマンドであり、文書を読んだり編集したりするだけで実行するものではない。利用者の稼働中デスクトップで tests/keyring.py を実行しない。リファクタリング前後でパッケージ・API の出力、ラッパー動作、依存の責務を比較する。[CI](../../.github/workflows/ci.yml) は Ubuntu へのインストール済み配布物と Nix の両アーキテクチャも検査する。ローカル、CI、実デスクトップ・実アカウント、取得不能な証拠を分けて報告する。文書のみならリンク・日英の一致・差分を確認し、ビルド未実行を明記できる。未検査は合格ではない。
