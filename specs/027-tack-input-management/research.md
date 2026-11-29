# Research: Tack Input Management

## Decisions

### Use Tack as the lock authority while keeping the existing flake outputs

- **Decision**: Import Tack's generated `.tack` resolver inside the existing `flake.nix` outputs function and preserve the 17 existing direct inputs and current `follows` relationships.
- **Rationale**: Tack documents `tack init --convert` for existing flakes and its generated resolver returns an input attrset for use from a flake. In the temporary experiment, conversion imported 17 inputs without rewriting the system outputs.
- **Alternatives considered**: Keep native `flake.lock`; rejected because the goal is to use Tack's input inspection and graph-management commands. Apply `tack dedup` suggestions during conversion; rejected because the candidates can change transitive compatibility and need separate review.
- **Sources**: [Tack first commands](https://docs.manic.systems/tack/basic.html), [Tack pins.toml reference](https://docs.manic.systems/tack/pins-toml.html), [Tack README](https://github.com/manic-systems/tack).

### Supply the GitHub token with the updater step's `GH_TOKEN`

- **Decision**: Pass `${{ github.token }}` through the update step's `GH_TOKEN` environment variable.
- **Rationale**: Tack accepts `GH_TOKEN` directly and the local experiment succeeded with it. The Nix process wrapper in this repository instead injects an access token through ephemeral `NIX_CONFIG` only when `nix` is invoked; it does not export a token to standalone commands. Tack's documented opt-in for reading Nix config tokens did not work with the ephemeral environment in the experiment, so the workflow should use the direct, documented variable.
- **Alternatives considered**: Persist a token in Nix configuration or use a PAT/GitHub App immediately; rejected because the built-in workflow token is available and avoids adding a secret. A PAT or GitHub App remains a future option if workflow approval requirements become a problem.
- **Sources**: [Tack README](https://github.com/manic-systems/tack), [GitHub Actions workflow token guidance](https://docs.github.com/en/actions/how-tos/write-workflows/choose-when-workflows-run/trigger-a-workflow?apiVersion=2022-11-28), [Secure use reference](https://docs.github.com/en/actions/reference/security/securely-using-pull_request_target).

### Preserve Nixpkgs unstable and accept the existing release warning

- **Decision**: Keep the `nixos-unstable` input and do not add release equality assertions or change release branches.
- **Rationale**: The user explicitly chose to retain unstable Nixpkgs and accept the Home Manager 26.11 / Nixpkgs 27.05 warning. Tack can pin arbitrary existing refs and organize update sets, but does not understand whether those releases are compatible.
- **Alternatives considered**: Move both inputs to a matching stable branch and enforce equality; rejected by the user's explicit direction to avoid downgrading Nixpkgs and allow the mismatch.
- **Sources**: [Home Manager release process](https://github.com/nix-community/home-manager/blob/master/MAINTAINING.md), [Home Manager release option](https://github.com/nix-community/home-manager/blob/master/modules/misc/version.nix).

### Automate updates with a shell step and GitHub CLI

- **Decision**: Run `tack update` in a CI update step, then use the runner's `gh` command to push/update a dedicated branch and open or refresh a pull request.
- **Rationale**: No Tack-specific official GitHub Action was found. The repository already installs Nix and provides an update workflow with write permissions. A shell step avoids introducing another third-party Action.
- **Caveats**: The updater must update an existing PR as well as create a new one. A PR created with `GITHUB_TOKEN` may require approval before PR workflows run; avoid privileged `pull_request_target` execution on the generated branch.
- **Sources**: [Determinate update-flake-lock documentation](https://github.com/DeterminateSystems/update-flake-lock), [GitHub workflow token guidance](https://docs.github.com/en/actions/how-tos/write-workflows/choose-when-workflows-run/trigger-a-workflow?apiVersion=2022-11-28), [GitHub CLI `pr create`](https://cli.github.com/manual/gh_pr_create), [GitHub CLI `pr edit`](https://cli.github.com/manual/gh_pr_edit).

## Compatibility and Migration Notes

- The current native lock and a temporary Tack conversion were inspected read-only. Tack's `init --convert` writes pin declarations from `flake.nix`; a first `tack update` seeds Tack's lock from current upstream sources, so migration must compare the resulting direct revisions with the existing native lock before replacing it.
- The temporary test showed `tack look` reports all pins unchanged when `GH_TOKEN` is supplied.
- `tack dedup` found repeated Nixpkgs, Niri, and Xwayland Satellite dependencies, but no new follows rule is applied as part of this feature.
- Nixpkgs unstable remains at version 27.05 while the locked Home Manager revision reports 26.11. This mismatch is documented as accepted, per user direction; no compatibility CI check is added.
