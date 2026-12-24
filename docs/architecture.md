# Why the platform is split this way

## Four state boundaries

An environment has four separately initialized roots, applied in this order. Each writes its own versioned S3 state under the account and Region. Each root is usable independently when its inputs exist.

| Root | Owns | Interface to the next step |
|---|---|---|
| [Networking](../environments/dev/networking) | Subnets, routes, egress and flow logs | SSM parameter with VPC and subnet IDs |
| [EKS](../environments/dev/eks) | Control plane, access, system nodes, SQS, workload identities and logging | SSM parameter with cluster security group and alert topic |
| [Database](../environments/dev/database) | TLS policy, database, backups and alarms | Application endpoint |
| [Add-ons](../environments/dev/addons) | Karpenter, KEDA, Argo CD, Rollouts and optional Prometheus | In-cluster controllers |

Keys separate state lifecycles. Use bucket and key policies to isolate readers. Separate administrative trust boundaries require separate roles. SSM parameters contain only the values needed by a consumer. The governance state is never a dependency.

## Network

Use one non-overlapping /16 per environment. Each zone gets a distinct /20 per tier. Edge subnets route to an internet gateway. Application subnets use NAT. Database subnets have no default route. NAT per zone avoids a shared zonal failure in prod. Compare endpoint hours with avoided NAT bytes before enabling extra endpoints. A NAT-free cluster also needs access to ECR, S3, EC2, EKS Auth, STS, logging and all application dependencies, including mirrored public charts and images.

The Kubernetes API is private by default. Run Helm and kubectl from a connected network. An operator can use a VPN or an approved Systems Manager session to an internal host. The [EKS module](../modules/eks) supports explicitly restricted public CIDRs alongside private access. Leave that list empty for prod. Never remove the working admin access entry before verifying its replacement.

## Who can change capacity?

| Owner | Scope |
|---|---|
| Terraform | Fixed node groups, limits, instance choices and a reserved system group |
| Scheduled ASG actions | Desired count for groups with named cron windows |
| Cluster Autoscaler, if installed | Desired count for groups with `external_scaler` |
| HPA | CPU and memory for the always-on API |
| KEDA | Cron plus CPU and memory for scheduled APIs, SQS depth for workers |
| Karpenter | Nodes for unschedulable pods, replacement and consolidation |

The controller stays on the On-Demand system group. Its nodes and the EKS control plane remain billable overnight. The dev API intentionally becomes unavailable after hours. The worker can wake for a message at any time. Give a deployment **one** owner of its replica count. Scheduled group changes can bypass normal draining, so use them for interruptible pools only. Switching from fixed to scheduled ownership changes the Terraform resource address. Review the state move before applying.

A node group can have two explicit changes to its desired count. Add this under `managed_node_groups` in one environment.

```yaml
build:
  min_size: 0
  max_size: 6
  desired_size: 0
  instance_types: [m6i.large, m6a.large]
  capacity_type: SPOT
  labels:
    workload: build
  schedules:
    open:
      cron: "0 7 * * 1-5"
      timezone: America/Los_Angeles
      desired: 3
    close:
      cron: "0 19 * * 1-5"
      timezone: America/Los_Angeles
      desired: 0
```

## Spot and interruption handling

Each pool exposes `spot`, `fallback`, instance categories, architectures, weight, resource limits and disruption settings. The general pool accepts On-Demand when Spot is unavailable. Batch jobs may wait for Spot. Critical capacity stays On-Demand. Pool limits can briefly overshoot. Observe actual hours by capacity type before forecasting savings. EventBridge forwards warnings to the controller queue. Voluntary disruption budgets cannot prevent EC2 reclaiming an instance. The worker acknowledges only completed jobs. Use durable idempotency keys before external side effects.

## Adoption

Start with [existing subnets](../examples/existing-vpc) and a current inventory. Resolve conflicts with existing add-ons, log groups, RBAC and IAM roles before importing resources. Select tested releases from the EKS add-on compatibility matrix in each Region. Verify AMI availability and SCP dependencies. Move one stateless workload first, then compare errors and latency. Keep the prior managed capacity until rollback has been exercised.

[AWS EKS guidance](https://docs.aws.amazon.com/eks/latest/best-practices/karpenter.html) · [NodePool semantics](https://karpenter.sh/docs/concepts/nodepools/) · [KEDA schedules](https://keda.sh/docs/latest/scalers/cron/)
