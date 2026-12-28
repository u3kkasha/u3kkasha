# Feature Specification: WSL Keyring Session Integration

**Feature Directory**: `030-wsl-keyring-session`

**Created**: 2026-12-28

**Status**: Draft

**Input**: "Fix the WSL system keyring so SecretSpec can write secrets reliably."

## Intent and Scope

### Problem

The WSL user shell receives WSLg display variables, but the systemd user manager and
D-Bus activation environment do not. When GNOME Keyring needs to create or unlock its
persistent default collection, its prompt service cannot reliably reach the WSLg display.
SecretSpec then fails to write a secret until the collection has been unlocked by some
other path.

### Desired Outcome

When the configured user starts an interactive WSL shell, the user manager and D-Bus
activation environment receive the available WSLg display variables. GNOME Keyring can
show its unlock or collection-creation prompt, and SecretSpec can store and retrieve a
test secret after the user supplies the keyring password.

### Out of Scope

- Automatically unlocking the keyring or storing its password in system or user
  configuration.
- Changing the keyring password or migrating existing keyring data.
- Changing the bare-metal host's display or keyring behavior.

## Affected Targets

| Target or layer                  | Affected? | Expected observable change                           |
| -------------------------------- | --------- | ---------------------------------------------------- |
| `nixos` host                     | No        | No change                                            |
| `nixos-wsl` host                 | Yes       | WSLg variables reach user D-Bus activation           |
| Shared NixOS modules             | No        | No change                                            |
| Shared Home Manager modules      | Yes       | WSL-only shell startup publishes display environment |
| Developer shell or agent tooling | No        | No change                                            |
| CI, caching, or verification     | Yes       | WSL session integration is checked                   |

## User Scenarios & Testing

### User Story 1 - Unlock and use the WSL keyring (Priority: P1)

As the configured WSL user, I can use SecretSpec with GNOME Keyring after unlocking the
default keyring through its prompt.

**Why this priority**: Secret storage is the reported failure and the main WSL use case.

**Independent Test**: In a fresh WSL user shell, lock the default keyring, run a SecretSpec
write, unlock through the displayed prompt, and verify a subsequent read returns the same
test value.

**Acceptance Scenarios**:

1. **Given** a WSL shell with WSLg display variables and a locked default keyring,
   **When** SecretSpec requests a write, **Then** the keyring unlock or creation prompt can
   appear in WSLg and the write completes after the user supplies the keyring password.
2. **Given** a saved test secret in the unlocked default keyring,
   **When** SecretSpec reads it from the same user session,
   **Then** the returned bytes match the stored test value.

### Edge Cases

- If WSLg display variables are absent, shell startup continues without failing and the
  headless keyring remains usable through non-interactive Secret Service clients.
- The keyring password remains required whenever the persistent default collection is
  locked; the session collection is not treated as persistent storage.

## Requirements

### Functional Requirements

- **FR-001**: WSL interactive Bash and Nushell startup MUST publish available `DISPLAY`,
  `WAYLAND_DISPLAY`, and `XAUTHORITY` values to the systemd user manager and D-Bus
  activation environment.
- **FR-002**: Startup MUST tolerate absent display variables and MUST NOT prevent shell
  startup when environment publication is unavailable.
- **FR-003**: With the persistent default keyring unlocked, SecretSpec MUST be able to
  write and read back a secret through the Secret Service.

### Invariants

- **INV-001**: The environment publication applies only when the WSL Home Manager module is
  enabled; bare-metal shell behavior remains unchanged.
- **INV-002**: Secret values and keyring passwords MUST NOT be added to the Nix store or
  exported as global environment variables.

### Security and State

- **SEC-001**: The change publishes only display-session variables to the current user's
  manager and D-Bus; it does not grant additional privileges or expose credentials.
- **STATE-001**: Existing keyring data and both state versions remain unchanged; users
  continue to unlock their persistent keyring using its existing password.

## Success Criteria

### Measurable Outcomes

- **SC-001**: After a WSL shell starts, every available WSLg display variable is present in
  `systemctl --user show-environment` and D-Bus-activated keyring prompts can use it.
- **SC-002**: A SecretSpec test value can be written and read back after the user unlocks
  the persistent default keyring.
- **SC-003**: The bare-metal host configuration evaluates without receiving the WSL-only
  environment publication.

## Current-System Impact

- **Claims to update**: Architecture description of WSL-specific user behavior and
  verification guidance for GNOME Keyring and SecretSpec sessions.
- **Limitations resolved or introduced**: Resolve the limitation that WSL keyring prompts
  cannot reliably access WSLg display variables; password-based unlock remains manual.

## Assumptions

- The WSL distribution is launched with systemd and the configured user's interactive
  shell receives WSLg variables from WSL.
- SecretSpec uses the system Secret Service provider and the user has an existing or
  creatable GNOME Keyring default collection.
- The user prefers a visible password prompt over automatic keyring unlock.
