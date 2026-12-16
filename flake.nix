{
  description = "CUDA Hydra jobset generator";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable-small";
    iets.url = "github:numtide/iets/1e5aae36bbc046f0d4086df95aea6ef60da50c3a";
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };
    git-hooks-nix = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      flake-parts,
      nixpkgs,
      iets,
      ...
    }@inputs:
    let
      currentSystem = builtins.currentSystem or "x86_64-linux";
      reportJobsetArgs = {
        inherit currentSystem nixpkgs;
        iets = iets.packages.${currentSystem}.default;
      };
    in
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];

      imports = [
        inputs.git-hooks-nix.flakeModule
      ];

      flake.jobsets = {
        cuda-packages = import ./jobsets/cuda-packages.nix reportJobsetArgs;
        cuda-tests = import ./jobsets/cuda-tests.nix { inherit nixpkgs; };
        cuda-channel = import ./jobsets/cuda-channel/default.nix {
          inherit nixpkgs;
          channelName = "nixos-unstable-cuda";
        };
      };

      perSystem =
        { system, ... }:
        {
          pre-commit.settings.hooks = {
            actionlint.enable = true;
            nixfmt.enable = true;
          };
          checks =
            let
              projects = import ./jobsets.nix;
              declarativeJobsets = import ./declarative-jobsets.nix;
              jobsetsForProjects = nixpkgs.lib.genAttrs (nixpkgs.lib.attrNames projects) (
                projectName:
                (declarativeJobsets {
                  inherit projectName nixpkgs system;
                  declInput = { };
                }).jobsets
              );
            in
            jobsetsForProjects;
        };
    };
}
