# Feature Specification: Agent Host Context

**Feature Branch**: `028-agent-host-context`
**Created**: 2026-12-02
**Status**: Complete
**Input**: User request to store agent instructions as Nix strings and inject the current OS and environment at build time.

## User Scenarios & Testing

### User Story 1 - Agents know their configured host (Priority: P1)

Codex and OpenCode receive their shared instructions with the configured NixOS host and whether that host runs under WSL.

**Why this priority**: Host context helps agents give commands and advice that match the active system.

**Independent Test**: Evaluate both supported host configurations and inspect the generated context; each must show its host and correct environment.

**Acceptance Scenarios**:

1. **Given** the `nixos` configuration, **When** Home Manager generates agent context, **Then** it identifies NixOS host `nixos` running bare-metal.
2. **Given** the `nixos-wsl` configuration, **When** Home Manager generates agent context, **Then** it identifies NixOS host `nixos-wsl` running under WSL.
3. **Given** either host, **When** Codex or OpenCode loads its context, **Then** both receive the same shared instructions and host details.

### Edge Cases

- A standalone Home Manager configuration without an explicit host name must retain the existing required-host-name evaluation error.
- Host details must come from evaluated module options, not the machine running the build.

### Functional Requirements

- **FR-001**: The shared agent instruction template MUST be authored as a Nix string.
- **FR-002**: Generated instructions MUST identify NixOS, the configured host name, and whether the host uses WSL.
- **FR-003**: Codex and OpenCode MUST consume the same generated instructions.
- **FR-004**: The generated host details MUST be determined from the target configuration at evaluation/build time.

### Key Entities

- **Agent context**: Shared instructions generated for an agent, including target host metadata.

### Success Criteria

- **SC-001**: Both supported host evaluations produce distinct, correct host and WSL details.
- **SC-002**: Codex and OpenCode reference the same generated context source for each host.

### Assumptions

- The supported operating system is NixOS, as both flake configurations are NixOS systems.
- The existing WSL module option is the authoritative indication that the target is NixOS-WSL.
