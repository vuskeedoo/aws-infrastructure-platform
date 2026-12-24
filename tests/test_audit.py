import json
from pathlib import Path

import boto3
import pytest
from botocore.stub import Stubber

from tools.audit import analyze, baseline, render


def test_reproduces_report(tmp_path):
    rows = analyze(json.loads(Path("fixtures/usage.json").read_text()))
    assert sum(x["savings"] for x in rows) == 7200
    assert sum(x["annual"] for x in rows) == 86400
    render(rows, tmp_path)
    for name in ("findings.csv", "audit.md"):
        assert (tmp_path / name).read_bytes() == (Path("reports") / name).read_bytes()


def test_overlapping():
    data = json.loads(Path("fixtures/usage.json").read_text())
    with pytest.raises(ValueError, match="Overlapping"):
        analyze(data + data[:1])


def test_low_memory_blocks_resize():
    db = json.loads(Path("fixtures/usage.json").read_text())[1]
    assert analyze([{**db, "min_free_memory_pct": 10}])[0]["savings"] == 0


def test_paginate_without_aws():
    c = boto3.client(
        "ce", region_name="us-east-1", aws_access_key_id="testing", aws_secret_access_key="testing"
    )
    span = {"Start": "2026-04-01", "End": "2026-05-01"}
    req = {
        "TimePeriod": span,
        "Granularity": "MONTHLY",
        "Metrics": ["NetAmortizedCost"],
        "GroupBy": [
            {"Type": "DIMENSION", "Key": "LINKED_ACCOUNT"},
            {"Type": "DIMENSION", "Key": "SERVICE"},
        ],
    }
    result = {
        "ResultsByTime": [
            {
                "TimePeriod": span,
                "Groups": [
                    {
                        "Keys": ["ACCOUNT", "EC2"],
                        "Metrics": {"NetAmortizedCost": {"Amount": "20.00", "Unit": "USD"}},
                    }
                ],
            }
        ]
    }
    with Stubber(c) as stub:
        stub.add_response("get_cost_and_usage", {**result, "NextPageToken": "two"}, req)
        stub.add_response("get_cost_and_usage", result, {**req, "NextPageToken": "two"})
        assert sum(baseline(c, *span.values()).values()) == 40
        stub.assert_no_pending_responses()
