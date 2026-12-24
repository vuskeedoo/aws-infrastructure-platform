"""Check, report or explicitly synchronize official provider pins."""

import argparse
import json
import os
import re
import subprocess
from pathlib import Path
from tempfile import TemporaryDirectory
from urllib.request import urlopen

ROOT = Path(__file__).resolve().parents[1]
PINS = json.loads((ROOT / "tools/providers.json").read_text(encoding="utf-8"))
if not set(PINS) <= {"aws", "helm"} or not all(
    re.fullmatch(r"\d+\.\d+\.\d+", x) for x in PINS.values()
):
    raise ValueError("Expected exact official provider versions")


def requirements(names):
    """Build a Terraform requirements block with exact provider versions."""
    lines = [
        "terraform {",
        '  required_version = ">= 1.11, < 2.0"',
        "",
        "  required_providers {",
    ]
    for index, name in enumerate(sorted(names)):
        if index:
            lines.append("")
        lines += [
            "    " + name + " = {",
            f'      source  = "hashicorp/{name}"',
            f'      version = "= {PINS[name]}"',
            "    }",
        ]
    return "\n".join([*lines, "  }", "}"]) + "\n"


def lock(names):
    """Generate a provider lock file covering Linux and Windows."""
    with TemporaryDirectory() as folder:
        p = Path(folder)
        (p / "versions.tf").write_text(requirements(names), encoding="utf8")
        env = os.environ.copy()
        env["PATH"] = str(ROOT / ".tools") + os.pathsep + env["PATH"]
        subprocess.run(
            [
                "terraform",
                "providers",
                "lock",
                "-platform=linux_amd64",
                "-platform=windows_amd64",
            ],
            cwd=p,
            env=env,
            check=True,
        )
        return (p / ".terraform.lock.hcl").read_text(encoding="utf-8")


def synchronize(update=False):
    """Check provider pins and optionally refresh files and checksums."""
    cache = {}
    for folder in ("modules", "examples", "environments"):
        for f in sorted((ROOT / folder).rglob("versions.tf")):
            if ".terraform" in f.parts:
                continue
            names = tuple(
                sorted(
                    re.findall(
                        r'source\s*=\s*"hashicorp/(\w+)"', f.read_text(encoding="utf-8")
                    )
                )
            )
            if not names:
                continue
            if any(n not in PINS for n in names):
                raise ValueError(f"Unexpected provider {names}")
            lf = f.parent / ".terraform.lock.hcl"
            if update:
                if names not in cache:
                    cache[names] = lock(names)
                f.write_text(requirements(names), encoding="utf-8", newline="\n")
                lf.write_text(cache[names], encoding="utf-8", newline="\n")
            if f.read_text(encoding="utf-8") != requirements(names):
                raise ValueError(
                    f"Stale pin in {f}. Run python tools/providers.py --sync"
                )
            text = lf.read_text(encoding="utf-8")
            for n in names:
                block = text.split(
                    f'provider "registry.terraform.io/hashicorp/{n}" {{', 1
                )[1].split("}", 1)[0]
                if (
                    not re.search(r'version\s*=\s*"' + re.escape(PINS[n]) + r'"', block)
                    or block.count("h1:") < 2
                ):
                    raise ValueError(f"Refresh both platform checksums in {lf}")


def report():
    """Print locked and current registry versions for each provider."""
    print("| Provider | Locked | Registry | Review |")
    print("|---|---|---|---|")
    for name, pin in PINS.items():
        url = f"https://registry.terraform.io/v1/providers/hashicorp/{name}"
        with urlopen(url, timeout=30) as response:
            current = json.load(response)["version"]
        releases = f"https://github.com/hashicorp/terraform-provider-{name}/releases"
        print(f"| hashicorp/{name} | {pin} | {current} | [Releases]({releases}) |")


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    mode = cli.add_mutually_exclusive_group()
    mode.add_argument("--sync", action="store_true")
    mode.add_argument("--report", action="store_true")
    args = cli.parse_args()
    if args.report:
        report()
    else:
        synchronize(args.sync)
