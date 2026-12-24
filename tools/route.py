"""Select destinations only. GitHub Environments enforce approval for each target."""

import json
import sys

ROUTES = {
    "full": ["dev", "stage", "prod"],
    "stage": ["stage"],
    "prod": ["prod"],
    "stage-prod": ["stage", "prod"],
}
if __name__ == "__main__":
    print("targets=" + json.dumps(ROUTES[sys.argv[1]]))
