# The dev shells. The root flake's `dev` partition loads this module with the
# inputs of nix/dev/flake.nix beside its own, so none of those inputs reach the
# lock of a flake that takes canibump as an input.
{ inputs, ... }:
{
  perSystem =
    { pkgs, system, ... }:
    let
      pkgs-typst = import inputs.nixpkgs-typst { inherit system; };

      # The same major as rustc's: a mismatched llvm-profdata rejects the
      # profraw format.
      llvm = pkgs.llvmPackages_21.llvm;

      # The tools of `just check-code`, `cover`, `crap` and `deny`: the
      # Rust gates and what they shell out to.
      rustTools = [
        inputs.cargo-crap-nix.packages.${system}.default
        inputs.ejectest.packages.${system}.default
        inputs.jscpd.packages.${system}.default
        inputs.linecop.packages.${system}.default
        # `mt`: `just check-tasks` and the commit-msg hook check the backlog
        # and each commit message against .mindtape/config.toml.
        inputs.mindtape.packages.${system}.default
        # Memoized command runner. Every arm of `just check` runs as
        # `mmz just <subgate>`, so an arm whose declared inputs are
        # unchanged since it last passed is skipped. Rules and their input
        # scopes live in .mmz/config.yaml. `mmz --is-fresh --tag gate`
        # asserts a prior pass without running anything.
        inputs.mmz.packages.${system}.default
        inputs.outdatty.packages.${system}.default
      ]
      ++ (with pkgs; [
        rustc
        cargo
        cargo-llvm-cov
        cargo-machete
        cargo-deny
        # cargo-nextest is the test runner `just test` gates on; doctests
        # run in a separate `cargo test --doc` pass
        # (canibump:nextest-doctests), so `just test` spells out both.
        cargo-nextest
        # `just count-tests` parses nextest's JSON listing with jq.
        jq
        clippy
        rustfmt
        just
      ]);

      # The tools of `just check-docs`: the site's toolchain, the Rust bits
      # the captures need to build the binary, and mmz, which every arm runs
      # through. The code gates' tools stay in rustTools, since the docs job
      # never calls them and their closures cost it minutes to compile.
      # cargo, rustc, jq and just appear in both lists; the default shell
      # dedupes them.
      docsTools = [
        # The one code-gate tool the docs half runs: `just mmz <subgate>`.
        inputs.mmz.packages.${system}.default
        inputs.tola.packages.${system}.default
        # The docs site: typst queries each page for its metadata, typlite
        # (in tinymist) writes the Markdown copies and the README, and
        # typstyle parses the pages for the doc gates.
        pkgs-typst.typst
        pkgs-typst.tinymist
        pkgs-typst.typstyle
      ]
      ++ (with pkgs; [
        cargo
        rustc
        jq
        just
        # pagefind indexes the built site for search. python3 runs the
        # mock upstream the docs captures ask (www/mock-upstream.py), and
        # util-linux's `script` gives each capture a terminal.
        pagefind
        python3
        util-linux
      ]);

      # Tools a contributor reaches for that no CI job runs.
      devTools = with pkgs; [
        cargo-mutants
        # The bump, CHANGELOG dating and commit behind `just release`.
        cargo-release
        # cargo-outdated is a dev aid, deliberately not wired into `just
        # check`: a new upstream release is not a reason for a gate to go
        # red.
        cargo-outdated
        # `wt` forks and lands worktrees: `just fork` and `just land` run
        # it, and .config/wt.toml holds the hooks it fires.
        worktrunk
        nixd
        rust-analyzer
      ];

      # canibump:llvm-cov-path-fallback
      llvmEnv = ''
        export LLVM_COV=${llvm}/bin/llvm-cov
        export LLVM_PROFDATA=${llvm}/bin/llvm-profdata
      '';
    in
    {
      # CI enters the narrow shells, so a job realizes only the toolchain
      # it runs: `.#rust` for the code gates, `.#docs` for the site.
      devShells.rust = pkgs.mkShell {
        nativeBuildInputs = rustTools;
        shellHook = llvmEnv;
      };
      devShells.docs = pkgs.mkShell {
        nativeBuildInputs = docsTools;
      };

      # For `nix develop`:
      devShells.default = pkgs.mkShell {
        # RUSTC_WRAPPER comes from the host session (e.g. a system-wide build
        # cache like kache); the dev shell inherits it and it never reaches the
        # `nix build` sandbox. No wrapper pinned here.
        nativeBuildInputs = pkgs.lib.unique (rustTools ++ docsTools ++ devTools);
        shellHook = llvmEnv + ''
          # Wire the tracked pre-commit hook (.githooks/) on every shell
          # entry, so a fresh clone's first `nix develop` installs it and
          # a hooksPath edit is picked up live. Quiet: log noise would
          # print on every shell a contributor opens.
          just install-hooks > /dev/null 2>&1
        '';
      };
    };
}
