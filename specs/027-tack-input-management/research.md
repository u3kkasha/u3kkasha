# Research: Tack Input Management

## Decisions

### Use Tack as the lock authority while keeping the existing flake outputs

- **Decision**: Import Tack's generated `.tack` resolver inside the existing `flake.nix` outputs function and preserve the 17 existing direct inputs and current `follows` relationships.
- **Rationale**: Tack documents `tack init --convert` for existing flakes and its generated resolver returns an input attrset for use from a flake. With Tack 2.0.0, conversion imported 17 inputs; after `tack update`, all 17 direct locked revisions matched the existing `flake.lock` exactly.
- **Alternatives considered**: Keep native `flake.lock`; rejected because the goal is to use Tack's input inspection and graph-management commands. Apply `tack dedup` suggestions during conversion; rejected because the candidates can change transitive compatibility and need separate review.
- **Sources**: [Tack first commands](https://docs.manic.systems/tack/basic.html), [Tack pins.toml reference](https://docs.manic.systems/tack/pins-toml.html), [Tack README](https://github.com/manic-systems/tack).

### Supply the GitHub token with the updater step's `GH_TOKEN`

- **Decision**: Pass `${{ github.token }}` through the update step's `GH_TOKEN` environment variable.
- **Rationale**: Tack accepts `GH_TOKEN` directly and the local experiment succeeded with it. The Nix process wrapper in this repository instead injects an access token through ephemeral `NIX_CONFIG` only when `nix` is invoked; it does not export a token to standalone commands. Tack's documented opt-in for reading Nix config tokens did not work with the ephemeral environment in the experiment, so the workflow should use the direct, documented variable.
- **Alternatives considered**: Persist a token in Nix configuration or use a PAT/GitHub App immediately; rejected because the built-in workflow token is available and avoids adding a secret. A PAT or GitHub App remains a future option if workflow approval requirements become a problem.
- **Sources**: [Tack README](https://github.com/manic-systems/tack), [GitHub Actions workflow token guidance](https://docs.github.com/en/actions/how-tos/write-workflows/choose-when-workflows-run/trigger-a-workflow?apiVersion=2022-11-28), [Secure use reference](https://docs.github.com/en/actions/reference/security/securely-using-pull_request_target).

### Inject `pkgs` explicitly for flake-parts

- **Decision**: Build the per-system package set with `import inputs.nixpkgs { inherit system; }` and expose it through `perSystem._module.args.pkgs`.
- **Rationale**: `flake-parts` normally derives `inputs'.nixpkgs` from the native flake input graph. Tack-managed pins are loaded by a resolver and are not native flake inputs; the initial `nix flake check . --no-build` failed with flake-parts' explicit missing-nixpkgs diagnostic. Supplying the package set explicitly restored evaluation without changing outputs.
- **Alternative considered**: Keep Nixpkgs as a native flake input alongside Tack; rejected because it would create two input/lock authorities and complicate reproducibility.
- **Source**: flake-parts' [`modules/nixpkgs.nix`](https://github.com/hercules-ci/flake-parts/blob/main/modules/nixpkgs.nix).

### Preserve Nixpkgs unstable and accept the existing release warning

- **Decision**: Keep the `nixos-unstable` input and do not add release equality assertions or change release branches.
- **Rationale**: The user explicitly chose to retain unstable Nixpkgs and accept the Home Manager 26.11 / Nixpkgs 27.05 warning. Tack can pin arbitrary existing refs and organize update sets, but does not understand whether those releases are compatible.
- **Alternatives considered**: Move both inputs to a matching stable branch and enforce equality; rejected by the user's explicit direction to avoid downgrading Nixpkgs and allow the mismatch.
- **Sources**: [Home Manager release process](https://github.com/nix-community/home-manager/blob/master/MAINTAINING.md), [Home Manager release option](https://github.com/nix-community/home-manager/blob/master/modules/misc/version.nix).

### Preserve source-specific follows and use Tack groups for scoped maintenance

- **Decision**: Keep the current follows graph and branch choices. Assign each direct pin to one of the `system`, `desktop`, `agents`, or `tooling` groups, and make manual updater runs accept one group while scheduled runs continue updating all pins.
- **Rationale**: `tack dedup` identifies repeated Nixpkgs, Niri, and Xwayland sources, but those edges include intentional stable/unstable choices and package-specific Nixpkgs revisions. A broad Nixpkgs follow caused a Noctalia source build instead of a cache hit and also changed the `llm-agents.nix`-provided Codex package derivation, triggering a Rust source build. Preserving source-specific input trees avoids those costs; groups provide useful selection without rewriting branch relationships. No new `all_follow` rules are retained.
- **Alternatives considered**: Apply the broad `all_follow` suggestion to reduce duplicate revisions; rejected because it defeated cache reuse and rebuilt large packages. Add only a follow for inputs without a dedicated cache; rejected because the Codex package still rebuilt against the changed Nixpkgs revision.
- **Sources**: [Tack advanced features](https://docs.manic.systems/tack/advanced.html), [Tack pins.toml reference](https://docs.manic.systems/tack/pins-toml.html), [llm-agents.nix cache guidance](https://github.com/numtide/llm-agents.nix#binary-cache).

### Keep skill-source fetches at evaluation time

- **Decision**: Do not enable Tack's `fetch_mode = "build"` for the three GitHub-backed skill source inputs.
- **Rationale**: `modules/home/default.nix` reads the dotnet skills tree and checks for `SKILL.md` files while evaluating the Home Manager configuration. The initial `nix flake check . --no-build` with build-time fetch failed because those derivation-backed source paths were not valid for this evaluation-time filesystem scan. Changing the module to hard-code skill paths could avoid the scan but would trade away automatic discovery and add maintenance whenever upstream adds or removes skills; that refactor is not justified for three source inputs.
- **Alternatives considered**: Change Home Manager skill installation to hard-code paths so fetches can be deferred; rejected due to losing dynamic discovery and the additional upkeep.
- **Source**: [Tack pins.toml reference](https://docs.manic.systems/tack/pins-toml.html), `modules/home/default.nix` dynamic skill discovery.

### Reuse the configured public substituters in CI

- **Decision**: Configure the verification and build jobs with the same Nix Community, Numtide, Noctalia, and Niri substituters and public keys as the two host configurations, alongside the repository Cachix cache.
- **Rationale**: The NixOS host configuration only takes effect after host activation and therefore does not configure GitHub runners. Supplying these public read-only caches to the CI Nix installer lets CI reuse available upstream system closures as well as the private project cache.
- **Alternatives considered**: Add a new Tack-specific cache; rejected because the current Nixpkgs package is already pinned and adding another trusted signing key is not justified by the small tool build. Rely on the project Cachix cache alone; rejected because it does not cover all upstream closures available from the existing public caches.
- **Sources**: [Tack binary cache](https://github.com/manic-systems/tack#binary-cache), existing `lib/internal/cache.nix` public cache declarations.

### Automate updates with a shell step and GitHub CLI

- **Decision**: Run `tack update` in a CI update step, then use the runner's `gh` command to push/update a dedicated branch and open or refresh a pull request.
- **Rationale**: No Tack-specific official GitHub Action was found. The repository already installs Nix and provides an update workflow with write permissions. A shell step avoids introducing another third-party Action.
- **Caveats**: The updater must update an existing PR as well as create a new one. A PR created with `GITHUB_TOKEN` may require approval before PR workflows run; avoid privileged `pull_request_target` execution on the generated branch.
- **Sources**: [Determinate update-flake-lock documentation](https://github.com/DeterminateSystems/update-flake-lock), [GitHub workflow token guidance](https://docs.github.com/en/actions/how-tos/write-workflows/choose-when-workflows-run/trigger-a-workflow?apiVersion=2022-11-28), [GitHub CLI `pr create`](https://cli.github.com/manual/gh_pr_create), [GitHub CLI `pr edit`](https://cli.github.com/manual/gh_pr_edit).

## Compatibility and Migration Notes

- The current native lock and a temporary Tack 2.0.0 conversion were inspected before implementation. `tack init --convert` imports declarations from `flake.nix`; a first `tack update` seeds Tack's lock from current upstream sources. All 17 resolved direct revisions matched the existing native lock exactly.
- The temporary test showed `tack look` reports all pins unchanged when `GH_TOKEN` is supplied, and `tack tree` displays the transitive graph.
- `tack dedup` found repeated Nixpkgs, Niri, and Xwayland Satellite dependencies. No dedup rules were applied because the suggested edges include distinct branch choices and cache-sensitive derivations; manual update groups were added instead.
- Tack build-time fetch was evaluated for non-flake skill sources, but the Home Manager module needs those directories during evaluation, so the pins retain evaluation-time fetching.
- A broad Nixpkgs follow caused Noctalia and Codex package rebuilds; it was removed. CI uses the same four public caches and keys as the host configurations.
- Nixpkgs unstable remains at version 27.05 while the locked Home Manager revision reports 26.11. This mismatch is documented as accepted, per user direction; no compatibility CI check is added.
