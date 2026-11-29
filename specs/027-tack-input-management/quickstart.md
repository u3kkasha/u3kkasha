# Tack Input Management Quickstart

## Prerequisites

- Nix and the repository's developer shell.
- `gh auth login` for authenticated local Tack API lookups.
- A committed `.tack/pins.toml` and `.tack/pins.lock.json`.

## Inspect pins

```bash
nix develop . --command tack look
nix develop . --command tack tree
nix develop . --command tack dedup
```

Expected: `look` reports each pin as unchanged or identifies an available update. `tree` shows direct and transitive inputs. `dedup` reports candidates only; review them before editing follows rules.

## Update pins locally

```bash
nix develop . --command bash -c 'GH_TOKEN="$(gh auth token)" tack update'
nix flake check .
nix build .#nixos-build .#nixos-wsl-build --no-link
```

Expected: `.tack/pins.lock.json` reflects the selected upstream revisions and both supported hosts still evaluate/build. Review all lock changes before committing.

## Validate the updater workflow

Inspect `.github/workflows/update-flake.yml` and verify that `GH_TOKEN` is set from `${{ github.token }}` only on the Tack update step. The workflow should update a dedicated PR branch and create or update a PR when the lock changes. GitHub may require approval before running workflows on an Actions-created PR.

## Review the release warning

The Home Manager 26.11 / Nixpkgs 27.05 warning is accepted while the flake uses Nixpkgs unstable. This feature does not change either branch or add a CI release compatibility assertion.
