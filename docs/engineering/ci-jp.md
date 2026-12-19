# CI 検査

English: [English](ci.md)

## 個別に実行する

リポジトリルートで必要なコマンドを実行する。aarch64 Linux では `x86_64-linux` を `aarch64-linux` に置き換える。Git の flake に含まれるファイルは追跡対象に限られる。新しい入力をステージ前に検査する場合は、必要なソースと既存のロックファイルだけを含む使い捨てコピーで `path:.#` を使う。

```sh
nix build --no-update-lock-file --no-link -L .#checks.x86_64-linux.lint-python
nix build --no-update-lock-file --no-link -L .#checks.x86_64-linux.lint-nix
nix build --no-update-lock-file --no-link -L .#checks.x86_64-linux.lint-workflows
```

| 検査 | 入力 | ツール |
| --- | --- | --- |
| `lint-python` | `pyproject.toml`、`minecraft_auth.py`、`tests/` | Ruff の lint と整形確認、SecretStorage 入り Python を `--pythonpath` で指定した Pyright |
| `lint-nix` | `flake.nix`、`package.nix` | `nixfmt --check`、`statix check`、`deadnix --fail` |
| `lint-workflows` | `.github/` | 固定した nixpkgs の ShellCheck のパスを `-shellcheck` で指定した actionlint と、後続の `zizmor --offline .github` |

ワークフロー検査は `.github/workflows/` 内の `.yml` と `.yaml` の両方を対象とする。該当ファイルが 1 件もない場合は失敗する。

[pyproject.toml](../../pyproject.toml) は Python 3.10 を対象とする。Ruff は E、F、I、UP、B、S、ANN を有効にする。E501 の除外を維持し、S101、S105、S603、S607 の例外はテストだけに適用する。Pyright は `minecraft_auth.py` と `tests/` を standard で検査し、`tests/gui.py`、`tests/keyring.py`、`tests/test_auth.py` に strict を適用する。

## 全体を実行する

[flake.nix](../../flake.nix) の `checks.<system>.lint` は 3 つの静的検査すべての出力を必要とする。`checks.<system>.default` は試験付きパッケージをビルドする。両者は個別に実行でき、現在のシステムでは `nix flake check` で一括実行できる。最後のコマンドはログインせずに配布 CLI を確認する。

```sh
nix build --no-update-lock-file --no-link -L .#checks.x86_64-linux.lint
nix build --no-update-lock-file --no-link -L .#checks.x86_64-linux.default
nix flake check --no-update-lock-file --print-build-logs
nix run --no-update-lock-file . -- --help
```

Nix は成功済みの出力を再利用することがある。試験を再実行したと報告する前にビルドログを確認する。[CI](../../.github/workflows/ci.yml) は Ubuntu で `Authentication tests` を、両アーキテクチャで Nix 検査を実行する。[CodeQL](../../.github/workflows/codeql.yml) は Python と GitHub Actions を別途解析する。

## パッケージ試験を隔離する

Ubuntu ではインストール済みのモジュールを、[package.nix](../../package.nix) では GUI ツールのパスを置換したモジュールを試験する。どちらも `AUTH_MODULE`、`AUTH_JAVA`、`AUTH_JAVA_PROBE` を設定し、合成アカウントと模擬応答を使う。[ArgumentProbe.java](../../tests/ArgumentProbe.java) は実際の Java プロセスで、Zenity は Xvfb 上で実行する。

`tests/keyring.py` は [tests/session.conf](../../tests/session.conf) を使う専用 D-Bus セッションと使い捨てキーリングの組み合わせでのみ実行する。稼働中のデスクトップセッションで直接実行しない。試験に実アカウント、実際の認証情報、デスクトップのキーリング、ゲーム起動を使わない。ログや成果物に認証情報や応答本文を残さない。
