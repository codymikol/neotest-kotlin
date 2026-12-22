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

            agents.drivers.claude.models = {
              default = "claude-sonnet-5-6";
              # Deprecated per-agent knobs, kept in step so the input document
              # never carries a stale 5.5 REVIEW_MODEL/WORKER_MODEL.
              review = "claude-opus-5-6";
              worker = "claude-sonnet-5-6";
              byName = {
                # Provisions the Filer subagent so butler findings get relayed as
                # issues instead of staying unprovisioned (empty is the default).
                filer.model = "claude-haiku-4-5-20251001";
                worker.model = "claude-sonnet-5-6";
                reviewer.model = "claude-opus-5-6";
                review-axis.model = "claude-opus-5-6";
              };
            };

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
