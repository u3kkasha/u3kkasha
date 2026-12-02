# Tasks: Agent Host Context

## Phase 1: User Story 1 - Agents know their configured host

- [x] T001 [US1] Move shared agent instructions into a Nix string module and interpolate target host details in `modules/home/agent-instructions.nix`.
- [x] T002 [US1] Remove old Markdown context references and route Codex and OpenCode to the shared generated context in `modules/home/codex.nix` and `modules/home/opencode.nix`.
- [x] T003 [US1] Remove the obsolete Markdown source `modules/home/agent-instructions.md`.
- [x] T004 [US1] Update architecture documentation to describe Nix-generated host-specific agent context in `.specify/memory/current-system.md`.
- [x] T005 [US1] Format changed Nix sources and evaluate both host contexts to confirm host and environment values.
- [x] T006 [US1] Reconcile the implemented agent context behavior in `.specify/memory/current-system.md` and run `.specify/scripts/bash/validate-project.sh`.
