# Implementation Plan: Trusted Pull Request Cache Writes

**Branch**: `029-trusted-pr-cachix` | **Date**: 2026-12-20 | **Spec**: [spec.md](spec.md)

## Summary

Allow Cachix publishing in the Verification workflow for pull requests authored by the repository owner or `github-actions[bot]`. Keep the standard `pull_request` event so fork PRs receive GitHub's read-only token and no repository secrets. Pass the Cachix write token only to the trusted publishing action; other PRs use read-only mode.

## Technical Context

**Language/Version**: GitHub Actions YAML
**Primary Dependencies**: GitHub Actions contexts and Cachix action
**Storage**: Cachix binary cache
**Testing**: Actionlint plus review of mutually exclusive event conditions
**Target Platform**: GitHub-hosted Ubuntu runners
**Project Type**: CI workflow configuration
**Constraints**: Do not pass `CACHIX_AUTH_TOKEN` to fork pull requests; preserve push and manual-run publishing behavior; keep checkout credentials unpersisted.
**Scale/Scope**: Two existing cache setup blocks in `.github/workflows/verify.yml` and current-system cache policy documentation.

## Constitution Check

- **Declarative, Reproducible Ownership**: Pass; the existing workflow owns the cache mode selection.
- **Security Boundaries Are Explicit**: Pass when only owner-associated and exact Actions-bot-authored PRs get the write action and fork PRs have no write secret; checkout credentials are not persisted.
- **Verification Follows Impact**: Run Actionlint and the Spec Kit project validator.
- **Current-System Memory Is Canonical**: Update the pull request cache policy in `current-system.md`.
- **Prefer the Smallest Coherent Design**: Pass; use one shared trust expression in each existing read/publish action pair without adding new infrastructure.

## Project Structure

```text
.github/workflows/verify.yml
.specify/memory/current-system.md
specs/029-trusted-pr-cachix/
```

**Structure Decision**: Update the existing verification workflow and its canonical operational documentation; preserve design history in this feature directory.

## Research Summary

- GitHub API inspection of PR #44 showed the Actions-created update PR has user login `github-actions[bot]` and author association `CONTRIBUTOR`, so author association alone does not identify the automation.
- GitHub documents that `pull_request` workflows from forks receive a read-only `GITHUB_TOKEN` and no repository secrets. Keep this event for the verification workflow to avoid running PR code in the elevated `pull_request_target` context.
- Use `github.event.pull_request.author_association == 'OWNER'` OR `github.event.pull_request.user.login == 'github-actions[bot]'` as the trust predicate.
- Checkout credentials remain unpersisted. The Cachix secret is passed only to the trusted publishing action; other PRs use the read-only action.
- Publish condition is the trust predicate for `pull_request` events and true for all non-PR events. Read-only condition is the complement for pull requests.

## Current-System Impact

Update the caching policy statement to say that owner-authored and Actions-bot-authored pull requests publish, while all other pull requests consume the public cache read-only. Checkout credentials remain unpersisted. Existing main-branch pushes and manual Verification runs continue publishing.
