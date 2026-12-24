"""Render intentionally explicit, reviewable GitOps files from environment settings."""

import argparse
import re
from pathlib import Path
from zoneinfo import ZoneInfo

import yaml

ENV = ("dev", "stage", "prod")


def manifest(api, kind, name, **fields):
    """Build the metadata and fields for a Kubernetes resource."""
    meta = {"name": name}
    if kind not in {
        "Namespace",
        "ClusterRole",
        "ClusterRoleBinding",
        "EC2NodeClass",
        "NodePool",
    }:
        meta["namespace"] = "platform"
    return {"apiVersion": api, "kind": kind, "metadata": meta, **fields}


def load(env):
    """Load and validate settings for one environment."""
    cfg = yaml.safe_load(
        Path("environments", env, "settings.yaml").read_text(encoding="utf-8")
    )
    validate(cfg, env)
    return cfg


def validate(c, env):
    """Check the environment identity, scaling bounds and node policy."""
    if env not in ENV or env != c["environment"] or c["tags"]["Environment"] != env:
        raise ValueError("Environment mismatch")
    s = c["scaling"]
    ZoneInfo(s["timezone"])
    api = s["api"]
    if not 0 <= api["minimum"] <= api["daytime"] <= api["maximum"]:
        raise ValueError("Scaling bounds")
    if env == "prod" and api["minimum"] < 2:
        raise ValueError("Production floor")
    if api["minimum"] == 0 and not s["scheduled"]:
        raise ValueError("CPU cannot wake from zero")
    if s["scheduled"] and (
        s["start"] == s["end"] or any(len(s[k].split()) != 5 for k in ("start", "end"))
    ):
        raise ValueError("Invalid scaling window")
    if (
        not re.fullmatch("al2023@v[0-9]{8}", c["karpenter"]["ami"])
        or not c["karpenter"]["encrypted"]
    ):
        raise ValueError("Pin and encrypt worker images")
    for name, p in s["pools"].items():
        if p["max_cpu"] < 1 or (name == "critical" and p["spot"]):
            raise ValueError("Invalid compute policy")
    if s["worker"]["maximum"] < 1 or s["worker"]["minimum"] > s["worker"]["maximum"]:
        raise ValueError("Worker bounds")
    if (
        not set(
            yaml.safe_load(
                Path("config/tags/defaults.yaml").read_text(encoding="utf-8")
            )["required_tags"]
        )
        <= c["tags"].keys()
    ):
        raise ValueError("Incomplete tags")


def base():
    """Yield the resources shared across all environments."""
    m = manifest
    ns = m("v1", "Namespace", "platform")
    ns["metadata"]["labels"] = {"pod-security.kubernetes.io/enforce": "restricted"}
    yield ns
    for sa in ("api", "worker", "events"):
        yield m("v1", "ServiceAccount", sa, automountServiceAccountToken=sa == "events")
    yield m(
        "rbac.authorization.k8s.io/v1",
        "ClusterRole",
        "platform-event-reader",
        rules=[
            {"apiGroups": [""], "resources": ["events"], "verbs": ["list", "watch"]}
        ],
    )
    yield m(
        "rbac.authorization.k8s.io/v1",
        "ClusterRoleBinding",
        "platform-event-reader",
        roleRef={
            "apiGroup": "rbac.authorization.k8s.io",
            "kind": "ClusterRole",
            "name": "platform-event-reader",
        },
        subjects=[
            {"kind": "ServiceAccount", "name": "events", "namespace": "platform"}
        ],
    )
    yield m(
        "networking.k8s.io/v1",
        "NetworkPolicy",
        "deny-inbound",
        spec={"podSelector": {}, "policyTypes": ["Ingress"]},
    )
    yield m(
        "networking.k8s.io/v1",
        "NetworkPolicy",
        "api-ingress",
        spec={
            "podSelector": {"matchLabels": {"app": "api"}},
            "policyTypes": ["Ingress"],
            "ingress": [
                {
                    "from": [
                        {
                            "namespaceSelector": {
                                "matchLabels": {
                                    "kubernetes.io/metadata.name": "ingress"
                                }
                            }
                        },
                        {"podSelector": {}},
                    ],
                    "ports": [{"port": 8080}],
                }
            ],
        },
    )
    yield m(
        "v1",
        "Service",
        "api",
        spec={"selector": {"app": "api"}, "ports": [{"port": 80, "targetPort": 8080}]},
    )
    yield m(
        "policy/v1",
        "PodDisruptionBudget",
        "api",
        spec={"maxUnavailable": 1, "selector": {"matchLabels": {"app": "api"}}},
    )


