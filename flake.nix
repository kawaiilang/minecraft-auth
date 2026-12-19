{
  description = "Microsoft authentication for Minecraft Java using GNOME Keyring";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      forAllSystems = nixpkgs.lib.genAttrs [
        "x86_64-linux"
        "aarch64-linux"
      ];
      mkAuth =
        {
          pkgs,
          checkJdk ? pkgs.jdk25,
        }:
        pkgs.callPackage ./package.nix { inherit checkJdk; };
      lintTools =
        pkgs:
        let
          pythonEnv = pkgs.python3.withPackages (packages: [ packages.secretstorage ]);
          python = [
            pythonEnv
            pkgs.ruff
            pkgs.pyright
          ];
          nix = [
            pkgs.nixfmt
            pkgs.statix
            pkgs.deadnix
          ];
          workflows = [
            pkgs.actionlint
            pkgs.shellcheck
            pkgs.zizmor
          ];
        in
        {
          inherit
            pythonEnv
            python
            nix
            workflows
            ;
          packages = python ++ nix ++ workflows;
        };
    in
    {
      lib = { inherit mkAuth; };
      packages = forAllSystems (system: {
        default = mkAuth { pkgs = nixpkgs.legacyPackages.${system}; };
      });
      formatter = forAllSystems (system: nixpkgs.legacyPackages.${system}.nixfmt-tree);
      devShells = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          tools = lintTools pkgs;
        in
        {
          default = pkgs.mkShellNoCC {
            inherit (tools) packages;
          };
        }
      );
      checks = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          tools = lintTools pkgs;
          mkLint =
            name: files: script:
            let
              src = pkgs.lib.fileset.toSource {
                root = ./.;
                fileset = pkgs.lib.fileset.unions files;
              };
            in
            pkgs.runCommand "minecraft-auth-lint-${name}" { nativeBuildInputs = tools.${name}; } ''
              export HOME="$TMPDIR"
              cd ${src}
              ${script}
              touch "$out"
            '';
          lint-python =
            mkLint "python"
              [
                ./pyproject.toml
                ./minecraft_auth.py
                ./tests
              ]
              ''
                export RUFF_CACHE_DIR="$TMPDIR/ruff-cache"
                ruff check .
                ruff format --check .
                pyright --pythonpath ${pkgs.lib.getExe tools.pythonEnv}
              '';
          lint-nix =
            mkLint "nix"
              [
                ./flake.nix
                ./package.nix
              ]
              ''
                nixfmt --check flake.nix package.nix
                statix check .
                deadnix --fail flake.nix package.nix
              '';
          lint-workflows = mkLint "workflows" [ ./.github ] ''
            shopt -s nullglob dotglob
            workflows=(.github/workflows/*.yml .github/workflows/*.yaml)
            if (( ''${#workflows[@]} == 0 )); then
              echo "No workflow files found in .github/workflows" >&2
              exit 1
            fi
            actionlint -shellcheck ${pkgs.lib.getExe pkgs.shellcheck} "''${workflows[@]}"
            zizmor --offline .github
          '';
        in
        {
          inherit (self.packages.${system}) default;
          inherit lint-python lint-nix lint-workflows;
          lint = pkgs.runCommand "minecraft-auth-lint" { } ''
            test -e ${lint-python}
            test -e ${lint-nix}
            test -e ${lint-workflows}
            touch "$out"
          '';
        }
      );
    };
}
