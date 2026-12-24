"""Exercise API routes and queue acknowledgements without external services."""

from unittest.mock import Mock

from apps import api, worker


def test_health():
    """Check readiness and unknown routes."""
    assert api.response("/ready")[0] == 200
    assert api.response("/missing")[0] == 404


def test_acknowledge_success_only():
    """Leave failed jobs on the queue for retry."""
    c = Mock()
    c.receive_message.return_value = {
        "Messages": [
            {"Body": "{}", "ReceiptHandle": "bad"},
            {"Body": '{"job_id":12}', "ReceiptHandle": "ok"},
        ]
    }
    worker.consume(c, "queue")
    c.delete_message.assert_called_once_with(QueueUrl="queue", ReceiptHandle="ok")
