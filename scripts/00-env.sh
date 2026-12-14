#!/usr/bin/env bash
# Shared settings. Sourced by every other script; edit names here only.
export AWS_REGION="${AWS_REGION:-us-east-1}"
export CLUSTER="${CLUSTER:-surge-eks}"
export TOPIC_NAME="${TOPIC_NAME:-surge-orders-topic}"
export QUEUE_NAME="${QUEUE_NAME:-surge-orders-queue}"
export ECR_REPO="${ECR_REPO:-surge-worker}"
export POLICY_NAME="${POLICY_NAME:-surge-sqs-worker-policy}"
export IMAGE_TAG="${IMAGE_TAG:-v1}"

export ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
export TOPIC_ARN="arn:aws:sns:${AWS_REGION}:${ACCOUNT_ID}:${TOPIC_NAME}"
export QUEUE_ARN="arn:aws:sqs:${AWS_REGION}:${ACCOUNT_ID}:${QUEUE_NAME}"
export QUEUE_URL="https://sqs.${AWS_REGION}.amazonaws.com/${ACCOUNT_ID}/${QUEUE_NAME}"
export ECR_REGISTRY="${ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"
export POLICY_ARN="arn:aws:iam::${ACCOUNT_ID}:policy/${POLICY_NAME}"

# Run scripts from the repo root no matter where they were called from.
cd "$(dirname "${BASH_SOURCE[0]}")/.."
