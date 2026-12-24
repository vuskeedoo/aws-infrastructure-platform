# Review a change

Only @vuskeedoo opens pull requests here. GitHub prevents authors from approving their own changes. The owner checks the diff and merges after the required CI checks pass.

1. Use a focused branch with conventional commits such as `feat: add a scoped reader` or `fix: reject duplicate accounts`.
2. Add a failing case and run `python tools/check.py`. Include the test and the relevant rendered diff with the pull request.
3. Review access, projected cost, rollback and affected environments. Keep real exports, Terraform state files, credentials and customer information out of git.
4. CI uses independent jobs and one required result per PR. Pin actions to reviewed commits. Semantic tags run the suite again before release.

## Security

Gitleaks checks credentials. Trivy scans IaC against its bundled rules. High and critical findings fail the check. A temporary exception in [the register](config/exceptions.yaml) needs a rule `id`, exact `file`, `reason`, `owner` and `expires` date. Expired exceptions fail even after the finding disappears. Review changes to the register and workflows independently.

## Versioning and migration

Breaking interfaces use a major version. Additive inputs use a minor version. Compatible fixes use a patch. Change the log, provider locks, tests and examples together. Compare resource addresses before refactoring. Write `moved` blocks for renames. Review the saved plan privately before applying.

## What a passing run means

Level 2 tests exercise rendered configuration, provider-mocked plans and Python fixtures. Live IAM decisions, add-on compatibility, failover time and actual savings require separate trials in a disposable account with budgets and a cleanup plan.
