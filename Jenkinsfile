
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

        stage('Load Image into Kind') {
            steps {
                sh '''
                    kind load docker-image \
                        "$IMAGE_NAME:$IMAGE_TAG" \
                        --name "$KIND_CLUSTER"
                '''
            }
        }

        stage('Deploy DEV') {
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

        stage('PROD Approval') {
            when {
                expression {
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
                    params.DEPLOY_PROD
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
