"""Send whitelisted fields to stdout. Fluent Bit supplies the log destination."""

import json
import time

from kubernetes import client, config, watch


def main():
    """Stream selected event fields and resume from the last resource version."""
    config.load_incluster_config()
    api = client.CoreV1Api()
    rv = None
    while True:
        try:
            for change in watch.Watch().stream(
                api.list_event_for_all_namespaces,
                resource_version=rv,
                timeout_seconds=240,
            ):
                event = change["object"]
                rv = event.metadata.resource_version
                if change["type"] != "DELETED":
                    print(
                        json.dumps(
                            {
                                "kind": "kube_event",
                                "namespace": event.metadata.namespace,
                                "object": event.involved_object.name,
                                "reason": event.reason,
                                "type": event.type,
                                "count": event.count,
                            }
                        )
                    )
        except client.ApiException as exc:
            if exc.status == 410:
                rv = None
            print(json.dumps({"error": "event stream", "status": exc.status}))
            time.sleep(5)


if __name__ == "__main__":
    main()
