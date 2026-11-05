# NixOS-CUDA Hydra jobsets

This repository hosts the definitions of the jobsets running on the
[NixOS-CUDA Hydra instance](https://hydra.nixos-cuda.org/project/nixos-cuda).

## Upstream nixpkgs channels

All jobsets come in both an _unstable_ and a _stable_ flavor.
The corresponding upstream nixpkgs channels used are
`nixos-unstable-small` and `nixos-26.11-small`, respectively.

## Declarative jobsets

The jobsets configurations themselves are explicitly stored in this repo as well.
Indeed, we use the [declarative projects](https://hydra.nixos.org/build/320151937/download/1/hydra/plugins/declarative-projects.html) feature of Hydra.

- [`jobsets-spec.json`](./jobsets-spec.json) (the _declarative spec file_) configures the `.jobsets` jobset.
- [`jobsets.nix`](./jobsets.nix) defines the `jobsets` job (part of the `.jobsets` jobset) which generates the other jobsets.

The [`nixos-cuda` project](https://hydra.nixos-cuda.org/project/nixos-cuda) on Hydra pulls those files to configure the jobsets.

## Jobsets

### CUDA packages

- **jobsets:** `cuda-packages-{unstable,26.11,26.05}`
- **definition file:** [./jobsets/cuda-packages.nix](./jobsets/cuda-packages.nix)
- **Content:** All `cudaSupport`-sensitive nixpkgs packages (~2k packages).\
  More specifically, we evaluate nixpkgs with and without `cudaSupport` with
  [nix-nixpkgs-review](https://github.com/ConnorBaker/nix-nixpkgs-review)
  (each evaluation is a build, run with [iets](https://github.com/numtide/iets))
  to compute the set of packages whose hash changes when `cudaSupport` is enabled.
- **Purpose:** Ensure packages build correctly with CUDA features enabled.\
  While distributing the build artifacts of some NVIDIA products is not allowed
  by their license, the results from this jobset populate the
  [NixOS-CUDA binary cache](https://cache.nixos-cuda.org/).\
  This binary cache is intended to be used for internal development purposes only.

### CUDA GPU checks

- **jobsets:** `cuda-gpu-checks-{unstable,26.11,26.05}`
- **definition file:** [./jobsets/cuda-tests.nix](./jobsets/cuda-tests.nix)
- **Content:** All passthru tests that require access to an NVIDIA GPU at build time.\
  This requirement is encoded as `requiredSystemFeatures = [ "cuda" ];`, per the\
  [CUDA testing convention](https://github.com/NixOS/nixpkgs/blob/master/doc/languages-frameworks/cuda.section.md).\
  Tests are discovered by their system features, whatever they are named:\
  nested under `passthru.tests` (e.g. `tests.cuda.<name>`, `tests.<name>.gpuCheck`)\
  or as a top-level `passthru.gpuCheck`.\
  The tests are found by an evaluation of nixpkgs and its tests with
  [nix-nixpkgs-review](https://github.com/ConnorBaker/nix-nixpkgs-review), run with
  [iets](https://github.com/numtide/iets).\
  Tests requiring the `rocm` system feature are skipped: they need an AMD GPU.
- **Purpose:** Ensure packages are properly tested on physical hardware.
  Simply building a package with `cudaSupport` does not guarantee correct
  runtime behavior.\
  Therefore, we aim to add as many such _GPU checks_ as possible to important
  hardware-accelerated nixpkgs packages.\
  The role of this jobset is to run all of them in order to prevent spurious
  regressions.

### CUDA channels

- **jobsets:** `channel-{unstable,26.11,26.05}`
- **definition file:** [./jobsets/cuda-channel/default.nix](./jobsets/cuda-channel/default.nix)
- **Content:** Channel blockers listed in [./channel-blockers.nix](./channel-blockers.nix).
- **Purpose:** Ensure that the given packages and tests build successfully before bumping the
  `nixos-*-cuda` channels.

### Tools

- **jobset:** `tools` (a flake jobset)
- **Content:** [nix-nixpkgs-review](https://github.com/ConnorBaker/nix-nixpkgs-review)'s `hydraJobs`: builds of
  [iets](https://github.com/numtide/iets), the Nix evaluator its reports run.
- **Purpose:** The `iets` build input of the CUDA packages and GPU checks jobsets, and of the nixpkgs PR jobsets.


## Roadmap

- [ ] Add flake checks to test that each jobset evaluates successfully
- [ ] Add channels
    - [x] Create channel jobsets
    - [ ] Publish/push/bump channels
    - [ ] Ask nixpkgs-core team to have protected branches in `NixOS/nixpkgs` for our channels
    - [ ] Make them 'official' channels
