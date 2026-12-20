# Quickstart: Trusted Pull Request Cache Writes

1. Run `actionlint .github/workflows/verify.yml`.
2. Review both Cachix action pairs and checkout settings in `verify.yml`:
   - Owner-authored PR: publishing condition is true; read-only condition is false.
   - `github-actions[bot]` PR: publishing condition is true; read-only condition is false.
   - Any other PR: publishing condition is false; read-only condition is true.
   - Push or manual dispatch: publishing condition is true; read-only condition is false.
   - Checkout uses `persist-credentials: false`; fork pull requests receive no repository secrets under GitHub's standard pull request policy.
3. Run `bash ./.specify/scripts/bash/validate-project.sh`.
