"""Scan only the staged changes for secrets before committing."""

import os
import subprocess
from pathlib import Path

os.environ["PATH"] = str(Path(".tools").resolve()) + os.pathsep + os.environ["PATH"]
subprocess.run(
    ["gitleaks", "git", "--pre-commit", "--staged", "--redact", "--no-banner"],
    check=True,
)
