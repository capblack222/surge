#!/usr/bin/env bash
# Deletes everything the other scripts created. The EKS cluster bills by the hour, so run this when you are done.
set -uo pipefail
source "$(dirname "$0")/00-env.sh"

read -r -p "Delete cluster '$CLUSTER', topic, queue, ECR repo and IAM policy in $AWS_REGION? [y/N] " ANSWER
[[ "$ANSWER" == "y" ]] || { echo "Aborted."; exit 1; }

kubectl delete namespace orders --ignore-not-found
helm uninstall keda -n keda || true
eksctl delete iamserviceaccount --cluster "$CLUSTER" --region "$AWS_REGION" --namespace orders --name sqs-worker || true
eksctl delete cluster --name "$CLUSTER" --region "$AWS_REGION" --wait

aws sns delete-topic --topic-arn "$TOPIC_ARN" --region "$AWS_REGION"
aws sqs delete-queue --queue-url "$QUEUE_URL" --region "$AWS_REGION"
aws ecr delete-repository --repository-name "$ECR_REPO" --force --region "$AWS_REGION"
aws iam delete-policy --policy-arn "$POLICY_ARN"
echo "Cleanup finished. Check the EKS, EC2 and CloudFormation consoles to confirm nothing is left."
