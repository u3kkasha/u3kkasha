# Feature Specification: Trusted Pull Request Cache Writes

**Feature Branch**: `029-trusted-pr-cachix`

**Created**: 2026-12-20

**Status**: Implemented

**Input**: User request to allow pull requests opened by the repository owner or its GitHub Action to publish Cachix results while keeping external pull requests read-only.

## User Scenarios & Testing

### User Story 1 - Reuse Builds From Trusted Pull Requests (Priority: P1)

As the repository owner, I want builds from my own pull requests and the automated Tack update pull request to publish to Cachix so subsequent CI runs can reuse those results.

**Why this priority**: Trusted updates can otherwise require the same expensive Nix builds again before merge.

**Independent Test**: Inspect the verification workflow's conditions and confirm trusted pull request authors use the publishing Cachix action while external authors use read-only mode.

**Acceptance Scenarios**:

1. **Given** a pull request authored by the repository owner, **When** Verification runs, **Then** its build jobs receive the Cachix write token.
2. **Given** a pull request authored by `github-actions[bot]`, **When** Verification runs, **Then** its build jobs receive the Cachix write token.
3. **Given** a pull request authored by any other account, **When** Verification runs, **Then** its jobs use read-only Cachix access and do not receive the write token.

### Edge Cases

- A trusted pull request author may trigger a workflow run through a later commit; trust is based on the pull request author, not the actor who caused that run.
- A repository-owned bot PR is identified by the exact GitHub Actions bot login because GitHub reports its author association as `CONTRIBUTOR`.

## Requirements

### Functional Requirements

- **FR-001**: Verification MUST enable Cachix publishing for pull requests whose author association is `OWNER`.
- **FR-002**: Verification MUST enable Cachix publishing for pull requests authored by `github-actions[bot]`.
- **FR-003**: Verification MUST keep all other pull requests in read-only Cachix mode and MUST NOT pass them the write token.
- **FR-004**: Pushes to `main` and manually dispatched Verification runs MUST retain their existing Cachix publishing behavior.

## Success Criteria

### Measurable Outcomes

- **SC-001**: The workflow selects exactly one Cachix mode for each job and event: publishing for owner-authored and Actions-bot-authored PRs, read-only for all other PRs, and publishing for existing non-PR triggers.
- **SC-002**: Workflow lint passes after the condition changes.

## Assumptions

- GitHub's pull request author association `OWNER` is the repository-owner trust signal.
- Automated PRs created with the repository `GITHUB_TOKEN` use the `github-actions[bot]` account.
- Trusted pull request code is allowed to use the repository Cachix write secret, as explicitly requested.
- Fork pull requests do not receive repository secrets under GitHub's `pull_request` policy, even if their branch changes the workflow file.
