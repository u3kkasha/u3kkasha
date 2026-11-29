{
  description = "Multi-System Nix Flake";

  outputs =
    { self, ... }@args:
    let
      inputs =
        (import ./.tack) {
          overrides = args.tackOverrides or { };
        }
        // {
          inherit self;
        };
      internal = import ./lib/internal/default.nix { inherit (inputs.nixpkgs) lib; };
      specialArgs = {
        inherit (inputs) self;
        inherit inputs internal;
        hm = inputs.home-manager.lib.hm;
        namespace = "internal";
      };
    in
    inputs.flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [ "x86_64-linux" ];
      flake =
        let
          sharedHomeModules = [
            inputs.catppuccin.homeModules.catppuccin
            inputs.mcp-servers-nix.homeManagerModules.default
            inputs.nix-skills.homeManagerModules.default
            inputs.nix-index-database.homeModules.nix-index
          ];
          sharedNixosModules = [
            ./modules/nixos/default.nix
            inputs.home-manager.nixosModules.home-manager
            inputs.nix-index-database.nixosModules.nix-index
            inputs.niri-flake.nixosModules.niri
            {
              home-manager.extraSpecialArgs = specialArgs;
              home-manager.sharedModules = sharedHomeModules;
            }
          ];
        in
        {
          nixosModules = {
            core = {
              imports = sharedNixosModules;
            };
          };
          nixosConfigurations = {
            nixos = inputs.nixpkgs.lib.nixosSystem {
              inherit specialArgs;
              modules = [
                inputs.self.nixosModules.core
                ./systems/x86_64-linux/nixos/default.nix
                {
                  home-manager.users.${internal.username} = {
                    imports = [
                      inputs.noctalia.homeModules.default
                      ./modules/home/noctalia/config.nix
                    ];
                  };
                }
                { nixpkgs.config.allowUnfreePredicate = internal.allowUnfreePredicate; }
              ];
            };
            nixos-wsl = inputs.nixpkgs.lib.nixosSystem {
              inherit specialArgs;
              system = "x86_64-linux";
              modules = [
                inputs.self.nixosModules.core
                inputs.nixos-wsl.nixosModules.default
                ./systems/x86_64-linux/nixos-wsl/default.nix
                { nixpkgs.config.allowUnfreePredicate = internal.allowUnfreePredicate; }
              ];
            };
          };
        };
      perSystem =
        { system, ... }:
        let
          pkgs = import inputs.nixpkgs { inherit system; };
          treefmt = inputs.treefmt-nix.lib.evalModule pkgs ./treefmt.nix;
          unitTests = import ./tests/unit.nix {
            inherit pkgs internal;
            lib = inputs.nixpkgs.lib;
          };
          configurationTests = import ./tests/configuration.nix {
            inherit pkgs internal;
            lib = inputs.nixpkgs.lib;
            inherit (inputs.self) nixosConfigurations;
          };
          tokenWrapperTests = import ./tests/token-wrapper.nix { inherit pkgs; };
        in
        {
          _module.args.pkgs = pkgs;
          formatter = treefmt.config.build.wrapper;
          devShells.default = inputs.devshell.legacyPackages.${system}.mkShell {
            imports = [
              "${inputs.devshell}/extra/git/hooks.nix"
            ];
            name = "nix-config";
            motd = "";
            env = [
              {
                name = "NH_FLAKE";
                eval = "$PRJ_ROOT";
              }
            ];
            git.hooks = {
              enable = true;
              pre-commit.text = ''
                set -euo pipefail
                nix build .#checks.${system}.formatting --no-link
                nix build .#checks.${system}.actionlint --no-link
                gitleaks git --staged --redact --no-banner
              '';
              pre-push.text = ''
                set -euo pipefail
                host="''${NIXOS_HOST:-$(hostname)}"
                case "$host" in
                  nixos)
                    hostBuild=".#nixos-build"
                    ;;
                  nixos-wsl)
                    hostBuild=".#nixos-wsl-build"
                    ;;
                  *)
                    echo "Unsupported host for pre-push checks: $host" >&2
                    echo "Set NIXOS_HOST to nixos or nixos-wsl to select a supported host." >&2
                    exit 1
                    ;;
                esac
                nix build \
                  .#checks.${system}.formatting \
                  .#checks.${system}.actionlint \
                  .#checks.${system}.unit-tests \
                  .#checks.${system}.token-wrapper-tests \
                  .#checks.${system}.gitleaks \
                  "$hostBuild" \
                  --no-link
              '';
            };
            packages = [
              pkgs.nh
              pkgs.nvd
              pkgs.tack
              pkgs.actionlint
              pkgs.gitleaks
            ];
          };
          packages = {
            nixos-build = inputs.self.nixosConfigurations.nixos.config.system.build.toplevel;
            nixos-wsl-build = inputs.self.nixosConfigurations.nixos-wsl.config.system.build.toplevel;
            # Integration Tests (Heavy - CI Only)
            vm-test-nixos = import ./tests/vm-nixos.nix {
              pkgs = import inputs.nixpkgs {
                inherit system;
                config.allowUnfreePredicate = internal.allowUnfreePredicate;
              };
              inherit inputs specialArgs;
            };
            vm-test-wsl-mock = import ./tests/vm-wsl-mock.nix {
              pkgs = import inputs.nixpkgs {
                inherit system;
                config.allowUnfreePredicate = internal.allowUnfreePredicate;
              };
              inherit inputs specialArgs;
            };
            # Quick internal-library policy assertions.
            unit-tests = unitTests;
            # Host policy evaluation and Codex merge behavior (medium/heavy).
            configuration-tests = configurationTests;
            # Repository-owned shell wrapper behavior with stub commands.
            token-wrapper-tests = tokenWrapperTests;
          };
          checks = {
            formatting = treefmt.config.build.check inputs.self;
            actionlint =
              pkgs.runCommand "actionlint"
                {
                  nativeBuildInputs = [ pkgs.actionlint ];
                }
                ''
                  actionlint ${./.github/workflows}/*.yml
                  touch $out
                '';
            # Quick internal-library policy assertions.
            unit-tests = unitTests;
            # Host policy evaluation and Codex merge behavior (medium/heavy).
            configuration-tests = configurationTests;
            # Repository-owned shell wrapper behavior with stub commands.
            token-wrapper-tests = tokenWrapperTests;
            gitleaks =
              pkgs.runCommand "gitleaks"
                {
                  nativeBuildInputs = [ pkgs.gitleaks ];
                }
                ''
                  gitleaks dir ${inputs.self} --verbose --no-banner
                  touch $out
                '';
          };
        };
    };
}
