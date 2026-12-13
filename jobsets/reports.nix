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
  evaluator = if iets == null then pkgs.callPackage ./iets.nix { } else iets;
  reportSources = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.unions [
      ./report-root.nix
      ./report-tests.nix
      ./release-extra-jobs.nix
    ];
  };

  # The reports run inside build sandboxes. IETS can compute output paths
  # without opening a Nix store, and the derivation records IETS as an input.
  mkReport =
    {
      label,
      tree,
      system,
      withCUDA,
      tests ? false,
    }:
    pkgs.runCommand "report-${label}"
      {
        __structuredAttrs = true;
        nativeBuildInputs = [ pkgs.jq ];
        passthru = { inherit label; };
        settings = {
          inherit system withCUDA tests;
          tree = "${tree}";
          nixpkgsArgs = if tests then "${./gpu-report-args.nix}" else "${./report-args.nix}";
        };
      }
      ''
        env --ignore-environment HOME="$HOME" TMPDIR="$TMPDIR" IETS_PROGRESS=0 \
          ${lib.getExe evaluator} eval-jobs --impure --no-instantiate --workers 8 \
          --max-memory-size ${if tests then "2048" else "0"} \
          ${lib.optionalString tests "--apply 'drv: { requiredSystemFeatures = drv.requiredSystemFeatures or [ ]; }'"} \
          --expr "(import ${reportSources}/report-root.nix (builtins.fromJSON (builtins.readFile \"$NIX_ATTRS_JSON_FILE\")).settings)" \
          > jobs.jsonl

        jq --compact-output '
          { attrPath: .attrPath[1:] }
          + (
            if .error then
              { error: (.error | (split("\n") | map(select(test("^ *error: "))) | last | values | sub("^ *error: "; "")) // .) }
            else
              { outputs } + (if has("extraValue") then { extraValue } else {} end)
            end
          )
        ' jobs.jsonl | LC_ALL=C sort --unique > "$out"
      '';
in
rec {
  inherit pkgs;

  report =
    label: tree: system: withCUDA:
    mkReport {
      inherit
        label
        tree
        system
        withCUDA
        ;
    };

  gpuReport =
    tree: system:
    mkReport {
      inherit tree system;
      label = "tests-cuda-${system}";
      withCUDA = true;
      tests = true;
    };

  compare =
    pre: post:
    pkgs.runCommand "jobs-${pre.label}-${post.label}" { nativeBuildInputs = [ pkgs.jq ]; } ''
      mkdir "$out"
      # Equal report lines do not affect the diff.
      LC_ALL=C comm -23 ${pre} ${post} > pre.jsonl
      LC_ALL=C comm -13 ${pre} ${post} > post.jsonl
      jq --compact-output --null-input --slurpfile pre pre.jsonl --slurpfile post post.jsonl \
        --from-file ${./report-diff.jq} > "$out/diff.json"
      jq --compact-output '.added + .changed + .fixed | sort' "$out/diff.json" > "$out/changed.json"
    '';

  changed = comparison: lib.importJSON "${comparison}/changed.json";
  cudaSensitive = noCuda: cuda: changed (compare noCuda cuda);
}
