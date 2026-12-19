pipeline {
    agent any

    options {
        disableConcurrentBuilds()
        timestamps()
        timeout(time: 10, unit: 'MINUTES')
    }

    environment {
        IMAGE_REPO    = 'docker.io/dddevops18/k8s-jenkins-demo'
        K8S_NAMESPACE = 'jenkins-demo'
    }

    stages {
        stage('Checkout & Tag') {
            steps {
                script {
                    def shortSha = sh(
                        script: 'git rev-parse --short HEAD',
                        returnStdout: true
                    ).trim()
                    env.IMAGE_TAG = "${env.BUILD_NUMBER}-${shortSha}"
                    echo "Target image: ${env.IMAGE_REPO}:${env.IMAGE_TAG}"
                }
            }
        }

        stage('Build Image') {
            steps {
                sh '''#!/usr/bin/env bash
                    set -euo pipefail
                    podman build \
                      --build-arg BUILD_TAG="${IMAGE_TAG}" \
                      -t "${IMAGE_REPO}:${IMAGE_TAG}" \
                      .
                '''
            }
        }

        stage('Push to Docker Hub') {
            steps {
                withCredentials([usernamePassword(
                    credentialsId: 'dockerhub-creds',
                    usernameVariable: 'DOCKER_USER',
                    passwordVariable: 'DOCKER_PASS'
                )]) {
                    sh '''#!/usr/bin/env bash
                        set -euo pipefail
                        AUTH_DIR="/tmp/podman-auth-${BUILD_NUMBER}"
                        rm -rf "${AUTH_DIR}"
                        umask 077
                        mkdir -m 700 "${AUTH_DIR}"
                        AUTH_FILE="${AUTH_DIR}/auth.json"
                        trap 'rm -rf "${AUTH_DIR}"' EXIT
                        printf '%s' "${DOCKER_PASS}" | podman login docker.io \
                          -u "${DOCKER_USER}" \
                          --password-stdin \
                          --authfile "${AUTH_FILE}"
                        podman push --authfile "${AUTH_FILE}" "${IMAGE_REPO}:${IMAGE_TAG}"
                    '''
                }
            }
        }

        stage('Deploy to Kubernetes') {
            steps {
                withCredentials([file(
                    credentialsId: 'k8s-jenkins-kubeconfig',
                    variable: 'KUBECONFIG'
                )]) {
                    sh '''#!/usr/bin/env bash
                        set -euo pipefail
                        sed "s|__IMAGE__|${IMAGE_REPO}:${IMAGE_TAG}|g" k8s/deployment.yaml | kubectl apply -f -
                        kubectl apply -f k8s/service.yaml
                        kubectl apply -f k8s/ingress.yaml
                        kubectl rollout status deployment/demo-web -n "${K8S_NAMESPACE}" --timeout=120s
                        kubectl get pods,svc,ingress -n "${K8S_NAMESPACE}"
                    '''
                }
            }
        }
    }

    post {
        always {
            sh '''#!/usr/bin/env bash
                rm -rf "/tmp/podman-auth-${BUILD_NUMBER}" || true
                if [ -n "${IMAGE_TAG:-}" ]; then
                    podman rmi "${IMAGE_REPO}:${IMAGE_TAG}" >/dev/null 2>&1 || true
                fi
            '''
        }
        success {
            echo "Deployed ${env.IMAGE_REPO}:${env.IMAGE_TAG} to namespace ${env.K8S_NAMESPACE}"
        }
        failure {
            echo "Pipeline failed — check the console output of the failed stage."
        }
    }
}
