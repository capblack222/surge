#!/usr/bin/env bash
# Creates the SNS topic, the SQS queue, lets the topic write to the queue, and subscribes the queue.
set -euo pipefail
source "$(dirname "$0")/00-env.sh"

aws sns create-topic --name "$TOPIC_NAME" --region "$AWS_REGION" >/dev/null
aws sqs create-queue --queue-name "$QUEUE_NAME" --region "$AWS_REGION" >/dev/null

# Queue policy: only this topic may send messages to this queue.
ATTRS="$(mktemp)"
python3 - "$QUEUE_ARN" "$TOPIC_ARN" > "$ATTRS" <<'PY'
import json, sys
queue_arn, topic_arn = sys.argv[1], sys.argv[2]
policy = {
    "Version": "2012-10-17",
    "Statement": [{
        "Sid": "AllowSNSToSendMessage",
        "Effect": "Allow",
        "Principal": {"Service": "sns.amazonaws.com"},
        "Action": "sqs:SendMessage",
        "Resource": queue_arn,
        "Condition": {"ArnEquals": {"aws:SourceArn": topic_arn}},
    }],
}
print(json.dumps({"Policy": json.dumps(policy)}))
PY
aws sqs set-queue-attributes --queue-url "$QUEUE_URL" --attributes "file://$ATTRS" --region "$AWS_REGION"
rm -f "$ATTRS"

aws sns subscribe --topic-arn "$TOPIC_ARN" --protocol sqs \
  --notification-endpoint "$QUEUE_ARN" --region "$AWS_REGION"

echo "Topic: $TOPIC_ARN"
echo "Queue: $QUEUE_URL"
