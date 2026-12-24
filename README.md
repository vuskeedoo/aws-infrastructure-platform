# AWS infrastructure platform

[![Pipeline](https://github.com/vuskeedoo/aws-infrastructure-platform/actions/workflows/pipeline.yml/badge.svg)](https://github.com/vuskeedoo/aws-infrastructure-platform/actions/workflows/pipeline.yml)

**Which capacity can we remove without putting customer traffic at risk?** A small orders service makes the decision concrete. The API keeps a production floor, retryable jobs can use Spot, and the dev database can pause when idle.

[Cost review](reports/audit.md) · [Architecture and trade-offs](docs/architecture.md) · [Deployment routes](docs/delivery.md) · [Grafana dashboards](dashboards) · [AWS organization](https://github.com/vuskeedoo/aws-organizations-examples)

## Follow one request

```mermaid
flowchart LR
  A["API traffic"] --> B["Orders API"]
  Q["SQS queue"] --> W["Retryable worker"]
  B --> H["HPA or KEDA"]
  W --> K["KEDA"]
  H --> P["Pending pods"]
  K --> P
  P --> N["Karpenter"]
  N --> O["On-Demand"]
  N --> S["Spot with fallback"]
  B -. telemetry .-> G["CloudWatch and Grafana"]
  W -. telemetry .-> G
```

The two [Python workloads](apps) demonstrate scaling independently. The database examples are independent infrastructure, so the demo can be reviewed without traffic, credentials or a running cluster.

## Compare the environments

| Setting | [dev](environments/dev/settings.yaml) | [stage](environments/stage/settings.yaml) | [prod](environments/prod/settings.yaml) |
|---|---|---|---|
| API floor, daytime / off-hours | 2 / 0 | 2 / 1 | 2 / 2 |
| Compute | Spot preferred | Spot preferred | On-Demand API, flexible worker |
| Database | Aurora Serverless v2 | RDS with standby | Aurora writer and reader |
| Egress | Single NAT | Single NAT | NAT per zone |
| Deployment after activation | Automatic | Approval | Approval |

Edit each environment’s `settings.yaml`, run `python tools/render.py` and review the generated [GitOps overlays](gitops/overlays). All deployments are **disabled by default**. CI tests plans against mocked providers.

## Inspect the Terraform

| Decision | Source |
|---|---|
| Build a VPC or supply existing private subnets | [VPC](modules/vpc) · [Existing VPC example](examples/existing-vpc) |
| Control cluster access and baseline compute | [EKS](modules/eks) · [Managed node groups](modules/node-group) |
| Choose eligible hardware, capacity and disruption limits | [Karpenter](modules/karpenter) · [NodePools](gitops/overlays/prod/resources.yaml) |
| Select a deployment topology | [Database interface](modules/database) · [RDS](modules/rds) · [Aurora](modules/aurora) · [Proxy](modules/rds-proxy) |
| Investigate a performance regression | [EKS observability](modules/observability) · [Database alarms](modules/database-monitoring) · [Runbook](docs/operations.md) |
| Attribute costs | [Tagging](modules/tags) · [Input data](fixtures/usage.json) · [Python analysis](tools/audit.py) |

The Terraform modules are local. Dependencies are official HashiCorp AWS and Helm providers. The cluster uses pinned upstream software charts. [Karpenter policy attribution](modules/karpenter/iam/NOTICE.md) documents the AWS reference.

## Try the cost model

```sh
python tools/audit.py
```

Compare `out/audit.md` with [the committed report](reports/audit.md). The report uses synthetic inputs and excludes overlapping candidates. Change a database’s minimum free memory to 10% and rerun it to see the proposed resize move to a hold.

## Run the checks

Use Python 3.12 in a virtual environment on Linux or Windows x86-64. Initial setup needs internet access for pinned dependencies. The checks use no AWS credentials.

```sh
python -m pip install -r requirements-dev.txt
python tools/install.py
pre-commit install
python tools/check.py
```

Pre-commit checks formatting, workflow syntax and staged secrets. Use `python tools/check.py terraform` for provider-mocked plans or `python tools/check.py tests` for Python tests and the synthetic report. Regenerate module reference tables with `python tools/check.py update-docs`.

[Tool versions](tools/versions.md) · [Checks](.github/workflows/verify.yml) · [Contributing](CONTRIBUTING.md)
