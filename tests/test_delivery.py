from pathlib import Path

import pytest
import yaml

from tools.route import ROUTES


@pytest.mark.parametrize(
    "mode,expected",
    [
        ("full", "dev stage prod"),
        ("stage", "stage"),
        ("stage-prod", "stage prod"),
        ("prod", "prod"),
    ],
)
def test_routes(mode, expected):
    assert ROUTES[mode] == expected.split()


def test_no_gate_bypass():
    def wf(name):
        return yaml.safe_load(Path(".github/workflows", name + ".yml").read_text())["jobs"]

    p = wf("pipeline")
    assert p["route"]["needs"] == "gate" and "ENABLE_AWS_DEPLOY" in p["route"]["if"]
    for target in ("dev", "stage", "prod"):
        assert (
            p[target]["uses"] == "./.github/workflows/deploy.yml"
            and p[target]["with"]["target"] == target
        )
    for step, prev in [("stage", "dev"), ("prod", "stage")]:
        assert prev in p[step]["needs"]
        assert f"needs.{prev}.result == 'success'" in p[step]["if"]
    job = wf("deploy")["apply"]
    assert "inputs.target" in job["environment"]["name"]
    assert "refs/heads/main" in job["if"]