def workload(c, name, queue):
    """Build a deployment or canary rollout for one application."""
    api = name == "api"
    e = name == "events"
    labels = {"app": name}
    container = {
        "name": name,
        "image": "platform-demo:local",
        "command": ["python", name + ".py"],
        "securityContext": {
            "allowPrivilegeEscalation": False,
            "capabilities": {"drop": ["ALL"]},
            "readOnlyRootFilesystem": True,
        },
        "resources": {
            "requests": {"cpu": "100m", "memory": "128Mi"},
            "limits": {"cpu": "500m", "memory": "384Mi"},
        },
    }
    if api:
        for probe, path in (("readiness", "/ready"), ("liveness", "/health")):
            container[probe + "Probe"] = {
                "httpGet": {"path": path, "port": 8080},
                "periodSeconds": 10,
            }
        container["ports"] = [{"containerPort": 8080}]
    if name == "worker":
        container["env"] = [
            {"name": "QUEUE_URL", "value": queue},
            {"name": "AWS_REGION", "value": c["region"]},
        ]
    pool = "critical" if api and c["environment"] == "prod" else "general"
    pod = {
        "serviceAccountName": name,
        "terminationGracePeriodSeconds": 60,
        "nodeSelector": {"workload": "system" if e else pool},
        "securityContext": {
            "runAsNonRoot": True,
            "runAsUser": 10001,
            "seccompProfile": {"type": "RuntimeDefault"},
        },
        "containers": [container],
    }
    if api:
        pod["topologySpreadConstraints"] = [
            {
                "maxSkew": 1,
                "topologyKey": "topology.kubernetes.io/zone",
                "whenUnsatisfiable": "ScheduleAnyway",
                "labelSelector": {"matchLabels": labels},
            }
        ]
    spec = {
        "selector": {"matchLabels": labels},
        "template": {"metadata": {"labels": labels}, "spec": pod},
    }
    if api:
        spec["strategy"] = {
            "canary": {
                "maxUnavailable": 0,
                "maxSurge": "25%",
                "steps": [
                    {"setWeight": 20},
                    {"pause": {"duration": "2m"}},
                    {"setWeight": 50},
                    {"pause": {"duration": "3m"}},
                ],
            }
        }
        return manifest("argoproj.io/v1alpha1", "Rollout", name, spec=spec)
    if e:
        spec.update(replicas=1, strategy={"type": "Recreate"})
    return manifest("apps/v1", "Deployment", name, spec=spec)


