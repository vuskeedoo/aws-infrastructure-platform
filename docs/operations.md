# Operations and recovery

## A worker is waiting but queue depth is rising

1. Confirm visible and in-flight SQS counts, the age of the oldest message and the dead-letter queue. Compare the queue URL, account, Region and KEDA identity against the selected overlay.
2. Check `kubectl -n platform get scaledobject,hpa,pods`. No requested replicas suggests a scaler or IAM issue. Pending pods suggest insufficient compute or a scheduling constraint.
3. Inspect `kubectl get nodepools,nodeclaims`, then filter [event logs](../dashboards/platform-eks.json) for FailedScheduling, evictions and BackOff. Check architecture, zone offerings, subnet IP availability, consolidation budgets and NodePool limits before adjusting CPU.
4. If Spot is constrained, allow On-Demand fallback on the affected flexible pool. Keep retry-only batch workloads separate. Revert when the backlog clears. Verify successful message completion and cost per job.
5. For OOMKilled, inspect the last termination reason and the application log, then compare memory working set with the limit. A missing Kubernetes Event is possible. Confirm restart count and node pressure separately.

## Grafana

Import the JSON in [dashboards](../dashboards) using a read-only data source. Set Region, cluster, namespace and instance identifier. CloudWatch permissions need metric read access and Logs Insights queries restricted to the intended groups. Confirm an SNS subscription before relying on alarms. The event reader emits selected metadata only. Application code must still redact sensitive fields before printing.

Collect an entire demand cycle. Compare resource requests with sustained and peak use. Tighten only one limit at a time, then compare latency, throttling, failures, queue backlog and spend. The optional extended monitoring stack adds recurring cost. Avoid ingesting the same signals twice.

## Database selection

| Pattern | Use | Constraint |
|---|---|---|
| RDS single instance | Disposable development data | No standby |
| RDS standby | Predictable traffic with failover | Standby does not serve reads |
| RDS Multi-AZ cluster | Readable standbys | Three AZs and an eligible class |
| Aurora provisioned | Steady demand | Put a reader in another zone for fast failover |
| Aurora Serverless v2 | Variable utilization | Per-instance ACU limits and engine compatibility |

Use the [database entry point](../modules/database) with private subnets, named client security groups and a compatible parameter family. Confirm TLS parameters took effect after reboot. Require certificate validation. IAM authentication also needs a matching database user and SQL grants. Scope `rds-db:connect` to a single database resource ID and username. Never give the API the master secret. The optional proxy uses an application secret. A proxy or persistent user connections prevent auto-pause. Storage charges continue while compute is paused.

## Restore drill

1. Record source identifier, engine family, restore window, KMS grants, owner and agreed recovery objectives. Restrict the destination network. Review masking and data-handling requirements before copying any data.
2. Use a new identifier and either `snapshot_id` or `restore_source` on the direct [RDS](../modules/rds) or [Aurora](../modules/aurora) module. The latter selects the latest restorable point. For a historical timestamp specify the chosen restore time in a reviewed copy. Check password management and recovery option compatibility.
3. Validate backup retention, encryption, security groups, TLS, IAM sign-in, schema version, row counts and a controlled read/write transaction. Verify that unauthorized callers are denied. Measure elapsed time and recovered data age.
4. In an isolated HA trial, initiate controlled failover. Check reconnects, endpoint resolution, reader lag and rollback. Keep original resources intact through acceptance. Remove the test copy only after approval.
5. If checks fail, keep clients on the source, isolate the restored copy and retain logs. Record actual recovery measurements before making reliability claims.

The example defaults to seven days of backups outside prod and 35 days in prod. Prod requires deletion protection and a final snapshot. Check snapshot name uniqueness before retirement.

[AWS Multi-AZ configurations](https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/Concepts.MultiAZ.html) · [Aurora auto-pause](https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/aurora-serverless-v2-auto-pause.html)
