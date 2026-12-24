"""Verify rendered scaling policies and dashboard definitions."""

import json
from pathlib import Path

import pytest

from tools.render import ENV, load, objects, outputs, validate


@pytest.mark.parametrize("env", ENV)
def test_policy(env):
    """Compare the checked-in manifests with the scaling policy."""
    c = load(env)
    resources = list(objects(c))
    assert all(
        f.read_text(encoding="utf-8") == body for f, body in outputs(env).items()
    )
    pools = {
        d["metadata"]["name"]: d["spec"] for d in resources if d["kind"] == "NodePool"
    }

    def capacity(pool):
        return next(
            r["values"]
            for r in pools[pool]["template"]["spec"]["requirements"]
            if r["key"] == "karpenter.sh/capacity-type"
        )

    assert capacity("critical") == ["on-demand"]
    assert ("spot" in capacity("general")) == c["scaling"]["pools"]["general"]["spot"]
    assert (
        len(
            [
                d
                for d in resources
                if d["kind"] in ("ScaledObject", "HorizontalPodAutoscaler")
                and d["metadata"]["name"] == "api"
            ]
        )
        == 1
    )
    worker = next(
        d
        for d in resources
        if d["kind"] == "ScaledObject" and d["metadata"]["name"] == "worker"
    )
    assert worker["spec"]["triggers"][0]["metadata"]["scaleOnInFlight"] == "true"
    assert c["account"] in worker["spec"]["triggers"][0]["metadata"]["queueURL"]
    assert c["log_retention"] in (7, 14, 30, 60, 90)
    assert not any(d["kind"] == "Secret" for d in resources)


def test_cannot_disable_prod():
    """Reject a zero production replica floor."""
    c = load("prod")
    c["scaling"]["api"]["minimum"] = 0
    with pytest.raises(ValueError, match="Production floor"):
        validate(c, "prod")


def test_wrong_target():
    """Reject settings intended for a different environment."""
    with pytest.raises(ValueError, match="mismatch"):
        validate(load("stage"), "prod")


def test_dashboards():
    """Require unique panel IDs and queries for every panel."""
    files = list(Path("dashboards").glob("*.json"))
    assert len(files) >= 3
    for f in files:
        d = json.loads(f.read_text(encoding="utf-8"))
        assert len(d["panels"]) == len({p["id"] for p in d["panels"]})
        assert all(p["targets"] for p in d["panels"])
