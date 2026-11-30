#!/usr/bin/env bash

set -euo pipefail

helm repo add external-secrets \
    https://charts.external-secrets.io

helm repo update external-secrets

helm upgrade --install external-secrets \
    external-secrets/external-secrets \
    --version 2.15.0 \
    --namespace external-secrets \
    --create-namespace \
    -f cloud/external-secrets/values.yaml \
    --wait --timeout 10m
