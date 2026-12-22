{
  description = "neotest-kotlin";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
    spindrift.url = "github:jordansmall/spindrift";
  };

  outputs =
    inputs@{
      self,
      nixpkgs,
      flake-parts,
      spindrift,
    }:

    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "aarch64-darwin"
        "aarch64-linux"
        "x86_64-darwin"
        "x86_64-linux"
      ];

      imports = [ spindrift.flakeModules.default ];

      perSystem =
        { config, pkgs, ... }:
        {
          spindrift = {

            infra.image = {
              packages = p: [
                p.neovim
                p.gnumake
                p.git
                p.stylua
                p.temurin-bin-21
              ];
            };

            forge = {
              backend = "github";
              repoSlug = "codymikol/neotest-kotlin";
            };

            git.user = {
              name = "bot";
              email = "hi@codymikol.com";
            };

            dispatch = {
              maxParallel = 3;
              butler.chores = "bugs refactor docs-drift";
            };

            # Provisions the Filer subagent so butler findings get relayed as
            # issues instead of staying unprovisioned (empty is the default).
            agents.drivers.claude.models.byName.filer.model = "claude-haiku-4-5-20251001";

          };

          devShells.default = pkgs.mkShell {
            packages = [
              config.packages.spindrift
              pkgs.gnumake
              pkgs.temurin-bin-21
            ];
          };

        };
    };
}
