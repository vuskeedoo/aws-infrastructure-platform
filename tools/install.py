"""Fetch only selected, checksum-pinned release archives into .tools."""

import hashlib
import io
import json
import platform
import sys
import tarfile
import zipfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from urllib.request import urlopen


def install(name):
    data = tools[name]
    target = Path(".tools") / (name + (".exe" if os_name == "windows" else ""))
    template, digest = data[os_name]
    url = template.format(version=data["version"])
    if not url.startswith("https://"):
        raise ValueError(url)
    blob = urlopen(url, timeout=150).read()
    if hashlib.sha256(blob).hexdigest() != digest:
        raise ValueError(f"Checksum mismatch for {name}")
    with (
        zipfile.ZipFile(io.BytesIO(blob))
        if url.endswith(".zip")
        else tarfile.open(fileobj=io.BytesIO(blob))
    ) as archive:
        if isinstance(archive, zipfile.ZipFile):
            binary = archive.read(
                next(f for f in archive.namelist() if Path(f).name == target.name)
            )
        else:
            binary = archive.extractfile(
                next(
                    f
                    for f in archive.getmembers()
                    if Path(f.name).name == target.name and f.isfile()
                )
            ).read()
    target.write_bytes(binary)
    target.chmod(0o755)
    print(name, data["version"])


if __name__ == "__main__":
    tools = json.loads(Path("tools/versions.json").read_text())
    os_name = platform.system().lower()
    if platform.machine().lower() not in {"x86_64", "amd64"} or os_name not in {"windows", "linux"}:
        sys.exit("Use Linux or Windows x86-64, or provide these versions on PATH.")
    Path(".tools").mkdir(exist_ok=True)
    with ThreadPoolExecutor(4) as pool:
        list(pool.map(install, sys.argv[1:] or tools))
