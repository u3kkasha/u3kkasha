# Feature Specification: Tack Input Management

**Feature Directory**: `027-tack-input-management`

**Created**: 2026-11-29

**Status**: Draft

**Input**: "Adopt Tack as the flake input pin manager, automate its update PRs, and pass GitHub API credentials safely"

## Intent and Scope

### Problem

The repository has many direct and transitive Nix inputs. The existing flake lock workflow provides reproducible pins and review PRs, but offers limited input update inspection and graph analysis. Several upstream flakes also resolve separate copies of Nixpkgs, while CI does not currently use the public substituters already configured for both hosts.

### Desired Outcome

Tack owns the pinned source set used by the system flake. Operators can inspect and selectively update pins by system, desktop, agent, or tooling group, while source-specific Nixpkgs follows remain intact to preserve upstream compatibility and cache reuse. CI uses the public substituters configured for both hosts. Scheduled updates refresh all groups; manual runs can select a group. The accepted Home Manager/Nixpkgs release mismatch remains unchanged.

### Out of Scope

- Enforcing or automatically correcting Home Manager and Nixpkgs release-version alignment. The current mismatch warning is accepted while retaining Nixpkgs unstable.
- Automatically applying every Tack dedup suggestion without compatibility review.
- Automatically applying system generations from CI.
- Changing user or system state versions.

## Affected Targets

| Target or layer                  | Affected? | Expected observable change                                      |
| -------------------------------- | --------- | --------------------------------------------------------------- |
| `nixos` host                     | Yes       | Resolves its current dependencies through Tack pins.            |
| `nixos-wsl` host                 | Yes       | Resolves its current dependencies through Tack pins.            |
| Shared NixOS modules             | No        | No module policy changes.                                       |
| Shared Home Manager modules      | No        | No user module behavior changes.                                |
| Developer shell or agent tooling | Yes       | Tack is available for pin inspection and maintenance.           |
| CI, caching, or verification     | Yes       | Tack updates pinned sources and opens reviewable pull requests. |

## User Scenarios & Testing

### User Story 1 - Inspect and Manage Pinned Inputs (Priority: P1)

As the system maintainer, I can inspect input update status and dependency relationships, then selectively or collectively update pins while preserving the flake's existing system outputs.

**Why this priority**: Better visibility and control over the multi-input graph are the reason for adopting Tack.

**Independent Test**: Run Tack's look and tree/dedup commands from a temporary copy, then evaluate and build both supported host configurations from the Tack-backed flake.

**Acceptance Scenarios**:

1. **Given** committed Tack pin declarations and lock data, **When** an operator runs `tack look`, **Then** it reports update status without changing the lock.
2. **Given** the Tack-backed flake, **When** Nix evaluates either host, **Then** all existing system outputs, inputs, and follows relationships resolve.

### User Story 2 - Automate Credential-Scoped Updates (Priority: P2)

As the system maintainer, I can run the scheduled or manual update job and receive a pull request containing Tack lock changes, with GitHub API access scoped to the update job.

**Why this priority**: Automated review reduces the effort of keeping the multi-input configuration current.

**Independent Test**: Validate the updater workflow and inspect that its built-in GitHub token is provided as `GH_TOKEN` to the update step without being written to Nix configuration or the Nix store.

**Acceptance Scenarios**:

1. **Given** a manual or scheduled workflow run, **When** Tack finds input updates, **Then** CI prepares a pull request containing the pin lock changes.
2. **Given** GitHub API rate limits or a missing token, **When** Tack runs, **Then** it fails clearly or falls back to unauthenticated access without disclosing a credential or corrupting the lock.

### Edge Cases

- Tack may suggest transitive deduplication that changes upstream compatibility; suggestions remain advisory until separately reviewed.
- GitHub token absence or API rate limiting must not corrupt committed pin declarations or lock data.
- Home Manager and Nixpkgs may report different release versions; that warning is accepted while the flake tracks Nixpkgs unstable.
- Reverting the feature commit restores the prior native-flake lock workflow; no runtime or user-state migration is required.

## Requirements

### Functional Requirements

- **FR-001**: The system flake MUST resolve all existing direct inputs through a committed Tack pin set and lock.
- **FR-002**: The system flake MUST preserve its existing output names, host composition, Nixpkgs unstable source, direct `follows` relationships, and Niri's distinct stable Nixpkgs input.
- **FR-007**: The pin configuration MUST organize direct pins into `system`, `desktop`, `agents`, and `tooling` groups so operators can inspect or update each area independently without changing each input's declared branch.
- **FR-008**: CI Nix setup MUST trust and use the same public substituters and signing keys configured for both hosts, in addition to the repository's Cachix cache.
- **FR-003**: The developer environment MUST provide the Tack command used by the documented maintenance workflow.
- **FR-004**: Scheduled and manually triggered CI MUST update Tack pins and prepare a reviewable pull request when the committed pin lock changes.
- **FR-005**: The update workflow MUST provide its GitHub API token as `GH_TOKEN` only in the update job step; it MUST NOT commit the token, write it to Nix settings, print it to logs, or copy it into the Nix store.
- **FR-006**: The feature MUST preserve state-version values and existing security boundaries.

### Invariants

- **INV-001**: Both host outputs, shared modules, and existing CI build targets remain available.
- **INV-002**: Nix evaluation and build inputs remain pinned and reproducible from committed source data.
- **INV-003**: Existing direct `follows` edges are retained; transitive follows are added only where the selected branch remains compatible and both host builds pass.

### Security and State

- **SEC-001**: GitHub Actions uses its built-in `GITHUB_TOKEN` as `GH_TOKEN` for update commands. The token is not stored in the flake, Nix settings, or committed files.
- **STATE-001**: No persistent system or Home Manager state changes are made; state versions remain unchanged.

## Success Criteria

### Measurable Outcomes

- **SC-001**: Tack reports all configured direct pins from the committed lock and both host builds evaluate using those pins.
- **SC-002**: The scheduled/manual updater uses `GH_TOKEN` in its step environment and creates a PR for lock changes without widening other workflow credential scopes.
- **SC-003**: Existing required verification and build jobs remain available for dependency-update pull requests.
- **SC-004**: Tack can list and selectively update each configured pin group, while the input tree preserves source-specific Nixpkgs follows and branch choices.
- **SC-005**: CI configures all public host substituters and trusted keys alongside the repository Cachix cache.

## Current-System Impact

- **Claims to update**: Input ownership and lock layout, developer maintenance commands, update workflow, token handling, and verification references to dependency locking.
- **Limitations resolved or introduced**: Replace native lock tooling with Tack's visibility and pin management. Preserve the current release mismatch warning as an accepted consequence of tracking Nixpkgs unstable.

## Assumptions

- Tack's current Nixpkgs package is suitable for the developer shell and update runner.
- The repository's built-in `GITHUB_TOKEN` is adequate for authenticated Tack API calls and creating the update PR; GitHub may require approval before running PR workflows created by that token.
- Tack replaces source pin storage and resolution, not flake-parts or output construction.
