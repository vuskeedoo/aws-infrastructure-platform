# Change the toolchain

| Component | Version source |
|---|---|
| Terraform CLI, TFLint, terraform-docs, actionlint, Gitleaks, Trivy and any manifest tools | [versions.json](versions.json) |
| Ruff, pytest, pre-commit, yamllint, ShellCheck, Boto3 | [requirements-dev.txt](../requirements-dev.txt) |
| Python | [.python-version](../.python-version) |
| GitHub Actions | Commit IDs in [.github/workflows](../.github/workflows) |
| Official providers | [providers.json](providers.json) and generated version constraints and provider locks |

To upgrade a binary update the release version and both SHA-256 values from its publisher. Check URL patterns when packaging changes. Run `python tools/install.py TOOL_NAME`. The installer rejects an incorrect digest.

## Provider updates

The AWS provider is shared across roots. A partial version bump can leave examples pinned to incompatible releases. The repository owner opens pull requests for GitHub Actions and Python updates. Scheduled Dependabot version PRs are disabled. The monthly provider workflow queries the official registry and writes a report without modifying the default branch.

1. Run `python tools/providers.py --report` and review the upstream release notes.
2. Edit [providers.json](providers.json) once. Run `python tools/providers.py --sync`. This asks Terraform for signed Linux and Windows checksums, then updates all matching roots.
3. Run `python tools/check.py update-docs` and `python tools/check.py`. Commit the provider requirements, locks and generated documentation together. CI rejects stale version pins.
