#!/usr/bin/env bash

set -euo pipefail

TARGET_ENV="${1:?Environment is required}"
LB_NSG_ID="${2:?Load Balancer NSG OCID is required}"

case "$TARGET_ENV" in
    dev|prod) ;;
    *) echo "Invalid environment"; exit 1 ;;
esac

helm repo add traefik https://traefik.github.io/charts
helm repo update traefik

helm upgrade --install traefik traefik/traefik \
    --version 43.0.0 \
    --namespace traefik \
    --create-namespace \
    -f "cloud/traefik/values-$TARGET_ENV.yaml" \
    --set-string "service.annotations.oci\.oraclecloud\.com/oci-network-security-groups=$LB_NSG_ID" \
    --wait --timeout 10m
