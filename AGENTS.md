# Repository instructions

Japanese: [AGENTS-jp.md](AGENTS-jp.md)

- Preserve unrelated changes, user data and existing behavior. Stay within the requested scope and use the narrowest existing owner of a change. Before adding a permanent instruction, consider a regression test or lint rule.
- This is the Linux authentication helper, not the consuming launcher or a host configuration. Do not use real accounts, credentials, desktop keyrings or game launches for development tests. Never expose credentials in output or artifacts. Ask before any real account operation, deployment or dependency/lock update.
- Read [Python design and review](docs/engineering/python.md) for Python changes and [Nix design and review](docs/engineering/nix.md) for Nix packaging changes. Apply them to touched code; explain significant exceptions. Do not refactor unrelated code or change public contracts as a side effect.
- Keep Python 3.10+, Ruff (including S and ANN) and Pyright standard for source and tests, with strict checks on the files listed in [pyproject.toml](pyproject.toml). Add focused regression coverage and select the applicable [formatting, lint, type and package checks](docs/engineering/ci.md). Preserve existing gates. Report exact commands, results and anything not verified. Never claim a pass for an unrun check.
- Use the repository's auth-upstream-review skill if available for upstream adoption research; it is not required for ordinary implementation/review and does not authorize changes or account operations. Keep research and implementation separate. Do not import external orchestration or user-specific instructions.
