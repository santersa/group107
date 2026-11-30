#!/usr/bin/env bash

set -euo pipefail
set +x

NAMESPACE="${1:?Namespace is required}"

: "${OCIR_REGISTRY:?Registry is required}"
: "${DOCKER_CONFIG:?Docker config is required}"

kubectl-oke create namespace "$NAMESPACE" \
    --dry-run=client -o yaml |
    kubectl-oke apply -f -

kubectl-oke create secret generic ocir-secret \
    --namespace "$NAMESPACE" \
    --type=kubernetes.io/dockerconfigjson \
    --from-file=.dockerconfigjson="$DOCKER_CONFIG/config.json" \
    --dry-run=client -o yaml |
    kubectl-oke apply -f -

echo "OCIR secret configured in namespace: $NAMESPACE"
