# Data Model: Trusted Pull Request Cache Writes

## Pull Request Event

- `author_association`: GitHub relationship of the pull request author to the repository; `OWNER` grants trusted publishing.
- `user.login`: Pull request author login; exact `github-actions[bot]` grants trusted publishing for automated Tack PRs.
- `event_name`: Non-PR events preserve existing publishing behavior; PR events are evaluated against the trust predicate.

No persistent application data is introduced.
