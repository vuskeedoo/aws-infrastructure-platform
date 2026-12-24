"""Fetch only selected, checksum-pinned release archives into .tools."""

import hashlib
import io
import json
import platform
import sys
import tarfile
import zipfile
from concurrent.futures import ThreadPoolExecutor
from functools import partial
from pathlib import Path
from urllib.request import urlopen


def install(name, *, tools, os_name):
    """Verify a release archive and install only the selected executable."""
    data = tools[name]
    target = Path(".tools") / (name + (".exe" if os_name == "windows" else ""))
    template, digest = data[os_name]
    url = template.format(version=data["version"])
    if not url.startswith("https://"):
        raise ValueError(url)
    with urlopen(url, timeout=150) as response:
        blob = response.read()
    if hashlib.sha256(blob).hexdigest() != digest:
        raise ValueError(f"Checksum mismatch for {name}")
    if url.endswith(".zip"):
        with zipfile.ZipFile(io.BytesIO(blob)) as archive:
            binary = archive.read(
                next(f for f in archive.namelist() if Path(f).name == target.name)
            )
    else:
        with tarfile.open(fileobj=io.BytesIO(blob)) as tar:
            member = next(
                f
                for f in tar.getmembers()
                if Path(f.name).name == target.name and f.isfile()
            )
            with tar.extractfile(member) as stream:
                binary = stream.read()
    target.write_bytes(binary)
    target.chmod(0o755)
    print(name, data["version"])


if __name__ == "__main__":
    versions = json.loads(Path("tools/versions.json").read_text(encoding="utf-8"))
    system = platform.system().lower()
    if platform.machine().lower() not in {"x86_64", "amd64"} or system not in {
        "windows",
        "linux",
    }:
        sys.exit("Use Linux or Windows x86-64, or provide these versions on PATH.")
    Path(".tools").mkdir(exist_ok=True)
    with ThreadPoolExecutor(4) as pool:
        fetch = partial(install, tools=versions, os_name=system)
        list(pool.map(fetch, sys.argv[1:] or versions))
