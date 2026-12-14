#!/usr/bin/env bash
# Creates the orders namespace, an IAM policy scoped to the one queue, and a service account (IRSA) that uses it.
set -euo pipefail
source "$(dirname "$0")/00-env.sh"

kubectl apply -f k8s/00-namespace.yaml

RENDERED="$(mktemp)"
envsubst '${QUEUE_ARN}' < iam/sqs-worker-policy.json > "$RENDERED"
aws iam get-policy --policy-arn "$POLICY_ARN" >/dev/null 2>&1 || \
  aws iam create-policy --policy-name "$POLICY_NAME" --policy-document "file://$RENDERED" >/dev/null
rm -f "$RENDERED"

eksctl create iamserviceaccount \
  --cluster "$CLUSTER" --region "$AWS_REGION" \
  --namespace orders --name sqs-worker \
  --attach-policy-arn "$POLICY_ARN" \
  --approve --override-existing-serviceaccounts

kubectl -n orders get serviceaccount sqs-worker -o yaml | grep role-arn
