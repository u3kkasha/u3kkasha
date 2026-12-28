# Implementation Plan: WSL Keyring Session Integration

**Feature Directory**: `030-wsl-keyring-session` | **Date**: 2026-12-28 | **Spec**:
[spec.md](spec.md)

**Input**: Feature specification from `specs/030-wsl-keyring-session/spec.md`

## Summary

WSL shells receive WSLg display variables, while the systemd user manager and its D-Bus
activation environment do not. Append a WSL-only shell startup hook for Bash and Nushell
that imports only `DISPLAY`, `WAYLAND_DISPLAY`, and `XAUTHORITY` with
`dbus-update-activation-environment --systemd`. This gives D-Bus-activated keyring prompt
services the active display without exporting shell credentials or changing unlock policy.

## Technical Context

**Configuration language**: Nix, Bash, Nushell

**Flake architecture**: `flake-parts`, NixOS, Home Manager

**Affected hosts**: `nixos-wsl`

**Affected layers**: WSL-scoped Home Manager module, WSL mock VM test, current-system
memory

**Inputs/packages/options**: Existing `pkgs.dbus` provides
`dbus-update-activation-environment`; existing GNOME Keyring service and Secret Service
activation remain unchanged.

**State or migration impact**: None; no keyring files, passwords, or state versions are
changed.

**Security impact**: Only display-related variables are imported into the configured
user's manager and D-Bus environment. No secret or credential variables are imported, and
no privilege boundary changes.

**Rollback**: Revert the WSL Home Manager generation or this source change. Existing
keyring data and password remain usable.

**Constraints**: Changes must remain scoped to `internal.wsl.enable`. Shell startup must
continue when display variables are absent or the bus import command fails.

## Constitution Check

| Principle                           | Evidence of compliance                                                                                      | Status |
| ----------------------------------- | ----------------------------------------------------------------------------------------------------------- | ------ |
| Declarative, reproducible ownership | Hook is generated from the WSL Home Manager source and uses the existing Nix package set.                   | PASS   |
| Shared modules and host boundaries  | The behavior is placed in the WSL-only Home Manager module; bare-metal remains unaffected.                  | PASS   |
| State compatibility                 | No state version, persisted keyring data, or migration changes.                                             | PASS   |
| Explicit security boundaries        | Imports three display variables only; no credentials or privileges are added.                               | PASS   |
| Verification follows impact         | WSL mock VM checks user-manager environment; WSL host evaluation/build and format checks cover composition. | PASS   |
| Current-system memory               | WSL keyring session behavior and verification guidance will be reconciled after implementation.             | PASS   |
| Smallest coherent design            | One WSL-only hook extends existing shell startup options; no new daemon or secret storage is introduced.    | PASS   |

## Current and Target Design

### Current

`systems/x86_64-linux/nixos-wsl/wsl.nix` enables GNOME Keyring and libsecret. The locked
NixOS module adds `pam_gnome_keyring` to the `login` PAM service. WSL starts an automatic
login, so the keyring password is not supplied to PAM. In the live session, the shell has
`DISPLAY=:0` and `WAYLAND_DISPLAY=wayland-0`, while `systemctl --user show-environment`
contains neither. The DBus-activated Secret Service can run, but a prompt service lacks
the WSLg display context. A SecretSpec write failed while the persistent collection was
locked, then succeeded and round-tripped after the collection was unlocked.

### Target

When the WSL-only Home Manager module is enabled, both managed interactive shells import
the available WSLg display variables into the current user's systemd and D-Bus activation
environment during startup. The GNOME Keyring prompt can then interact with the WSLg
session. The user still supplies the existing keyring password when the persistent
collection is locked.

### Decision Rationale

Importing only display variables fixes the missing prompt context while respecting the
repository's credential-scoping rule. Importing the entire shell environment could expose
tokens or other credentials to all user services. Adding a user service would not help it
discover WSLg variables that arrive only in the interactive shell. Automatic unlock would
require storing or forwarding the keyring password and is outside the selected security
boundary.

## Repository Touchpoints

```text
modules/home/wsl.nix
tests/vm-wsl-mock.nix
specs/030-wsl-keyring-session/spec.md
specs/030-wsl-keyring-session/plan.md
specs/030-wsl-keyring-session/research.md
specs/030-wsl-keyring-session/quickstart.md
specs/030-wsl-keyring-session/tasks.md
.specify/memory/current-system.md
```

## Verification Matrix

| Requirement/story | Target                | Verification command or observation                                                                                                           | Local/CI |
| ----------------- | --------------------- | --------------------------------------------------------------------------------------------------------------------------------------------- | -------- |
| FR-001 / US1      | WSL mock user shell   | `nix build .#vm-test-wsl-mock`; test synthetic WSLg vars appear in `systemctl --user show-environment` after managed Bash and Nushell startup | Local    |
| FR-002            | WSL mock user shell   | VM test starts Nushell without display variables and confirms the shell exits successfully                                                    | Local    |
| FR-003 / US1      | Live WSL keyring      | `secretspec set` then `secretspec get`, compare a throwaway value after unlocking the default keyring, then delete it                         | Manual   |
| INV-001 / SC-003  | Both host evaluations | `nix build .#checks.x86_64-linux.configuration-tests --no-link` and `nix build .#nixos-build .#nixos-wsl-build --no-link`                     | Local    |

## Delivery and Recovery

1. Add WSL-only startup imports for Bash and Nushell and extend the WSL mock VM test.
2. Run formatting, focused evaluation, the WSL mock VM, and both host builds.
3. On the running WSL host, activate the new generation and verify a locked-keyring prompt
   is visible before doing a SecretSpec write/read round-trip.
4. If shell startup or prompt behavior regresses, roll back to the previous NixOS
   generation; no keyring data migration is needed.

## Current-System Reconciliation

Update the WSL architecture description to record that the WSL Home Manager shell startup
publishes only WSLg display variables to the user manager and D-Bus, and note that a
locked keyring still requires a user-supplied password. Add the focused WSL mock VM
verification behavior.

## Complexity Tracking

| Complexity | Why required | Simpler alternative rejected because |
| ---------- | ------------ | ------------------------------------ |
