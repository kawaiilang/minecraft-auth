# minecraft-auth

[English](README.md) | 日本語

Linux 向けの Minecraft Java Edition 認証ヘルパーです。Microsoft のデバイスコードでログインし、アカウントを GNOME Keyring に保存したうえで、変更不可に保護した無名ファイルディスクリプタ経由で Java に認証情報を渡します。インスタンス、クラスパス、ゲーム引数はゲームランチャー側が用意します。

## ローカルで実行する

ログインには、デスクトップセッションと、パスワードで保護された永続的なデフォルトの GNOME Keyring が必要です。x86_64 または aarch64 Linux では、このリポジトリのディレクトリで次のコマンドを実行すると、Nix が Python と GUI の依存関係を自動で用意します。

```sh
nix run . -- --help
nix run . -- login
```

Python 環境に直接インストールする場合は、Python 3.10 以降を使用してください。オプションの GUI を使う場合は Zenity と xdg-open も必要です。

```sh
python3 -m venv .venv
.venv/bin/pip install .
.venv/bin/minecraft-auth --help
.venv/bin/minecraft-auth login
.venv/bin/minecraft-auth status
```

Linux ユーザーごとに 1 つのアカウントを登録できます。デスクトップから管理するには `minecraft-auth --gui` を、ローカルに保存されたアカウントを削除するには `minecraft-auth logout` を実行します。ランチャーと連携する場合は、ゲームディレクトリ内で `minecraft-auth launch -- /absolute/path/to/java ...` のように、ランチャーの通常の Java 引数とゲーム引数を渡して実行します。ユーザー名、UUID、アクセストークンはヘルパーが自動で付与します。

## テスト

`nix flake check` を実行すると、パッケージのビルド、テスト、Lint、型チェック、ワークフローのセキュリティ監査を一括で行えます。Nix ファイルの整形には `nix fmt` を、同じ Python 環境とチェックツールを備えた開発シェルに入るには `nix develop` を使えます。シェルで direnv フックを有効にしている場合は、リポジトリのルートで `direnv allow` を実行しておくと、以降このディレクトリに入るたびに開発環境が自動で読み込まれます。

他の flake からは `lib.mkAuth { inherit pkgs; }` を使って、利用側のパッケージセットでビルドできます。省略可能な引数 `checkJdk` でテストに使う Java を指定でき、デフォルトは `pkgs.jdk25` です。ゲーム起動時に使う Java はランチャー側が指定します。

**CI** ワークフローでは、静的解析（`ruff`、`pyright`、`nixfmt`、`statix`、`deadnix`、ShellCheck 付きの `actionlint`、`zizmor`）と Nix パッケージの検証に加え、Ubuntu 上で模擬アカウントを使ったテストを実行します。このテストでは、Microsoft および Minecraft からの応答処理、実際の Java プロセスへの引き渡し、Xvfb 上での Zenity 動作、専用 D-Bus セッション上の一時キーリングとの連携を検証しています。詳細は [CI ワークフロー](.github/workflows/ci.yml) と [個別検査と全体検査の実行手順](docs/engineering/ci-jp.md) を参照してください。

## 派生元

このヘルパーは [Nixcraft の client-auth.py（fd933a2）](https://github.com/loystonpais/nixcraft/blob/fd933a2806fbc8c1627018a80489964d618b0c2c/nix/client-auth/client-auth.py) をベースに、キーリングへの保存や保護された Java 起動処理といった独自変更を加えて派生させたものです。フォークを保守する際は、上流における Microsoft・Xbox・Minecraft の認証まわりの変更を確認してください。このコードは [GPL-3.0-only](LICENSE) ライセンスのもとで配布されています。
