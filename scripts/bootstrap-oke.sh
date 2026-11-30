#!/usr/bin/env bash

set -euo pipefail

TARGET_ENV="${1:?Environment is required}"

case "$TARGET_ENV" in
    dev|prod) ;;
    *) echo "Invalid environment"; exit 1 ;;
esac

LB_NSG_ID=$(terraform \
    -chdir="terraform/environments/$TARGET_ENV" \
    output -json nsg_ids | jq -er '.lb')

kubectl-oke cluster-info

bash scripts/install-oke-cert-manager.sh
bash scripts/install-oke-traefik.sh "$TARGET_ENV" "$LB_NSG_ID"

kubectl-oke get pods -n cert-manager
kubectl-oke get pods -n traefik
kubectl-oke get svc -n traefik
