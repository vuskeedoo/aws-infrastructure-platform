# Grafana dashboards

Use **Dashboards → Import** and select a JSON file. Bind the data source variable and verify the time window covers recent events. Dashboard queries need a live source. The repository checks panel structure against synthetic inputs.

| Dashboard | Data source | Useful first check |
|---|---|---|
| [EKS workload health](platform-eks.json) | CloudWatch with enhanced Container Insights and Logs Insights | Compare working set and CPU with pod limits, then inspect pod logs and recorded events |
| [RDS and Aurora](platform-db.json) | CloudWatch with AWS/RDS | Compare connections, CPU and free memory to query performance and replica lag |
| [Scaling and capacity](platform-capacity.json) | Prometheus | Compare requested and consumed CPU with autoscaler decisions |

Select a **DB instance** identifier for the database dashboard. Serverless and Aurora-only panels have no value on conventional RDS. Select the monitored namespace for EKS. Metrics Server supplies Kubernetes resource metrics separately from historical monitoring.

To opt into Prometheus, set `extended_monitoring: true` for the environment. Verify kube-state-metrics node labels, Karpenter and KEDA scrape targets, ServiceMonitor selection and metric names for the installed releases. Limit Grafana to private connectivity and use SSO before sharing access. Configure ingestion and retention budgets. See the [troubleshooting guide](../docs/operations.md).
