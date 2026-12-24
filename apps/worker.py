"""Process a retryable job without logging its payload."""

import hashlib
import json
import os
import signal
import threading

import boto3

stop = threading.Event()


def process(message):
    """Compute a stable identifier for a job without exposing the payload."""
    payload = json.loads(message["Body"])
    # Deterministic work. For external writes persist the idempotency key first.
    return hashlib.sha256(str(payload["job_id"]).encode()).hexdigest()


def consume(client, url):
    """Poll the queue and acknowledge successfully processed jobs."""
    result = client.receive_message(
        QueueUrl=url, WaitTimeSeconds=15, MaxNumberOfMessages=1
    )
    for m in result.get("Messages", []):
        try:
            key = process(m)
        except (ValueError, KeyError, TypeError):
            print('{"error":"invalid job, retry via visibility timeout"}')
            continue
        print(json.dumps({"completed": key}))
        client.delete_message(QueueUrl=url, ReceiptHandle=m["ReceiptHandle"])


if __name__ == "__main__":
    signal.signal(signal.SIGTERM, lambda *_: stop.set())
    sqs = boto3.client("sqs")
    while not stop.is_set():
        consume(sqs, os.environ["QUEUE_URL"])
