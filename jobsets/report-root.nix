{
  tree,
  system,
  withCUDA,
  nixpkgsArgs,
}:
let
  pkgs = import tree ({ inherit system; } // import nixpkgsArgs { inherit withCUDA; });
in
{
  recurseForDerivations = true;
  packages = pkgs // {
    recurseForDerivations = true;
  };
  extra = import ./release-extra-jobs.nix pkgs // {
    recurseForDerivations = true;
  };
}
