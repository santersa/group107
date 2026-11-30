
def deployOKE(String targetEnv) {
    withCredentials([
        file(
            credentialsId: 'oci-config',
            variable: 'OCI_CONFIG_SECRET'
        ),
        file(
            credentialsId: 'oci-api-key',
            variable: 'OCI_API_KEY_SECRET'
        ),
        file(
            credentialsId: "oke-${targetEnv}-kubeconfig",
            variable: 'KUBECONFIG'
        ),
        usernamePassword(
            credentialsId: 'ocir-credentials',
            usernameVariable: 'OCIR_USERNAME',
            passwordVariable: 'OCIR_TOKEN'
        )
    ]) {
        withEnv(["TARGET_ENV=${targetEnv}"]) {
            sh '''#!/bin/bash
                set -euo pipefail
                set +x
                umask 077

                TMP_DIR=$(mktemp -d)
                trap 'rm -rf "$TMP_DIR"' EXIT

                export OCI_CLI_CONFIG_FILE="$TMP_DIR/oci/config"
                export OCI_CLI_PROFILE=JENKINS
                export DOCKER_CONFIG="$TMP_DIR/docker"

                mkdir -p "$TMP_DIR/oci" "$DOCKER_CONFIG"

                # OCI authentication
                cp "$OCI_API_KEY_SECRET" "$TMP_DIR/oci/api_key.pem"

                sed "s|^key_file=.*|key_file=$TMP_DIR/oci/api_key.pem|" \
                    "$OCI_CONFIG_SECRET" > "$OCI_CLI_CONFIG_FILE"

                oci os ns get

                # OCIR authentication
                printf '%s' "$OCIR_TOKEN" | docker login \
                    "$OCIR_REGISTRY" \
                    --username "$OCIR_USERNAME" \
                    --password-stdin

                # Kubernetes connectivity
                kubectl-oke get deployments -n "$TARGET_ENV"

                # Configure image pull secret
                bash scripts/create-ocir-secret.sh "$TARGET_ENV"

                # Deploy application
		EXTRA_VALUES=()

		if [[ "$TARGET_ENV" == "prod" ]]; then
		    EXTRA_VALUES+=(
		        -f "$HELM_CHART/values-oke-prod.yaml"
		    )
		fi
		helm upgrade --install "$TARGET_ENV" "$HELM_CHART" \
		    --namespace "$TARGET_ENV" \
		    -f "$HELM_CHART/values-$TARGET_ENV.yaml" \
		    "${EXTRA_VALUES[@]}" \
		    --set-string image.tag="$IMAGE_TAG" \
		    --wait --timeout 10m

                # Verify deployment
                kubectl-oke rollout status \
                    deployment/"$TARGET_ENV-group107-app" \
                    --namespace "$TARGET_ENV" \
                    --timeout=300s

                kubectl-oke get pods -n "$TARGET_ENV"
            '''
        }
    }
}



