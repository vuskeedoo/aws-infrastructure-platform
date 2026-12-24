"""Exercise tool downloads with in-memory archives and no network access."""

import hashlib
import io
import tarfile
import zipfile
from unittest.mock import patch

import pytest

from tools.install import install


@pytest.mark.parametrize("system", ["linux", "windows"])
def test_install_verified_binary(tmp_path, monkeypatch, system):
    """Select the right archive member and reject a corrupted download."""
    monkeypatch.chdir(tmp_path)
    target = tmp_path / ".tools" / ("sample.exe" if system == "windows" else "sample")
    target.parent.mkdir()
    binary = b"example tool"
    buffer = io.BytesIO()
    if system == "windows":
        suffix = "zip"
        with zipfile.ZipFile(buffer, "w") as archive:
            archive.writestr("bin/" + target.name, binary)
    else:
        suffix = "tar.gz"
        with tarfile.open(fileobj=buffer, mode="w:gz") as archive:
            member = tarfile.TarInfo("bin/" + target.name)
            member.size = len(binary)
            archive.addfile(member, io.BytesIO(binary))

    data = buffer.getvalue()
    url = "https://example.invalid/{version}/sample." + suffix
    tools = {
        "sample": {"version": "1", system: [url, hashlib.sha256(data).hexdigest()]}
    }
    with patch("tools.install.urlopen", return_value=io.BytesIO(data)):
        install("sample", tools=tools, os_name=system)
    assert target.read_bytes() == binary

    with (
        patch("tools.install.urlopen", return_value=io.BytesIO(b"corrupt")),
        pytest.raises(ValueError, match="Checksum mismatch"),
    ):
        install("sample", tools=tools, os_name=system)
    assert target.read_bytes() == binary
