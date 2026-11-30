#!/usr/bin/env bash

set -euo pipefail

: "${KUBECONFIG:?KUBECONFIG must be set}"

cd "$(dirname "${BASH_SOURCE[0]}")/.."

export VAULT_OCID

VAULT_OCID=$(terraform \
    -chdir=terraform/environments/prod \
    output -raw vault_id)

kubectl-oke get namespace prod

envsubst '${VAULT_OCID}' \
    < cloud/external-secrets/cluster-secret-store.yaml.template |
    kubectl-oke apply -f -

kubectl-oke wait \
    --for=condition=Ready \
    clustersecretstore/group107-oci-vault \
    --timeout=120s

kubectl-oke apply \
    -f cloud/external-secrets/external-secret.yaml

kubectl-oke wait \
    --for=condition=Ready \
    externalsecret/group107-app-secret \
    --namespace prod \
    --timeout=120s

echo "OCI Vault secret synchronization completed."
