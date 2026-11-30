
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
                withCredentials([
                    file(
                        credentialsId: 'oke-dev-kubeconfig',
                        variable: 'KUBECONFIG'
                    )
                ]) {
                    sh '''
                        helm upgrade --install dev "$HELM_CHART" \
                            --namespace dev \
                            --create-namespace \
                            -f "$HELM_CHART/values-dev.yaml" \
                            --set-string image.tag="$IMAGE_TAG" \
                            --wait --timeout 10m

                        kubectl get pods -n dev
                    '''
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
                withCredentials([
                    file(
                        credentialsId: 'oke-prod-kubeconfig',
                        variable: 'KUBECONFIG'
                    )
                ]) {
                    sh '''
                        helm upgrade --install prod "$HELM_CHART" \
                            --namespace prod \
                            --create-namespace \
                            -f "$HELM_CHART/values-prod.yaml" \
                            --set-string image.tag="$IMAGE_TAG" \
                            --wait --timeout 10m

                        kubectl get pods -n prod
                    '''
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
