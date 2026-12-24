"""Read-only cost baseline and change prioritization."""

import argparse
import csv
import json
from collections import defaultdict
from decimal import Decimal
from pathlib import Path


def baseline(client, start, end):
    """Sum linked account and service costs up to the exclusive end date."""
    args = {
        "TimePeriod": {"Start": start, "End": end},
        "Granularity": "MONTHLY",
        "Metrics": ["NetAmortizedCost"],
        "GroupBy": [
            {"Type": "DIMENSION", "Key": k} for k in ("LINKED_ACCOUNT", "SERVICE")
        ],
    }
    totals = defaultdict(Decimal)
    while True:
        page = client.get_cost_and_usage(**args)
        for period in page["ResultsByTime"]:
            for group in period["Groups"]:
                value = group["Metrics"]["NetAmortizedCost"]
                if value["Unit"] != "USD":
                    raise ValueError("Reconcile currency before combining.")
                totals[(period["TimePeriod"]["Start"], *group["Keys"])] += Decimal(
                    value["Amount"]
                )
        if not page.get("NextPageToken"):
            return dict(totals)
        args["NextPageToken"] = page["NextPageToken"]


def analyze(rows):
    """Estimate savings for distinct resources with enough usage data."""
    seen = set()
    result = []
    for item in rows:
        key = tuple(item[k] for k in ("account", "service", "resource"))
        if key in seen:
            raise ValueError(f"Overlapping resource estimate {key}")
        seen.add(key)
        old, new = (Decimal(str(item[k])) for k in ("net_monthly", "proposed_monthly"))
        if not 0 <= new <= old:
            raise ValueError("Check baseline and proposed spend")
        eligible = item["observed_days"] >= 28
        if item["kind"] in ("database", "eks", "schedule"):
            eligible &= item["peak_cpu_pct"] < 40
        if item["kind"] == "database":
            memory_ok = item["min_free_memory_pct"] >= 40
            eligible &= (
                memory_ok
                and item["peak_connections_pct"] < 40
                and item["replica_lag_ms"] < 100
            )
        saving = old - new if eligible else Decimal(0)
        result.append(
            {**item, "savings": saving, "annual": saving * 12, "eligible": eligible}
        )
    return sorted(
        result,
        key=lambda x: (
            not bool(x["savings"]),
            x["risk"] != "Low",
            x["effort"],
            -x["savings"],
        ),
    )


def render(rows, out):
    """Write cost findings as CSV and a Markdown review."""
    out.mkdir(parents=True, exist_ok=True)
    with (out / "findings.csv").open("w", encoding="utf-8", newline="") as fp:
        writer = csv.DictWriter(
            fp,
            fieldnames=sorted(set().union(*(x.keys() for x in rows))),
            lineterminator="\n",
        )
        writer.writeheader()
        writer.writerows(rows)
    spend = sum(Decimal(str(x["net_monthly"])) for x in rows)
    save = sum(x["savings"] for x in rows)

    def total(team):
        return sum(Decimal(str(x["net_monthly"])) for x in rows if x["team"] == team)

    lines = [
        "# Where the AWS bill can change",
        "",
        "**Synthetic 30-day scenario · USD**",
        "",
        (
            "One row per resource group. Current and proposed costs include assumed"
            " discounts. All amounts are estimates. No resources were modified."
        ),
        "",
        (
            f"**${spend:,.2f}** monthly baseline · **${save:,.2f}** "
            f"monthly opportunity · **${save * 12:,.2f}** annualized"
        ),
        "",
        (
            f"Shared infrastructure accounts for ${total('shared'):,.2f}. "
            f"An additional ${total(''):,.2f} has no team tag "
            "and needs owner verification."
        ),
        "",
        "## Account and service baseline",
        "",
        "| Account | Service | Scope | Team | Net spend | Terraform |",
        "|---|---|---|---|---:|:---:|",
    ]
    for x in sorted(rows, key=lambda x: x["account"]):
        lines.append(
            f"| {x['account']} | {x['service']} | {x['resource']} "
            f"| {x['team'] or 'Unknown'} | ${x['net_monthly']:,.2f} "
            f"| {'Yes' if x['managed'] else 'No'} |"
        )
    lines += [
        "",
        "## Review order",
        "",
        (
            "Low-risk changes come first, then smaller efforts and higher savings. "
            "Missing ownership blocks implementation. Confirm availability and "
            "existing commitments before approval."
        ),
        "",
        "| Action | Monthly | Annual | Risk | Effort | Recovery |",
        "|---|---:|---:|---|:---:|---|",
    ]
    for x in rows:
        decision = (
            x["decision"]
            if x["eligible"]
            else "Hold for more evidence · " + x["resource"]
        )
        lines.append(
            f"| {decision} | ${x['savings']:,.2f} | ${x['annual']:,.2f} "
            f"| {x['risk']} | {x['effort']} | {x['rollback']} |"
        )
    lines += [
        "",
        "## How to challenge this estimate",
        "",
        (
            "The model requires 28 days of observations. It excludes compute "
            "candidates at 40% peak CPU or higher. Database changes also need 40% "
            "free memory, connection usage below 40% and replica lag below 100 ms. "
            "Check I/O, burst peaks and query latency manually. The cutoffs "
            "illustrate triage."
        ),
        "",
        (
            "For the worker pool, the modeled change is $2,300 to $800 per month. "
            "For the API nodes it is $7,400 to $4,200. The populations are "
            "disjoint. Reconcile realized savings against a comparable billing "
            "period after each approved change."
        ),
        "",
        (
            "[Inputs](../fixtures/usage.json) · [Calculation](../tools/audit.py) · "
            "[CSV](findings.csv)"
        ),
    ]
    (out / "audit.md").write_text(
        "\n".join(lines) + "\n", encoding="utf-8", newline="\n"
    )


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--input", type=Path, default=Path("fixtures/usage.json"))
    p.add_argument("--output", type=Path, default=Path("out"))
    options = p.parse_args()
    render(
        analyze(json.loads(options.input.read_text(encoding="utf-8"))), options.output
    )
