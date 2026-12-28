---
description: "Nix configuration implementation tasks"
---

# Tasks: WSL Keyring Session Integration

**Input**: `spec.md` and `plan.md` from `specs/030-wsl-keyring-session/`

## Phase 1: Guardrails and Baseline

**Purpose**: Preserve the observed failure and define a VM check for the WSL-only session
environment.

- [x] T001 Record the SecretSpec failure before unlocking and successful write/readback
      after unlocking in the implementation evidence for `specs/030-wsl-keyring-session/`.
- [x] T002 Add a WSL mock VM assertion in `tests/vm-wsl-mock.nix` that launches managed
      Bash and Nushell with synthetic display variables and verifies them in the user
      manager environment.

**Checkpoint**: The test can distinguish startup with and without display variables and
proves the expected import fails before the implementation.

## Phase 2: User Story 1 - Unlock and use the WSL keyring (Priority: P1)

**Goal**: Publish WSLg display variables to user D-Bus so GNOME Keyring prompts can reach
the active WSLg session.

**Independent Test**: In the WSL mock VM, both managed shells publish the supplied display
variables and Nushell starts successfully when they are absent.

- [x] T003 [US1] Add WSL-only Bash and Nushell startup hooks that import `DISPLAY`,
      `WAYLAND_DISPLAY`, and `XAUTHORITY` with `dbus-update-activation-environment
--systemd` in `modules/home/wsl.nix`.
- [x] T004 [US1] Run `nix build .#vm-test-wsl-mock` and verify the user-manager environment
      assertions added in `tests/vm-wsl-mock.nix`.
- [x] T005 [US1] Run a SecretSpec temporary-value write/readback/delete check on the live
      WSL keyring after unlocking the persistent default collection.

**Checkpoint**: WSL session display context is available to keyring prompts; password
entry remains explicit.

## Final Phase: Cross-Target Verification and Memory

- [x] T006 Run `nix build .#checks.x86_64-linux.formatting
.#checks.x86_64-linux.configuration-tests --no-link` and
      `nix build .#nixos-build .#nixos-wsl-build --no-link`.
- [x] T007 Reconcile `.specify/memory/current-system.md` through the mandatory
      `speckit.system-memory.sync` hook after implementation evidence exists.
- [x] T008 Run `.specify/scripts/bash/validate-project.sh` and confirm every requirement,
      invariant, and acceptance scenario has a completed task.

## Dependencies and Execution

- T001 is complete; T002 should fail before T003 and pass afterward.
- T002 precedes T003; T003 precedes T004 and T005.
- T006 follows implementation and the focused VM check.
- T007 follows implementation evidence; T008 follows memory reconciliation.
- T002 and T003 touch different files but T003 depends on the failing assertion from T002.

## Completion Rules

- All FRs, invariants, and acceptance scenarios map to T002-T006.
- Every completed task is marked `[X]`.
- No placeholder or sample task remains.
- `$speckit-analyze` reports no unresolved critical inconsistency before implementation.
- `$speckit-converge` reports no remaining implementation gap before review.
