"""SQS consumer: long-polls the queue, "processes" each order, then deletes the message."""
import json
import logging
import os
import signal
import time

import boto3

QUEUE_URL = os.environ["QUEUE_URL"]
REGION = os.environ.get("AWS_REGION", "us-east-1")
# Simulated work per message. It is slow on purpose so that one pod cannot keep up with a burst.
PROCESS_SECONDS = float(os.environ.get("PROCESS_SECONDS", "2"))

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")
log = logging.getLogger("worker")

sqs = boto3.client("sqs", region_name=REGION)
running = True


def stop(signum, _frame):
    global running
    log.info("signal %s received, finishing current message then exiting", signum)
    running = False


signal.signal(signal.SIGTERM, stop)
signal.signal(signal.SIGINT, stop)


def unwrap(body: str) -> dict:
    """SNS wraps the published text in an envelope; return the inner order if present."""
    outer = json.loads(body)
    inner = outer.get("Message") if isinstance(outer, dict) else None
    if inner is None:
        return outer
    try:
        return json.loads(inner)
    except json.JSONDecodeError:
        return {"raw": inner}


def process(order: dict) -> None:
    log.info("processing order %s", order)
    time.sleep(PROCESS_SECONDS)


def main() -> None:
    log.info("worker started, polling %s", QUEUE_URL)
    while running:
        resp = sqs.receive_message(
            QueueUrl=QUEUE_URL,
            MaxNumberOfMessages=1,
            WaitTimeSeconds=20,   # long polling
        )
        for msg in resp.get("Messages", []):
            try:
                process(unwrap(msg["Body"]))
            except Exception:
                # Not deleted, so the message becomes visible again after the visibility timeout.
                log.exception("failed to process message %s", msg["MessageId"])
                continue
            sqs.delete_message(QueueUrl=QUEUE_URL, ReceiptHandle=msg["ReceiptHandle"])
    log.info("worker stopped")


if __name__ == "__main__":
    main()
