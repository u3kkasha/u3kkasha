# Implementation Plan: Agent Host Context

## Summary

Replace the standalone Markdown instruction source with a Home Manager Nix module that builds one shared context string. Interpolate `internal.hostName` and `internal.wsl.enable`, then assign its generated file to Codex and OpenCode.

## Technical Context

- NixOS and Home Manager modules; supported hosts are `nixos` and `nixos-wsl`.
- Reuse the existing `internal.hostName` and `internal.wsl.enable` options.
- No persistent state, security boundary, package, or host support changes.

## Verification

- Run formatting for changed Nix files.
- Evaluate the generated context for both host configurations and verify the expected host and environment text.

## Risks

- Standalone Home Manager configurations still require an explicit `internal.hostName`; this is existing behavior and remains intentional.
