{
  fetchFromGitHub,
  stdenv,
}:
let
  # Resolve the upstream flake's inputs as fixed-output derivations so legacy
  # Hydra jobsets can use the same package under restricted evaluation.
  ietsSrc = fetchFromGitHub {
    owner = "numtide";
    repo = "iets";
    rev = "1e5aae36bbc046f0d4086df95aea6ef60da50c3a";
    hash = "sha256-iMJKbyPF03DAGEa2XjKEcKIcf78ra2oQtdpSZrAEUBk=";
  };
  craneSrc = fetchFromGitHub {
    owner = "ipetkov";
    repo = "crane";
    rev = "5b11710bb76ad7a97764dc630775a89d34d8c019";
    hash = "sha256-YWX0RjFUUEPLpV0YAtHc9YNWkcR8Y7RDJ97E5Dmo5gE=";
  };
  nixpkgsSrc = fetchFromGitHub {
    owner = "NixOS";
    repo = "nixpkgs";
    rev = "c555305170f8bdcc9d420912c04cdf3d6d61d08c";
    hash = "sha256-P2MPChVGraSc3Lt8RCUpTwu07reSinLxqmVV/rzq2io=";
  };

  lib = import "${nixpkgsSrc}/lib";
  upstream = (import "${ietsSrc}/flake.nix").outputs {
    self = upstream;
    nixpkgs = {
      inherit lib;
      legacyPackages = lib.genAttrs lib.systems.flakeExposed (
        system: import nixpkgsSrc { inherit system; }
      );
    };
    crane.mkLib = pkgs: import "${craneSrc}/default.nix" { inherit pkgs; };
  };
in
upstream.packages.${stdenv.hostPlatform.system}.default
