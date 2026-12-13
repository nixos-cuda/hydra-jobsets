{
  tree,
  system,
  withCUDA,
  tests,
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
}
// (
  if tests then
    import ./report-tests.nix {
      skipTests = {
        dotnetCorePackages = true;
        azure-cli-extensions = true;
      };
    } pkgs
  else
    {
      extra = import ./release-extra-jobs.nix pkgs // {
        recurseForDerivations = true;
      };
    }
)
