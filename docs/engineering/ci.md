# CI checks

Japanese: [日本語](ci-jp.md)

## Run a single check

Run the relevant command from the repository root. On aarch64 Linux, replace `x86_64-linux` with `aarch64-linux`. A Git flake only sees tracked files. To check new inputs before staging, use `path:.#` in a disposable copy containing only the intended sources and the existing lock file.

```sh
nix build --no-update-lock-file --no-link -L .#checks.x86_64-linux.lint-python
nix build --no-update-lock-file --no-link -L .#checks.x86_64-linux.lint-nix
nix build --no-update-lock-file --no-link -L .#checks.x86_64-linux.lint-workflows
```

| Check | Inputs | Tools |
| --- | --- | --- |
| `lint-python` | `pyproject.toml`, `minecraft_auth.py`, `tests/` | Ruff check and format check, Pyright with the SecretStorage Python environment passed via `--pythonpath` |
| `lint-nix` | `flake.nix`, `package.nix` | `nixfmt --check`, `statix check`, `deadnix --fail` |
| `lint-workflows` | `.github/` | actionlint with an explicit `-shellcheck` path from pinned nixpkgs, then `zizmor --offline .github` |

The workflow check requires at least one `.yml` or `.yaml` file in `.github/workflows/` and checks both extensions.

[pyproject.toml](../../pyproject.toml) targets Python 3.10. Ruff enables E, F, I, UP, B, S and ANN. E501 stays disabled and only tests have exceptions for S101, S105, S603 and S607. Pyright checks `minecraft_auth.py` and `tests/` in standard mode by default. The strict list covers `tests/gui.py`, `tests/keyring.py` and `tests/test_auth.py`.

## Run all checks

In [flake.nix](../../flake.nix), `checks.<system>.lint` requires all three static check outputs. `checks.<system>.default` builds the tested package. Run either one separately or use `nix flake check` for both on the current system. The last command checks the packaged CLI without signing in.

```sh
nix build --no-update-lock-file --no-link -L .#checks.x86_64-linux.lint
nix build --no-update-lock-file --no-link -L .#checks.x86_64-linux.default
nix flake check --no-update-lock-file --print-build-logs
nix run --no-update-lock-file . -- --help
```

Nix may reuse successful builds. Check the build log before reporting that tests ran again. [CI](../../.github/workflows/ci.yml) runs `Authentication tests` on Ubuntu and the Nix checks on both architectures. [CodeQL](../../.github/workflows/codeql.yml) analyzes Python and GitHub Actions separately.

## Isolate package tests

Ubuntu tests the installed module. [package.nix](../../package.nix) tests the module after substituting the GUI tool paths. Both set `AUTH_MODULE`, `AUTH_JAVA` and `AUTH_JAVA_PROBE` and use synthetic accounts and responses. A real Java process runs [ArgumentProbe.java](../../tests/ArgumentProbe.java). Zenity runs under Xvfb.

Run `tests/keyring.py` only with a disposable keyring on a private D-Bus session using [tests/session.conf](../../tests/session.conf). Never run it directly in a desktop session. Keep real accounts, credentials, desktop keyrings and game launches out of tests. Keep credentials and response bodies out of logs and artifacts.
