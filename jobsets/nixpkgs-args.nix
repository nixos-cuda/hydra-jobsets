# The arguments the CUDA package and channel jobsets use to import Nixpkgs
# through release-lib. Package reports use ./report-args.nix.
{ withCUDA, ... }:
{
  config = {
    allowUnfree = true;
    cudaSupport = withCUDA;
    inHydra = true;

    # Don't evaluate duplicate and/or deprecated attributes
    allowAliases = false;
  };

  __allowFileset = false;
}
