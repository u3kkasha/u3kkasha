# Research: Trusted Pull Request Cache Writes

## Decision: Use pull request author identity for cache trust

**Rationale**: The requested policy concerns who opened the pull request. Checking the event actor could allow a later trusted collaborator action to affect an externally authored PR. The repository's automated Tack update PR currently reports `github-actions[bot]` as the author and `CONTRIBUTOR` as its author association, so both author association and exact login are needed.

**Alternatives considered**:

- Trust every same-repository PR: rejected because external collaborators can push branches in some repository configurations and the user asked to exclude external authors.
- Check only `author_association == OWNER`: rejected because the automated PR is reported as `CONTRIBUTOR`.
- Check `github.actor`: rejected because the event actor can differ from the PR author on synchronize or other events.

## Decision: Keep the standard pull request event

**Rationale**: GitHub documents that fork pull requests on `pull_request` receive a read-only `GITHUB_TOKEN` and no repository secrets. The workflow keeps checkout credentials unpersisted and only supplies `CACHIX_AUTH_TOKEN` to the trusted publishing action. A `pull_request_target` build would execute PR code in a context where repository secrets and a privileged token are available.

**Alternatives considered**:

- Use `pull_request_target`: rejected because GitHub warns against building or running untrusted PR code in that elevated context.
- Remove PR cache access: rejected because trusted owner and Actions-bot PRs are intended to publish.

## Decision: Keep two mutually exclusive Cachix modes

**Rationale**: Each existing Nix job already configures either read-only Cachix or publishing Cachix. Complementary conditions preserve the current behavior for non-PR events while preventing the write token from being passed to untrusted PR runs.

**Alternatives considered**:

- Remove Cachix from PR jobs: rejected because read access can still reuse existing artifacts.
- Publish from every PR: rejected because untrusted PR code must not write to the shared cache.
