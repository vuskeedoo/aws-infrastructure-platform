# Change the toolchain

| Component | Version source |
|---|---|
| Terraform CLI, TFLint, terraform-docs, actionlint, Gitleaks, Trivy and any manifest tools | [versions.json](versions.json) |
| Ruff, pytest, pre-commit, yamllint, ShellCheck, Boto3 | [requirements-dev.txt](../requirements-dev.txt) |
| Python | [.python-version](../.python-version) |
| GitHub Actions | Commit IDs in [.github/workflows](../.github/workflows) |
| Official providers | Each Terraform rootâ€™s `versions.tf` and `.terraform.lock.hcl` |

To upgrade a binary update the release version and both SHA-256 values from its publisher. Check URL patterns when packaging changes. Run `python tools/install.py TOOL_NAME`. The installer rejects an incorrect digest. Update providers consistently, run `terraform init -backend=false -upgrade` followed by `terraform providers lock -platform=linux_amd64 -platform=windows_amd64` in affected roots, review and commit the regenerated lock files. Rerun local checks before merging.
