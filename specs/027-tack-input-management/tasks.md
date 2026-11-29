---
description: "Nix configuration implementation tasks"
---

# Tasks: Tack Input Management

**Input**: `spec.md`, `plan.md`, `research.md`, and `quickstart.md` from `specs/027-tack-input-management/`

**Organization**: Tasks are grouped by independently verifiable configuration outcome.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Safe to execute concurrently because files and dependencies do not overlap.
- **[US#]**: Traceability to the specification's configuration outcome.
- Every task names exact repository paths or verification commands.

## Phase 1: Guardrails and Baseline

**Purpose**: Establish the current input set, accepted version warning, and rollback evidence.

- [ ] T001 Record the 17 direct input declarations, follows edges, host output names, and current accepted Home Manager/Nixpkgs warning from `flake.nix`, `flake.lock`, and both host evaluations.
- [ ] T002 In a temporary directory, run Tack conversion and update against copies of `flake.nix` and `flake.lock`; compare all direct revisions and follows edges before creating committed Tack pins.

## Phase 2: Foundational Work

**Purpose**: Establish Tack as the committed input resolver before enabling user workflows.

- [ ] T003 [P] Add `pkgs.tack` to the developer shell package list in `flake.nix`.
- [ ] T004 Wire `flake.nix` outputs to the generated `.tack` resolver while preserving the 17 existing direct pins, follows, and every current output; add `.tack/pins.toml`, `.tack/pins.lock.json`, and `.tack/default.nix` and remove obsolete `flake.lock`.

## Phase 3: User Story 1 - Inspect and Manage Pinned Inputs (Priority: P1)

**Goal**: Use Tack to inspect and update the exact dependency graph used by both hosts.

**Independent Test**: `nix develop . --command tack look`, `nix develop . --command tack tree`, and evaluation/build of both host outputs all succeed from committed Tack pin data.

- [ ] T005 [US1] Validate the committed resolver with `nix develop . --command tack --version`, `nix develop . --command tack look`, `nix develop . --command tack tree`, and `nix flake check .`.
- [ ] T006 [US1] Build both supported hosts with `nix build .#nixos-build .#nixos-wsl-build --no-link` and confirm the Nixpkgs unstable input and accepted release warning remain unchanged.
- [ ] T007 [US1] Review `nix develop . --command tack dedup` output and keep the existing follows graph unchanged unless a candidate is independently proven safe and explicitly added to the plan.

## Phase 4: User Story 2 - Automate Credential-Scoped Updates (Priority: P2)

**Goal**: Replace native lock automation with a Tack-based update PR while limiting token scope.

**Independent Test**: `actionlint .github/workflows/*.yml` passes, the update step sets `GH_TOKEN` from `${{ github.token }}`, and the workflow creates or refreshes a PR only when Tack lock files change.

- [ ] T008 [US2] Replace `.github/workflows/update-flake.yml`'s `update-flake-lock` action with `tack update` from the repository dev shell, a step-scoped `GH_TOKEN`, and `gh` CLI logic that updates a dedicated branch and creates or updates its PR.
- [ ] T009 [US2] Keep updater permissions to `contents: write` and `pull-requests: write`; ensure no token is written to `NIX_CONFIG`, flake files, generated Nix files, or workflow logs.
- [ ] T010 [US2] Validate `.github/workflows/update-flake.yml` with `actionlint` and review that the ordinary `pull_request` verification/build workflow remains enabled for generated PRs, with GitHub approval caveat documented.

## Phase 5: Polish and Cross-Cutting Concerns

**Purpose**: Reconcile operator documentation and complete the required verification.

- [ ] T011 Run `nix build .#checks.x86_64-linux.formatting .#checks.x86_64-linux.actionlint .#checks.x86_64-linux.unit-tests .#checks.x86_64-linux.configuration-tests --no-link` and record results.
- [ ] T012 Update `.specify/memory/current-system.md` through the mandatory `speckit.system-memory.sync` hook to describe Tack pin ownership, update commands, token handling, and the accepted release warning.
- [ ] T013 Run `.specify/scripts/bash/validate-project.sh` and review the final feature artifacts against the implemented paths.

## Dependencies

- T001 and T002 establish the safe conversion baseline.
- T003 and T004 create the Tack-backed flake; T005-T007 depend on them.
- T008-T010 depend on T003 and T004.
- T011-T013 depend on all implementation tasks.

## Implementation Strategy

1. Capture the current lock and compare Tack's resolved direct pins before replacing the native lock.
2. Wire and evaluate the Tack-backed flake, then validate operator commands and both host builds.
3. Replace the updater workflow, keeping token access in the update step and testing the PR branch logic statically.
4. Reconcile canonical system memory, run the repository checks, and converge before review.
