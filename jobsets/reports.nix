# IETS reports of Nixpkgs trees and the comparisons used by the PR and CUDA jobsets.
{
  nixpkgs,
  currentSystem,
  iets ? null,
}:
let
  pkgs = import nixpkgs {
    system = currentSystem;
    config = { };
    overlays = [ ];
  };
  inherit (pkgs) lib;
  reviewSrc = pkgs.fetchFromGitHub {
    owner = "ConnorBaker";
    repo = "nix-nixpkgs-review";
    rev = "a669c10d280849cf2aba0e498d3b1dfb920d7b75";
    hash = "sha256-5iEpLf1vWHPFifk8YBG82MmRmdutVqffE77YiCQFpDM=";
  };
  review = pkgs.callPackage "${reviewSrc}/lib.nix" {
    iets = if iets == null then pkgs.callPackage ./iets.nix { } else iets;
  };
in
rec {
  inherit pkgs;

  report =
    label: tree: system: withCUDA:
    review.mkReport {
      inherit label tree withCUDA;
      evalSystem = system;
      nixpkgsArgs = ./report-args.nix;
      extraJobs = ./release-extra-jobs.nix;
    };

  gpuReport =
    tree: system:
    review.mkReport {
      inherit tree;
      label = "tests-cuda-${system}";
      evalSystem = system;
      nixpkgsArgs = ./gpu-report-args.nix;
      withCUDA = true;
      tests = true;
      skipTests = {
        dotnetCorePackages = true;
        azure-cli-extensions = true;
      };
      apply = "drv: { requiredSystemFeatures = drv.requiredSystemFeatures or [ ]; }";
      maxMemorySize = 2048;
    };

  compare = pre: post: review.mkJobs { inherit pre post; };
  changed = comparison: lib.importJSON "${comparison}/changed.json";
  cudaSensitive = noCuda: cuda: changed (compare noCuda cuda);
}
