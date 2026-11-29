# Implementation Plan: Tack Input Management

**Feature Directory**: `027-tack-input-management` | **Date**: 2026-11-29 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/027-tack-input-management/spec.md`

## Summary

Replace native flake input locking with Tack's committed pin configuration, lock, and resolver while preserving all existing flake outputs, input sources, and follows relationships. Group direct pins by system, desktop, agents, and tooling so operators can selectively inspect and update them. Keep source-specific Nixpkgs follows intact to preserve tested upstream branches and cache reuse. Provide `pkgs` explicitly to flake-parts because Tack pins are not native flake inputs. Keep the Nixpkgs `nixos-unstable` branch and accept the current Home Manager/Nixpkgs release warning. Make Tack available in the developer shell, use the configured public substituters in CI, and replace the native lock updater with a Tack update job that receives the built-in GitHub token as `GH_TOKEN`.

## Technical Context

**Configuration language**: Nix, TOML, JSON, shell, YAML

**Flake architecture**: `flake-parts`, NixOS, Home Manager

**Affected hosts**: Both

**Affected layers**: Flake inputs, developer shell, CI, current-system memory

**Inputs/packages/options**: Tack package from the locked Nixpkgs; 17 existing direct inputs and their follows relationships; `GH_TOKEN`

**State or migration impact**: No user state migration; `systemStateVersion` and `homeStateVersion` stay unchanged. Source lock ownership moves from `flake.lock` to `.tack/pins.lock.json`.

**Security impact**: The update workflow grants only `contents: write` and `pull-requests: write`. Its built-in `GITHUB_TOKEN` is exposed as `GH_TOKEN` only in the update step; it is not added to flake or Nix settings. GitHub may require a maintainer to approve workflows on PRs created by that token. No PAT or GitHub App secret is required.

**Rollback**: Revert the feature commits to restore the native `flake.lock`, native flake inputs, and update workflow. Existing NixOS generations remain available; no runtime state is changed.

**Constraints**: Preserve `nixos-unstable`, every existing flake output, all current direct and transitive `follows` edges, Niri and Noctalia's cache-sensitive input trees, and the existing Home Manager 26.11 / Nixpkgs 27.05 warning. Do not collapse upstream input branches solely to reduce the apparent number of Nixpkgs revisions.

## Constitution Check

| Principle                           | Evidence of compliance                                                                                              | Status |
| ----------------------------------- | ------------------------------------------------------------------------------------------------------------------- | ------ |
| Declarative, reproducible ownership | `.tack/pins.toml`, `.tack/pins.lock.json`, and generated resolver are committed and own dependency revisions.       | PASS   |
| Shared modules and host boundaries  | No host-specific module or behavior changes.                                                                        | PASS   |
| State compatibility                 | No state-version or runtime state migration is included.                                                            | PASS   |
| Explicit security boundaries        | GitHub token exists only in the update job step environment; no token is written to configuration or the Nix store. | PASS   |
| Verification follows impact         | Check Tack integration, workflow syntax, formatting, and both host builds.                                          | PASS   |
| Current-system memory               | Update pin ownership, maintenance, CI, token, and verification claims.                                              | PASS   |
| Smallest coherent design            | Use the existing developer shell and runner's GitHub CLI; avoid a new PR action and avoid unreviewed dedup changes. | PASS   |

## Current and Target Design

### Current

`flake.nix` declares 17 direct inputs and uses native flake arguments; `flake.lock` captures direct and transitive dependency nodes. `.github/workflows/update-flake.yml` uses DeterminateSystems/update-flake-lock. Home Manager follows Nixpkgs, but the current evaluation warns that Home Manager reports 26.11 while Nixpkgs reports 27.05. The warning remains accepted because the user explicitly wants to keep Nixpkgs unstable. The interactive Nushell wrapper supplies `gh auth token` to `nix` via process-scoped `NIX_CONFIG`; this does not expose the token to standalone Tack.

### Target

`.tack/pins.toml` declares the existing direct inputs and current follows relationships, `.tack/pins.lock.json` pins revisions, and `.tack/default.nix` resolves them for existing flake outputs. `flake.nix` imports the Tack set, supplies `pkgs` explicitly to flake-parts, and retains its output definitions. The dev shell exposes `tack`. CI runs `tack update` with `GH_TOKEN: ${{ github.token }}` in the update step, then creates or updates a pin-update PR with the runner's GitHub CLI.

### Decision Rationale

Tack adds useful pin inspection and dependency-graph views, but does not infer compatibility between package sets. The source experiment showed that `tack init --convert` imports 17 declarations, `tack look` reports cleanly when `GH_TOKEN` is present, and `tack dedup` suggests transitive follows that should remain advisory. The current release mismatch will remain because preserving Nixpkgs unstable takes priority; no release-equality assertion or branch switch is in scope.

The updater uses GitHub's built-in token and `gh` CLI rather than introducing a new Action dependency. GitHub may hold the first PR workflow run for approval. If fully unattended PR checks later become necessary, a narrowly scoped GitHub App token can be evaluated separately.

### Repository Touchpoints

```text
.tack/pins.toml                    add declarative direct inputs and existing follows
.tack/pins.lock.json               add resolved pins
.tack/default.nix                  add generated resolver
flake.nix                          consume Tack pins, inject per-system pkgs, and add tack to developer shell
treefmt.nix                        exclude Tack-generated resolver and lock files from formatting
flake.lock                         remove obsolete native input lock
.github/workflows/update-flake.yml replace native flake-lock updater with tack update + PR
.github/workflows/verify.yml      configure the public substituters already used by both hosts
specs/027-tack-input-management/*  feature design and implementation record
.specify/memory/current-system.md  reconcile implemented workflow and policy
```

No external Action is added. `flake.lock` becomes obsolete once the Tack resolver is wired and should be removed to avoid two apparent pin authorities.

## Verification Matrix

| Requirement/story    | Target          | Verification command or observation                                                                                               | Local/CI |
| -------------------- | --------------- | --------------------------------------------------------------------------------------------------------------------------------- | -------- |
| FR-001, FR-002 / US1 | Flake           | `nix flake check .` and inspect both host outputs                                                                                 | CI       |
| FR-003               | Developer shell | `nix develop . --command tack --version`                                                                                          | Local    |
| FR-004, FR-005 / US2 | Update workflow | `actionlint .github/workflows/*.yml`; review workflow token scope and PR creation logic                                           | Local/CI |
| INV-001              | Both hosts      | `nix build .#nixos-build .#nixos-wsl-build --no-link`                                                                             | Local/CI |
| Feature workflow     | All             | `nix build .#checks.x86_64-linux.formatting .#checks.x86_64-linux.actionlint .#checks.x86_64-linux.configuration-tests --no-link` | Local    |

## Delivery and Recovery

1. Convert the current native input declarations in a temporary copy and compare resolved pins against the existing lock; review `tack dedup` output against branch intent before changing follows.
2. Add the committed Tack pin set and update the flake to consume it, then remove the superseded native lock.
3. Add Tack to the developer shell, group pins for scoped maintenance, replace the scheduled/manual updater, and verify token scope.
4. Configure CI with the public caches already trusted by both hosts, then run targeted checks and both host builds; VM checks remain CI-oriented due to their cost.
5. Roll back by reverting the change commits; do not change state versions or Nixpkgs channel.

## Current-System Reconciliation

After implementation, update the documented pin/lock ownership, operator commands, update PR workflow, credential scope, and verification matrix with the mandatory system-memory hook.

## Complexity Tracking

| Complexity                                        | Why required                                                                                               | Simpler alternative rejected because                                        |
| ------------------------------------------------- | ---------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------- |
| Tack pin set and resolver alongside flake outputs | Required for Tack to lock and expose input sources to this established system flake.                       | Native `flake.lock` cannot provide Tack's pin inspection or graph analysis. |
| Explicit per-system `pkgs` injection              | flake-parts normally finds Nixpkgs in native flake inputs, while Tack-managed pins are outside that graph. | Native flake input discovery fails evaluation after the migration.          |