pipeline {
    agent {
        label 'group107'
    }

    options {
        timestamps()
        disableConcurrentBuilds()
        skipDefaultCheckout(true)
        buildDiscarder(logRotator(numToKeepStr: '10'))
    }

    parameters {
        choice(
            name: 'DEPLOY_TARGET',
            choices: ['LOCAL', 'OCIR', 'OKE'],
            description: 'Select deployment target'
        )
        booleanParam(
            name: 'DEPLOY_PROD',
            defaultValue: false,
            description: 'Deploy application to PROD after approval'
        )
    }

    environment {
        IMAGE_NAME = 'group107-app'
        HELM_CHART = 'helm/group107-app'
        KIND_CLUSTER = 'group107'
        OCIR_REGISTRY = 'fra.ocir.io'
        OCIR_NAMESPACE = 'fruqpw79xfgt'
        OCIR_DEV_REPO = 'group107/dev/app'
        OCIR_PROD_REPO = 'group107/prod/app'
        BUILDX_BUILDER = 'group107-builder'
    }

    stages {

        stage('Checkout') {
            steps {
                checkout scm

                script {
                    env.IMAGE_TAG = sh(
                        script: 'git rev-parse --short=12 HEAD',
                        returnStdout: true
                    ).trim()
                }
            }
        }

        stage('Terraform Validation') {
            steps {
                sh '''
                    terraform fmt -check -recursive terraform/

                    for directory in \
                        terraform/bootstrap/state \
                        terraform/bootstrap/iam \
                        terraform/environments/dev \
                        terraform/environments/prod
                    do
                        terraform -chdir="$directory" init \
                            -backend=false -input=false

                        terraform -chdir="$directory" validate
                    done
                '''
            }
        }

        stage('Terraform Security and Lint') {
            steps {
                sh '''
                    set -eu

                    echo "=== TFLint initialization ==="
                    tflint --init --config="$PWD/.tflint.hcl"

                    echo "=== TFLint validation ==="
                    tflint --recursive \
                        --chdir=terraform \
                        --config="$PWD/.tflint.hcl"

                    echo "=== Checkov security scan ==="
                    checkov \
                        --directory terraform/ \
                        --framework terraform \
                        --compact \
                        --quiet
                '''
            }
        }

        stage('Helm Validation') {
            steps {
                sh '''
                    for environment in dev prod
                    do
                        helm lint "$HELM_CHART" \
                            -f "$HELM_CHART/values-$environment.yaml"

                        helm template "$environment" "$HELM_CHART" \
                            -f "$HELM_CHART/values-$environment.yaml" \
                            > /dev/null
                    done
                    helm lint "$HELM_CHART" \
                        -f "$HELM_CHART/values-prod.yaml" \
                        -f "$HELM_CHART/values-oke-prod.yaml"

                    helm template prod "$HELM_CHART" \
                        -f "$HELM_CHART/values-prod.yaml" \
                        -f "$HELM_CHART/values-oke-prod.yaml" \
                        > /dev/null
                '''
            }
        }

        stage('Docker Build') {
            steps {
                sh '''
                    docker build \
                        --builder default \
                        --platform linux/amd64 \
                        -t "$IMAGE_NAME:$IMAGE_TAG" app/
                '''
            }
        }

        stage('Security Scan') {
            steps {
                sh '''
                    trivy image \
                        --severity HIGH,CRITICAL \
                        --exit-code 0 \
                        "$IMAGE_NAME:$IMAGE_TAG"
                '''
            }
        }

        stage('OCI Authentication') {
            when {
                expression {
                    params.DEPLOY_TARGET in ['OCIR', 'OKE']
                }
            }

            steps {
                withCredentials([
                    file(
                        credentialsId: 'oci-config',
                        variable: 'OCI_CONFIG_SECRET'
                    ),
                    file(
                        credentialsId: 'oci-api-key',
                        variable: 'OCI_API_KEY_SECRET'
                    )
                ]) {
                    sh '''
                        set +x
                        umask 077

                        OCI_TMP_DIR=$(mktemp -d)
                        trap 'rm -rf "$OCI_TMP_DIR"' EXIT

                        cp "$OCI_API_KEY_SECRET" "$OCI_TMP_DIR/api_key.pem"

                        sed "s|^key_file=.*|key_file=$OCI_TMP_DIR/api_key.pem|" \
                            "$OCI_CONFIG_SECRET" > "$OCI_TMP_DIR/config"

                        chmod 600 "$OCI_TMP_DIR/config" \
                                "$OCI_TMP_DIR/api_key.pem"

                        oci os ns get \
                            --config-file "$OCI_TMP_DIR/config" \
                            --profile JENKINS

                        echo "OCI authentication successful"
                    '''
                }
            }
        }

        stage('Publish to OCIR') {
            when {
                expression {
                    params.DEPLOY_TARGET in ['OCIR', 'OKE']
                }
            }

            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: 'ocir-credentials',
                        usernameVariable: 'OCIR_USERNAME',
                        passwordVariable: 'OCIR_TOKEN'
                    )
                ]) {
                    sh '''
                        set +x

                        export DOCKER_CONFIG="$(mktemp -d)"
                        trap 'rm -rf "$DOCKER_CONFIG"' EXIT

                        printf '%s' "$OCIR_TOKEN" | docker login \
                            "$OCIR_REGISTRY" \
                            --username "$OCIR_USERNAME" \
                            --password-stdin

                        docker buildx create \
                            --name "$BUILDX_BUILDER" \
                            --driver docker-container \
                            --use

                        docker buildx inspect --bootstrap

                        DEV_IMAGE="$OCIR_REGISTRY/$OCIR_NAMESPACE/$OCIR_DEV_REPO:$IMAGE_TAG"
                        PROD_IMAGE="$OCIR_REGISTRY/$OCIR_NAMESPACE/$OCIR_PROD_REPO:$IMAGE_TAG"

                        docker buildx build \
                            --platform linux/amd64,linux/arm64 \
                            --tag "$DEV_IMAGE" \
                            --tag "$PROD_IMAGE" \
                            --push app/

                        docker buildx imagetools inspect "$DEV_IMAGE"
                        docker buildx imagetools inspect "$PROD_IMAGE"
                    '''
                }
            }
        }

        stage('Load Image into Kind') {
            when {
                expression {
                    params.DEPLOY_TARGET == 'LOCAL'
                }
            }
            steps {
                sh '''
                    kind load docker-image \
                        "$IMAGE_NAME:$IMAGE_TAG" \
                        --name "$KIND_CLUSTER"
                '''
            }
        }

        stage('Deploy DEV') {
            when {
                expression {
                    params.DEPLOY_TARGET == 'LOCAL'
                }
            }
            steps {
                withCredentials([
                    file(
                        credentialsId: 'kind-kubeconfig',
                        variable: 'KUBECONFIG'
                    )
                ]) {
                    sh '''
                        helm upgrade --install dev "$HELM_CHART" \
                            --namespace dev \
                            --create-namespace \
                            -f "$HELM_CHART/values-dev.yaml" \
                            -f "$HELM_CHART/values-local.yaml" \
                            --set-string image.tag="$IMAGE_TAG" \
                            --wait --timeout 5m

                        kubectl get pods -n dev
                    '''
                }
            }
        }

        stage('Deploy OKE DEV') {
            when {
                expression {
                    params.DEPLOY_TARGET == 'OKE'
                }
            }

            steps {
                script {
                    deployOKE('dev')
                }
            }
        }

        stage('PROD Approval') {
            when {
                expression {
                    params.DEPLOY_TARGET in ['LOCAL', 'OKE'] &&
                    params.DEPLOY_PROD
                }
            }

            steps {
                timeout(time: 30, unit: 'MINUTES') {
                    input message: 'Approve deployment to PROD?',
                          ok: 'Deploy'
                }
            }
        }

        stage('Deploy PROD') {
            when {
                expression {
                    params.DEPLOY_TARGET == 'LOCAL' && params.DEPLOY_PROD
                }
            }

            steps {
                withCredentials([
                    file(
                        credentialsId: 'kind-kubeconfig',
                        variable: 'KUBECONFIG'
                    )
                ]) {
                    sh '''
                        helm upgrade --install prod "$HELM_CHART" \
                            --namespace prod \
                            --create-namespace \
                            -f "$HELM_CHART/values-prod.yaml" \
                            -f "$HELM_CHART/values-local.yaml" \
                            --set-string image.tag="$IMAGE_TAG" \
                            --wait --timeout 5m

                        kubectl get pods -n prod
                    '''
                }
            }
        }

        stage('Deploy OKE PROD') {
            when {
                expression {
                    params.DEPLOY_TARGET == 'OKE' &&
                    params.DEPLOY_PROD
                }
            }

            steps {
                script {
                    deployOKE('prod')
                }
            }
        }
    }

    post {
        success {
            echo 'Pipeline completed successfully'
        }

        failure {
            echo 'Pipeline failed. Check build logs.'
        }

        always {
            deleteDir()
        }
    }
}
