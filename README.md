# AWS Infrastructure Platform

Built reusable [Terraform modules](modules) for private Kubernetes clusters, networking, and databases across [development, staging, and production](environments).

**Tools** · Terraform · Amazon EKS · Amazon RDS · Karpenter · KEDA · GitHub Actions · Grafana

## Project Highlights

- Configured the [production orders API](environments/prod/settings.yaml) to run at least two replicas on On-Demand instances.
- Set KEDA to scale [background workers](gitops/overlays/prod/resources.yaml) from 0 to 40 replicas based on the number of messages in Amazon SQS.
- Built [Grafana dashboards](dashboards) to track cluster capacity, workload health, and database performance.

## AWS Cost Auditing

The [sample audit](reports/audit.md) uses simulated data to evaluate running fewer workers after hours and resizing a database replica. It ranks proposed changes by risk, effort, and estimated savings.

## Resources

[Architecture](docs/architecture.md) · [Deployment guide](docs/delivery.md) · [Operations runbook](docs/operations.md) · [AWS Organizations](https://github.com/vuskeedoo/aws-organizations-examples)

<details>
<summary>Run local checks</summary>

Deployments are disabled by default. On Linux or Windows x86-64, activate a Python 3.12 virtual environment outside the repository. The checks use mock providers and require no AWS credentials.

```sh
python -m pip install -r requirements-dev.txt -r quality/requirements.txt -r apps/requirements.txt
python tools/install.py
pre-commit install
pre-commit run --all-files --hook-stage manual
python tools/check.py
```

The [source checks](.github/workflows/pre-commit.yml) run alongside the verification matrix in CI and before releases. The manual command runs the same checks and may reformat files. Review the diff before staging. Commits also run the fast checks and staged Gitleaks scan.

To update the rules, import the [ci-lint export](https://github.com/vuskeedoo/cicd-pipelines/tree/f5c515d00d96e450556d45447ac31b72c67f6b2d#reuse-in-another-repository) as a unit.

[Tool versions](tools/versions.md) · [CI checks](.github/workflows/verify.yml) · [Contributing](CONTRIBUTING.md) · [Karpenter policy attribution](modules/karpenter/iam/NOTICE.md)

</details>
