# Nix design and review

Japanese: [日本語](nix-jp.md)

## 1. Keep package boundaries explicit

[flake.nix](../../flake.nix) explicitly enumerates x86_64-linux and aarch64-linux; [package.nix](../../package.nix) owns the derivation. Preserve lib.mkAuth { pkgs, checkJdk ? pkgs.jdk25 }, `packages.<system>.default`, formatter, devShells and checks. The caller selects pkgs; checkJdk is for package tests, not the game runtime. Do not introduce host-specific policy, implicit imports, recursive module discovery or a NixOS/Home Manager module solely for this packaging task.

Keep dependencies, build/test/runtime responsibilities and source filesets explicit. When introducing a source/test file, inspect the package and lint filesets, packaging entry point and pyproject.toml. Preserve the existing version source (pyproject), runtime SecretStorage and wrapper-resolved GUI tools; keep the failure-on-missing substitutions and packaged command contract. Avoid mixing tools needed by tests into runtime closure without necessity.

## 2. Make settings and invariants visible

Use simple explicit function arguments for the existing package API. Derive related values from one definition if they truly share a contract; keep independently selectable pkgs/checkJdk and runtime Java separate. If a future approved module adds structured options, use precise lib.mkOption types, enum for closed choices, attrsOf/submodule for repeated records and assertions for cross-option constraints. Do not add these abstractions to the present flake merely to imitate NixOS.

Keep Nix evaluation/build independent of login, real keyrings and game/user files. Testing secret-service integration must use the private D-Bus session and disposable environment defined by package.nix and tests/session.conf. Do not change the host, credentials, trust settings or flake.lock as part of a refactor.

## 3. Verification

For an approved code/package change, select relevant checks and record platform, SHA and result. From the repository root, in the development shell (nix develop), the existing lint commands include:

```sh
ruff check .
ruff format --check .
pyright --pythonpath "$(command -v python3)"
nixfmt --check flake.nix package.nix
statix check .
deadnix --fail flake.nix package.nix
actionlint .github/workflows/*.yml
zizmor --offline .github
```

Use nix fmt for intentional Nix formatting; avoid unrelated formatting churn. In [flake.nix](../../flake.nix), `checks.<system>.default` builds the package with synthetic auth/real Java probe, Xvfb GUI and private D-Bus keyring tests; `checks.<system>.lint` runs the static checks. The full existing gate is:

```sh
nix flake check --no-update-lock-file --print-build-logs
nix run --no-update-lock-file . -- --help
```

These are checks for later authorized verification, not commands to run merely when reading or editing documentation. Do not run tests/keyring.py in the user's active desktop session. Compare package/API outputs, wrapper behavior and dependency roles before/after refactors. [CI](../../.github/workflows/ci.yml) additionally checks the installed Ubuntu distribution and Nix on both architectures. Report local, CI, actual desktop/account and unavailable evidence separately. Documentation-only changes can use link, language-parity and diff checks with builds explicitly marked not run. A missing check is not a pass.
