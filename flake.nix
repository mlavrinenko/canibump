{
  # Only what `packages.default` builds from. The dev shells' inputs sit in
  # nix/dev/flake.nix, so a flake that takes canibump as an input locks these
  # and nothing else.
  inputs = {
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };
    naersk = {
      url = "github:nix-community/naersk";
      inputs.nixpkgs.follows = "nixpkgs";
      # naersk's own toolchain option, unused here: the build takes nixpkgs'
      # rustc and cargo.
      inputs.fenix.follows = "";
    };
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
  };

  outputs =
    inputs@{ flake-parts, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      imports = [ flake-parts.flakeModules.partitions ];

      systems = [
        "aarch64-darwin"
        "aarch64-linux"
        "x86_64-darwin"
        "x86_64-linux"
      ];

      # `nix develop` loads the dev partition, and with it nix/dev's inputs;
      # `nix build` and `nix run` never do.
      partitionedAttrs.devShells = "dev";
      partitions.dev = {
        extraInputsFlake = ./nix/dev;
        module = ./nix/dev/shell.nix;
      };

      perSystem =
        { lib, pkgs, ... }:
        let
          naersk' = pkgs.callPackage inputs.naersk { };
          # The Cargo build reads the manifests and the crate sources. Tests,
          # docs, the site and tasks are not build inputs.
          src = lib.fileset.toSource {
            root = ./.;
            fileset = lib.fileset.unions [
              ./Cargo.lock
              ./Cargo.toml
              ./src
            ];
          };
        in
        {
          # For `nix build` & `nix run`:
          packages.default = naersk'.buildPackage {
            inherit src;
            nativeBuildInputs = [ pkgs.installShellFiles ];
            # Completions and the manifest schema come from the built binary, so
            # they cannot drift from the CLI or the manifest types.
            postInstall = ''
              installShellCompletion --cmd canibump \
                --bash <($out/bin/canibump completions bash) \
                --zsh <($out/bin/canibump completions zsh) \
                --fish <($out/bin/canibump completions fish)
              mkdir -p $out/share/canibump
              $out/bin/canibump schema > $out/share/canibump/canibump.schema.json
            '';
          };
        };
    };
}
