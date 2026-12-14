#!/usr/bin/env bash
# Installs KEDA with Helm.
set -euo pipefail
source "$(dirname "$0")/00-env.sh"

helm repo add kedacore https://kedacore.github.io/charts
helm repo update
helm upgrade --install keda kedacore/keda --namespace keda --create-namespace --wait
kubectl get pods -n keda
