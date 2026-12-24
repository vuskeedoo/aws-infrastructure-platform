"""Check custom resource specs against checksum-pinned upstream OpenAPI schemas."""

import hashlib
import json
from pathlib import Path
from urllib.request import urlopen

import jsonschema
import yaml


def schema(kind, source):
    """Verify the cached or downloaded CRD and return its version schemas."""
    f = Path("out", kind + ".yaml")
    f.parent.mkdir(exist_ok=True)
    if f.exists():
        raw = f.read_bytes()
    else:
        with urlopen(source["url"], timeout=45) as response:
            raw = response.read()
    if hashlib.sha256(raw).hexdigest() != source["sha256"]:
        raise ValueError(
            f"{kind} digest mismatch. Remove cached {f} after updating the lock."
        )
    f.write_bytes(raw)
    return yaml.safe_load(raw)["spec"]["versions"]


def main():
    """Validate rendered custom resources against their pinned schemas."""
    schemas = {
        k: schema(k, v)
        for k, v in json.loads(
            Path("tools/crds.json").read_text(encoding="utf-8")
        ).items()
    }
    count = 0
    for f in [
        *Path("gitops/overlays").glob("*/resources.yaml"),
        *Path("gitops/argocd").glob("*.yaml"),
    ]:
        for doc in yaml.safe_load_all(f.read_text(encoding="utf-8")):
            kind = doc["kind"]
            if kind not in schemas:
                continue
            version = next(
                v
                for v in schemas[kind]
                if v["name"] == doc["apiVersion"].split("/")[-1]
            )
            body = version["schema"]["openAPIV3Schema"]
            for error in jsonschema.Draft7Validator(body).iter_errors(doc):
                raise ValueError(f"{f}: {kind} {list(error.path)}: {error.message}")
            count += 1
    print(
        f"Checked {count} custom objects. "
        "Admission webhooks and CEL rules need a live cluster."
    )


if __name__ == "__main__":
    main()
