# The dev shells' own inputs. The root flake's `dev` partition reads them
# through flake-parts, so they live in this lock and never in the root one,
# which every flake that takes canibump as an input copies. Nothing here is
# built from this flake: update an input with
# `nix flake update --flake ./nix/dev <input>`.
{
  inputs = {
    # QA tools direct from their own flakes, never through qahq: qahq would
    # pull every tool into the lock, including a copy of canibump itself.
    # CRAP metric gate. Keep its own nixpkgs pin so the derivation matches the
    # published binary cache instead of following another nixpkgs.
    cargo-crap-nix.url = "github:mlavrinenko/cargo-crap-nix";
    ejectest = {
      url = "github:mlavrinenko/ejectest";
      # Used only by ejectest's own dev shell; cut the qahq dependency.
      inputs.qahq.follows = "";
    };
    jscpd = {
      # Upstream's own tag: v5.4.3 builds the flake again
      # (kucherenko/jscpd#1272), so no fork. A current fenix, as upstream's pin
      # uses the deprecated stdenv.isLinux, and the nixpkgs already pinned for
      # Typst, which is also upstream's own lock pin.
      url = "github:kucherenko/jscpd/v5.4.3";
      inputs = {
        nixpkgs.follows = "nixpkgs-typst";
        fenix = {
          url = "github:nix-community/fenix";
          inputs.nixpkgs.follows = "nixpkgs-typst";
        };
      };
    };
    linecop.url = "github:mlavrinenko/linecop";
    # Published mindtape, not the sibling working tree.
    mindtape.url = "github:mlavrinenko/mindtape";
    mmz = {
      url = "github:mlavrinenko/mmz";
      # Used only by mmz's own dev shell; cut the qahq dependency.
      inputs.qahq.follows = "";
    };
    outdatty = {
      url = "github:mlavrinenko/outdatty";
      # Used only by outdatty's own dev shell; cut the qahq dependency.
      inputs.qahq.follows = "";
    };
    # The docs toolchain: Typst 0.14 and the tinymist (typlite) built on it,
    # the Typst that tola 0.7.1 embeds. A page that compiles under one must
    # compile under the others, so they move together. Same pin as mindtape.
    nixpkgs-typst.url = "github:NixOS/nixpkgs/9f11f828c213641c2369a9f1fa31fe31557e3156";
    # Typst-native static site generator that builds the docs under www/.
    tola.url = "github:tola-rs/tola-ssg/v0.7.1";
  };

  outputs = _: { };
}
