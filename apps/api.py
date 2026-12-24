"""A read-only workload with explicit health and version endpoints."""

import json
import os
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer


def response(path):
    """Return the status and JSON body for a request path."""
    if path in ("/health", "/ready"):
        return 200, {"ok": True}
    if path == "/":
        return 200, {"service": "orders", "revision": os.getenv("REVISION", "local")}
    return 404, {"error": "unknown route"}


class Handler(BaseHTTPRequestHandler):
    """Serve the API and record only the request method."""

    # BaseHTTPRequestHandler dispatches GET by this exact method name.
    def do_GET(self):  # pylint: disable=invalid-name
        """Send a JSON response for the requested path."""
        status, body = response(self.path.split("?")[0])
        payload = json.dumps(body).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(payload)))
        self.end_headers()
        self.wfile.write(payload)

    def log_message(self, *_args, **_kwargs):
        """Omit query strings and request details from access logs."""
        print(json.dumps({"request": "api", "method": self.command}))


if __name__ == "__main__":
    ThreadingHTTPServer(("0.0.0.0", 8080), Handler).serve_forever()
