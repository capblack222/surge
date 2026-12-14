#!/usr/bin/env bash
# Publishes N order events to the SNS topic (default 100), ten per API call.
set -euo pipefail
source "$(dirname "$0")/00-env.sh"

COUNT="${1:-100}"
for ((start = 0; start < COUNT; start += 10)); do
  ENTRIES="$(python3 - "$start" "$COUNT" <<'PY'
import json, sys
start, count = int(sys.argv[1]), int(sys.argv[2])
entries = []
for n in range(min(10, count - start)):
    order_id = start + n
    entries.append({
        "Id": str(n),
        "Message": json.dumps({"orderId": order_id, "item": "widget", "qty": 1}),
    })
print(json.dumps(entries))
PY
)"
  aws sns publish-batch --topic-arn "$TOPIC_ARN" \
    --publish-batch-request-entries "$ENTRIES" --region "$AWS_REGION" >/dev/null
done
echo "Published $COUNT messages to $TOPIC_NAME"
