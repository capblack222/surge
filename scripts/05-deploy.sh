#!/usr/bin/env bash
# Builds the worker image for linux/amd64, pushes it to ECR, and applies the Kubernetes manifests.
set -euo pipefail
source "$(dirname "$0")/00-env.sh"

aws ecr describe-repositories --repository-names "$ECR_REPO" --region "$AWS_REGION" >/dev/null 2>&1 || \
  aws ecr create-repository --repository-name "$ECR_REPO" --region "$AWS_REGION" >/dev/null

aws ecr get-login-password --region "$AWS_REGION" | \
  docker login --username AWS --password-stdin "$ECR_REGISTRY"

export IMAGE="${ECR_REGISTRY}/${ECR_REPO}:${IMAGE_TAG}"
docker buildx build --platform linux/amd64 -t "$IMAGE" --push worker/

for f in k8s/10-worker-deployment.yaml k8s/20-keda-scaledobject.yaml; do
  envsubst '${IMAGE} ${QUEUE_URL} ${AWS_REGION}' < "$f" | kubectl apply -f -
done

kubectl -n orders rollout status deployment/sqs-worker
kubectl -n orders get pods,scaledobject,hpa
