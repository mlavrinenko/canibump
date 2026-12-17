#import "@local/mindtape:0.2.0": *
#import "../lib.typ": *

#show: task.with(
  title: "Retire qahq from canibump",
  kind: "dev",
  priority: ice(
    impact: 7,
    confidence: 0.9,
    ease: 7,
  ),
  difficulty: 2,
  tags: ("tooling", "cib"),
  estimate: (src-files: 10),
  x-goals: (
    product: (
      one-command: neutral,
      many-targets: neutral,
      whole-chain: neutral,
      honest-state: neutral,
      offline-readers: neutral,
      typed-not-scripted: neutral,
    ),
    process: (
      sound-codebase: helps[the dev shell locks only its own tools and every gate still runs],
      docs-match-code: helps[AGENTS.md and CONTRIBUTING.md point at nix/dev/shell.nix, where the shells now live],
    ),
  ),
  assignee: "agent",
  status: done(2026, 12, 17),
)

== Problem

+ Keep canibump's dev shells and CI on qahq.
+ 🔴 qahq bundles every tool, so a flake that takes canibump as an input locks them all, and the dev shell depends on a cache and copied derivations that qahq is retiring.
+ The dev shells lived in the root flake and the CI action trusted `qahq.cachix.org`.


== TO-BE

- 🟢 The root flake locks only what `packages.default` builds from; the dev shells live in the `dev` partition with their own lock under `nix/dev/`.
- 🟢 Every dev tool comes directly from its own flake, including `cargo-crap-nix.packages.${system}.default` rather than a copied derivation; transitive `qahq` inputs are cut with `follows = ""`.
- 🟢 CI trusts only `mlavrinenko.cachix.org` and publishes through `mlavrinenko/.github`'s `v1` cache workflow.


== Changes

- `flake.nix`, `flake.lock`: flake-parts partitions; only `flake-parts`, `naersk` and `nixpkgs` remain in the root lock.
- `nix/dev/flake.nix`, `nix/dev/flake.lock`, `nix/dev/shell.nix`: the shells' own inputs, including `cargo-crap-nix`, and their shared lock; the copied `cargo-crap.nix` is gone.
- `.github/actions/nix/action.yml`, `.github/workflows/nix-cache.yml`: trust the replacement cache and publish it through the shared workflow.
- `.mmz/config.yaml`, `canibump.toml`, `outdatty.yaml`, `outdatty.lock`: watch `nix/dev/**` and keep the drift check fresh.
- `AGENTS.md`, `CONTRIBUTING.md`: point at `nix/dev/shell.nix` and the published MindTape flake.


== Rollback

Revert the commit; the root flake and dev shell take qahq again.


== Out of scope

- Changing the gates, recipes or canibump's checks.
- Retiring the old qahq cache or the remaining qahq consumers; qahq's own retirement owns that.


== Dogfood

Not applicable. It changes the dev shell and CI, not canibump's checks.
