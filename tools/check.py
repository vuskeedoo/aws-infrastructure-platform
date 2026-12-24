"""Same checks in a local shell and in the parallel CI jobs."""

import argparse
import datetime
import json
import os
import re
import subprocess
import sys
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parents[1]
os.chdir(ROOT)
os.environ["PATH"] = str(ROOT / ".tools") + os.pathsep + os.environ["PATH"]
os.environ.update(
    CHECKPOINT_DISABLE="1", TF_IN_AUTOMATION="1", AWS_EC2_METADATA_DISABLED="true"
)
PY = sys.executable
MODULES = sorted(Path("modules").glob("*/versions.tf"))
ROOTS = (
    MODULES
    + sorted(Path("examples").glob("*/versions.tf"))
    + sorted(Path("environments").glob("*/*/versions.tf"))
)


def run(*cmd, cwd=ROOT, capture=False):
    """Run a repository check and optionally return its standard output."""
    print("+", *map(str, cmd), flush=True)
    return subprocess.run(
        cmd, cwd=cwd, check=True, stdout=subprocess.PIPE if capture else None
    ).stdout


def fmt():
    """Check formatting, provider pins and local module references."""
    run(PY, "tools/providers.py")
    run("terraform", "fmt", "-check", "-recursive")
    run(PY, "-m", "ruff", "check", ".")
    run(PY, "-m", "ruff", "format", "--check", ".")
    run(PY, "-m", "yamllint", ".")
    run("actionlint", *map(str, Path(".github/workflows").glob("*.yml")))
    for f in Path("tools").glob("*.sh"):
        run("shellcheck", f)
    for folder in ("modules", "examples", "environments"):
        for f in Path(folder).rglob("*.tf"):
            if ".terraform" in f.parts:
                continue
            content = f.read_text(encoding="utf-8")
            for origin in re.findall(
                r'^\s*source\s*=\s*"([^"]+)"', content, re.MULTILINE
            ):
                if origin in ("hashicorp/aws", "hashicorp/helm"):
                    continue
                if not origin.startswith(("./", "../")) or not (
                    f.parent / origin
                ).resolve().is_relative_to(ROOT):
                    raise ValueError(f"{f}: unapproved dependency {origin}")
    if Path("gitops").exists():
        run(PY, "tools/render.py", "--check")


def tf():
    """Validate each root with the backend disabled and run mock plans."""
    cache = ROOT / ".tools" / "providers"
    cache.mkdir(exist_ok=True, parents=True)
    os.environ.setdefault("TF_PLUGIN_CACHE_DIR", cache.as_posix())
    for f in ROOTS:
        root = f.parent
        print(root, flush=True)
        run(
            "terraform",
            "init",
            "-input=false",
            "-no-color",
            "-backend=false",
            "-lockfile=readonly",
            cwd=root,
        )
        run("terraform", "validate", "-no-color", cwd=root)
        if f in MODULES:
            for t in (root / "tests").glob("*.tftest.hcl"):
                body = t.read_text(encoding="utf-8")
                if len(re.findall(r'(?m)^run "', body)) != len(
                    re.findall(r"command\s*=\s*plan\b", body)
                ) or (
                    "hashicorp/aws" in f.read_text(encoding="utf-8")
                    and 'mock_provider "aws"' not in body
                ):
                    raise ValueError(f"Use only explicit mock plans in {t}")
            run("terraform", "test", "-no-color", cwd=root)


def docs(update=False):
    """Refresh module documentation or fail on unexpected differences."""
    for f in MODULES:
        path = f.parent / "README.md"
        before = path.read_bytes()
        run(
            "terraform-docs",
            "markdown",
            "table",
            "--output-file",
            "README.md",
            "--output-mode",
            "inject",
            f.parent,
        )
        if not update and path.read_bytes() != before:
            raise ValueError(
                f"Regenerate {path} with python tools/check.py update-docs"
            )


def security():
    """Scan for secrets and check infrastructure findings against exceptions."""
    run("gitleaks", "dir", ".", "--redact", "--no-banner")
    raw = run(
        "trivy",
        "config",
        "--skip-check-update",
        "--skip-dirs",
        "**/.terraform",
        "--skip-dirs",
        ".tools",
        "--skip-dirs",
        ".venv",
        "--format",
        "json",
        ".",
        capture=True,
    )
    exceptions = yaml.safe_load(
        Path("config/exceptions.yaml").read_text(encoding="utf-8")
    )
    for ex in exceptions:
        if (
            not ex["owner"]
            or not ex["reason"]
            or datetime.date.fromisoformat(str(ex["expires"])) <= datetime.date.today()
        ):
            raise ValueError("Invalid or expired exception")
    fail = []
    for result in json.loads(raw).get("Results", []):
        for issue in result.get("Misconfigurations", []):
            msg = (
                f"{result['Target']} {issue['ID']} {issue['Severity']} {issue['Title']}"
            )
            print(msg)
            if issue["Severity"] in {"HIGH", "CRITICAL"} and not any(
                e["id"] == issue["ID"] and e["file"] == result["Target"]
                for e in exceptions
            ):
                fail.append(msg)
    if fail:
        raise SystemExit("\n".join(fail))


def manifests():
    """Validate rendered Kubernetes objects and custom resources."""
    if not Path("gitops").exists():
        return
    run(PY, "tools/schemas.py")
    for env in ("dev", "stage", "prod"):
        data = run("kustomize", "build", "gitops/overlays/" + env, capture=True)
        subprocess.run(
            [
                "kubeconform",
                "-strict",
                "-summary",
                "-kubernetes-version",
                "1.35.0",
                "-skip",
                "NodePool,EC2NodeClass,TriggerAuthentication,ScaledObject,Rollout",
            ],
            input=data,
            check=True,
        )


def quality():
    """Check formatting, Terraform lint and generated documentation."""
    fmt()
    run("tflint", "--recursive")
    docs()


def tests():
    """Run the Python tests and generate the synthetic cost report."""
    run(PY, "-m", "pytest", "-q")
    run(PY, "tools/audit.py")


if __name__ == "__main__":
    tasks = {
        "quality": quality,
        "terraform": tf,
        "security": security,
        "tests": tests,
        "manifests": manifests,
    }
    cli = argparse.ArgumentParser()
    cli.add_argument(
        "task", nargs="?", default="all", choices=[*tasks, "all", "update-docs", "fast"]
    )
    task = cli.parse_args().task
    if task == "all":
        for fn in tasks.values():
            fn()
    elif task == "update-docs":
        docs(True)
    elif task == "fast":
        fmt()
    else:
        tasks[task]()
