# Where the AWS bill can change

**Synthetic 30-day scenario · USD**

One row per resource group. Current and proposed costs include assumed discounts. All amounts are estimates. No resources were modified.

**$19,100.00** monthly baseline · **$7,200.00** monthly opportunity · **$86,400.00** annualized

Shared infrastructure accounts for $1,500.00. An additional $700.00 has no team tag and needs owner verification.

## Account and service baseline

| Account | Service | Scope | Team | Net spend | Terraform |
|---|---|---|---|---:|:---:|
| company-analytics-prod | RDS | analytics-primary | analytics | $3,200.00 | Yes |
| company-infra-shared-services | Network | egress | shared | $1,500.00 | Yes |
| company-platform-dev | EBS | old-volumes | Unknown | $420.00 | No |
| company-platform-dev | EC2 | dev-workers | platform | $2,300.00 | Yes |
| company-platform-prod | EC2 | api-nodes | platform | $7,400.00 | Yes |
| company-platform-prod | RDS | aurora-reader | platform | $4,000.00 | Yes |
| company-platform-stage | ELB | old-lb | Unknown | $280.00 | No |

## Review order

Low-risk changes come first, then smaller efforts and higher savings. Missing ownership blocks implementation. Confirm availability and existing commitments before approval.

| Action | Monthly | Annual | Risk | Effort | Recovery |
|---|---:|---:|---|:---:|---|
| Confirm owner and snapshot detached volumes | $420.00 | $5,040.00 | Low | S | Restore volume from snapshot |
| Verify DNS and requests before retiring the load balancer | $280.00 | $3,360.00 | Low | S | Restore target group and DNS |
| Diversify Spot and consolidate stateless nodes | $3,200.00 | $38,400.00 | Medium | M | Revert NodePool on latency regression |
| Replay peak load before resizing the reader | $1,800.00 | $21,600.00 | Medium | M | Restore class if replica lag rises |
| Contract idle capacity outside office hours | $1,500.00 | $18,000.00 | Medium | S | Disable schedules if workers miss deadlines |
| Retain shared egress pending attribution | $0.00 | $0.00 | Low | L | Keep current routes |
| Hold for more evidence · analytics-primary | $0.00 | $0.00 | High | L | No change |

## How to challenge this estimate

The model requires 28 days of observations. It excludes compute candidates at 40% peak CPU or higher. Database changes also need 40% free memory, connection usage below 40% and replica lag below 100 ms. Check I/O, burst peaks and query latency manually. The cutoffs illustrate triage.

For the worker pool, the modeled change is $2,300 to $800 per month. For the API nodes it is $7,400 to $4,200. The populations are disjoint. Reconcile realized savings against a comparable billing period after each approved change.

[Inputs](../fixtures/usage.json) · [Calculation](../tools/audit.py) · [CSV](findings.csv)
