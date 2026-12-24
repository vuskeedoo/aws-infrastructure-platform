# Promote a reviewed revision

The [pipeline](../.github/workflows/pipeline.yml) is the single entry point. Validation runs on PRs, pushes to main and manual runs. It uses hosted runners with read-only repository access. PRs have no AWS credentials and cannot reach deployment jobs.

| Trigger on main | After required checks pass and deployment is enabled |
|---|---|
| Push or manual `full` | dev automatically → approve stage → approve prod |
| Manual `stage` | Approve stage only |
| Manual `prod` | Approve prod only |
| Manual `stage-prod` | Approve stage → approve prod |

Direct entry selects the destination. Each selected destination uses the same [environment-bound job](../.github/workflows/deploy.yml). A failed or rejected earlier step blocks forward promotion. A separate, approved manual run can promote a known-good revision. Verify its infrastructure and API compatibility before skipping a tier.

## Commissioning checklist for a sandbox

Live delivery is off. The controls below require a dedicated private deployment environment. A public fork must provision its own rules. Never connect a persistent personal runner to untrusted contributions.

1. Create environments named `dev`, `stage` and `prod`. Allow the main branch only. Require a reviewer for stage and prod. Use a separate release approver when staffing allows. Protect changes to actions, deployment branches and configuration.
2. Provision the state bucket with versioning, public access blocked and a key policy scoped to its account. Provision an encrypted flow log destination and an SNS customer key allowing alarm publication. Create a private ECR repository with image scanning. Verify budget controls, quotas and tested component versions first.
3. Establish GitHub OIDC trust per environment. Restrict the audience to `sts.amazonaws.com` and the [exact subject](https://docs.github.com/en/actions/reference/security/oidc) for this repository and environment. Verify whether IDs are embedded. [Terraform example](https://github.com/vuskeedoo/aws-organizations-examples/tree/main/modules/github-oidc). Limit state access by prefix and review role creation and PassRole boundaries.
4. Set the following GitHub environment variables. Keep credentials out of configuration.

| Variable | Value |
|---|---|
| `AWS_ACCOUNT_ID`, `AWS_REGION` | Approved target matching the private settings file |
| `AWS_ROLE_ARN` | OIDC delivery role |
| `STATE_BUCKET`, `STATE_KMS_ARN` | State storage and encryption key |
| `FLOW_LOG_BUCKET_ARN`, `SNS_KEY_ARN` | Destinations and encryption |
| `EKS_ADMIN_ARN` | Bootstrap role with verified cluster access |
| `ECR_REPO` | Fully qualified repository, without tag or digest |

5. In a controlled copy replace sample account IDs and Regions. The script rejects sample IDs. Update chart versions, EKS and AMI compatibility, subnet ranges, trusted ARNs, endpoint connectivity and Argo CD repository URLs. Run `python tools/render.py` and confirm the exact diff. Keep real organization configuration private.
6. Restrict an ephemeral Linux x64 runner labeled `private-eks` to the reviewed deployment workflow. It needs private EKS routing, Docker, AWS CLI, kubectl, Git and an isolated filesystem. Scope the admin entry to bootstrap and grant the deployment role the access it needs before Helm runs. Verify Pod Identity, egress, ECR access and the SQS consumer first. Use a fresh runner for every environment.
7. Only after testing the prerequisites in isolation, set the repository variable `ENABLE_AWS_DEPLOY` to `true`. The next main push starts the full chain. Setting it back to false prevents new promotions. Cancel running jobs separately.

## Release behavior

[The deployment script](../tools/deploy.sh) builds the same Git revision in each target, scans the image and publishes to that account’s ECR. Terraform validates the target account, uses S3 lockfiles, saves a plan per root and stops on deletes or replacements. It applies non-destructive plans after the environment gate. Different environments can produce different image digests if an upstream base image changes. A regulated release should replicate a single pre-approved digest.

The deployment job writes the resolved digest into the target overlay and advances only `deploy/<environment>`. Argo CD tracks that branch. The job waits for the application to report the promoted revision, synced state and health. The API uses a 20% then 50% canary with timed pauses. With replica-based canaries, traffic weights are approximate. Readiness and health checks are the default gates. Use a traffic router and an analysis provider for request-level control.

If a canary fails, abort it and restore the previous approved digest in the affected deployment branch. Revert the source through review before the next promotion. For infrastructure, compare plans against current state. Never roll a state file back to undo a live database migration. On partial failure, inspect the last successful stack before retrying.

[Argo CD synchronization](https://argo-cd.readthedocs.io/en/stable/user-guide/auto_sync/) · [Argo Rollouts canaries](https://argo-rollouts.readthedocs.io/en/stable/features/canary/) · [S3 state locking](https://developer.hashicorp.com/terraform/language/backend/s3)
