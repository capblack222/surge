#!/usr/bin/env bash
# Creates the EKS cluster (takes roughly 15-20 minutes) and points kubectl at it.
set -euo pipefail
source "$(dirname "$0")/00-env.sh"

envsubst '${CLUSTER} ${AWS_REGION}' < cluster/eksctl.yaml | eksctl create cluster -f -
aws eks update-kubeconfig --name "$CLUSTER" --region "$AWS_REGION"
kubectl get nodes