def objects(c):
    """Yield node provisioning, workload and scaling objects in render order."""
    m = manifest
    name = c["name"]
    queue = f"https://sqs.{c['region']}.amazonaws.com/{c['account']}/{name}-work"
    s = c["scaling"]
    tags = yaml.safe_load(
        Path("config/tags/defaults.yaml").read_text(encoding="utf-8")
    )["default_tags"]
    yield m(
        "karpenter.k8s.aws/v1",
        "EC2NodeClass",
        "private",
        spec={
            "role": "KarpenterNodeRole-" + name,
            "amiSelectorTerms": [{"alias": c["karpenter"]["ami"]}],
            "subnetSelectorTerms": [{"tags": {"karpenter.sh/discovery": name}}],
            "securityGroupSelectorTerms": [{"tags": {"aws:eks:cluster-name": name}}],
            "metadataOptions": {"httpTokens": "required", "httpPutResponseHopLimit": 1},
            "tags": {**tags, **c["tags"]},
            "blockDeviceMappings": [
                {
                    "deviceName": "/dev/xvda",
                    "ebs": {
                        "volumeSize": "50Gi",
                        "volumeType": "gp3",
                        "encrypted": True,
                        "deleteOnTermination": True,
                    },
                }
            ],
        },
    )
    for key, p in s["pools"].items():
        types = ["spot"] if p["spot"] else ["on-demand"]
        if p["spot"] and p["fallback"]:
            types.append("on-demand")
        reqs = [
            {"key": k, "operator": "In", "values": v}
            for k, v in {
                "kubernetes.io/arch": p["architectures"],
                "kubernetes.io/os": ["linux"],
                "karpenter.sh/capacity-type": types,
                "karpenter.k8s.aws/instance-category": p["categories"],
            }.items()
        ]
        reqs.append(
            {
                "key": "karpenter.k8s.aws/instance-generation",
                "operator": "Gt",
                "values": ["5"],
            }
        )
        yield m(
            "karpenter.sh/v1",
            "NodePool",
            key,
            spec={
                "weight": p["weight"],
                "limits": {"cpu": str(p["max_cpu"]), "memory": p["max_memory"]},
                "template": {
                    "metadata": {"labels": {"workload": key}},
                    "spec": {
                        "requirements": reqs,
                        "expireAfter": "720h",
                        "nodeClassRef": {
                            "group": "karpenter.k8s.aws",
                            "kind": "EC2NodeClass",
                            "name": "private",
                        },
                    },
                },
                "disruption": {
                    "consolidationPolicy": (
                        "WhenEmpty" if key == "critical" else "WhenEmptyOrUnderutilized"
                    ),
                    "consolidateAfter": p["consolidate_after"],
                    "budgets": [{"nodes": p["disruption"]}],
                },
            },
        )
    for app in ("events", "api", "worker"):
        yield workload(c, app, queue)
    a = s["api"]
    target = {"apiVersion": "argoproj.io/v1alpha1", "kind": "Rollout", "name": "api"}
    if s["scheduled"]:
        triggers = [
            {
                "type": "cron",
                "metadata": {
                    "timezone": s["timezone"],
                    "start": s["start"],
                    "end": s["end"],
                    "desiredReplicas": str(a["daytime"]),
                },
            }
        ]
        triggers.extend(
            {"type": k, "metricType": "Utilization", "metadata": {"value": str(a[k])}}
            for k in ("cpu", "memory")
        )
        yield m(
            "keda.sh/v1alpha1",
            "ScaledObject",
            "api",
            spec={
                "scaleTargetRef": target,
                "minReplicaCount": a["minimum"],
                "maxReplicaCount": a["maximum"],
                "triggers": triggers,
            },
        )
    else:
        yield m(
            "autoscaling/v2",
            "HorizontalPodAutoscaler",
            "api",
            spec={
                "scaleTargetRef": target,
                "minReplicas": a["minimum"],
                "maxReplicas": a["maximum"],
                "metrics": [
                    {
                        "type": "Resource",
                        "resource": {
                            "name": k,
                            "target": {
                                "type": "Utilization",
                                "averageUtilization": a[k],
                            },
                        },
                    }
                    for k in ("cpu", "memory")
                ],
            },
        )
    w = s["worker"]
    yield m(
        "keda.sh/v1alpha1",
        "TriggerAuthentication",
        "queue",
        spec={"podIdentity": {"provider": "aws", "identityOwner": "keda"}},
    )
    yield m(
        "keda.sh/v1alpha1",
        "ScaledObject",
        "worker",
        spec={
            "scaleTargetRef": {"name": "worker"},
            "minReplicaCount": w["minimum"],
            "maxReplicaCount": w["maximum"],
            "cooldownPeriod": 300,
            "triggers": [
                {
                    "type": "aws-sqs-queue",
                    "authenticationRef": {"name": "queue"},
                    "metadata": {
                        "queueURL": queue,
                        "awsRegion": c["region"],
                        "queueLength": str(w["messages_per_replica"]),
                        "scaleOnInFlight": "true",
                        "activationQueueLength": "0",
                    },
                }
            ],
        },
    )


def outputs(env):
    """Map each generated manifest path to its expected YAML stream."""
    cfg = load(env)
    path = Path("gitops/overlays", env)

    def docs(items):
        return yaml.safe_dump_all(list(items), sort_keys=False, width=110)

    return {
        Path("gitops/base/core.yaml"): docs(base()),
        path / "resources.yaml": docs(objects(cfg)),
    }


if __name__ == "__main__":
    cli = argparse.ArgumentParser()
    cli.add_argument("--check", action="store_true")
    check = cli.parse_args().check
    for environment in ENV:
        for f, data in outputs(environment).items():
            if check:
                if data != f.read_text(encoding="utf-8"):
                    raise SystemExit(f"Regenerate {f} with python tools/render.py")
            else:
                f.write_text(data, encoding="utf8", newline="\n")
