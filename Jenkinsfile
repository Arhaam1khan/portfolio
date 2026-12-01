pipeline {
    agent { label 'hybridops-linux' }

    options {
        timestamps()
        disableConcurrentBuilds()
        timeout(time: 45, unit: 'MINUTES')
        buildDiscarder(logRotator(numToKeepStr: '20', artifactNumToKeepStr: '10'))
        skipDefaultCheckout(true)
    }

    parameters {
        string(
            name: 'REPOSITORY_URL',
            defaultValue: 'https://github.com/Arhaam1khan/portfolio.git',
            description: 'Approved HYBRIDOPS portfolio repository (allowlisted)'
        )
        string(
            name: 'GIT_REF',
            defaultValue: 'main',
            description: 'Branch to build, for example main or hybridops/ci-bootstrap'
        )
    }

    environment {
        APPROVED_REPOSITORY = 'https://github.com/Arhaam1khan/portfolio.git'
        IMAGE_NAME = 'hybridops-portfolio'
        REPORT_DIR = 'reports'
    }

    stages {
        stage('Validate repository input') {
            steps {
                script {
                    if (params.REPOSITORY_URL?.trim() != env.APPROVED_REPOSITORY) {
                        error('Repository rejected: only the explicitly approved portfolio repository is allowed.')
                    }

                    def ref = params.GIT_REF?.trim()
                    if (!ref || !(ref ==~ /[A-Za-z0-9][A-Za-z0-9._\/-]{0,99}/) ||
                        ref.contains('..') || ref.contains('//') || ref.endsWith('/') ||
                        ref.endsWith('.lock') || ref.contains('@{')) {
                        error('Invalid Git reference. Use a normal branch name without traversal or shell metacharacters.')
                    }
                }
                sh 'mkdir -p reports'
            }
        }

        stage('Checkout approved source') {
            steps {
                dir('app') {
                    deleteDir()
                    checkout([
                        $class: 'GitSCM',
                        branches: [[name: "*/${params.GIT_REF}"]],
                        doGenerateSubmoduleConfigurations: false,
                        extensions: [[$class: 'CloneOption', shallow: true, depth: 1, noTags: true, honorRefspec: true]],
                        userRemoteConfigs: [[url: env.APPROVED_REPOSITORY]]
                    ])
                }
                script {
                    env.SHORT_SHA = sh(script: 'git -C app rev-parse --short=12 HEAD', returnStdout: true).trim()
                    env.IMAGE_REF = "${env.IMAGE_NAME}:${env.BUILD_NUMBER}-${env.SHORT_SHA}"
                }
                sh '''
                    set -eu
                    test -s app/package.json
                    test -s app/package-lock.json
                    test -s app/next.config.ts
                    node --version
                    npm --version
                    git --version
                    printf 'Checked out commit: %s\\n' "$SHORT_SHA"
                '''
            }
        }

        stage('Secret scanning - Gitleaks') {
            steps {
                sh '''
                    set -eu
                    gitleaks detect \
                      --source app \
                      --redact \
                      --report-format json \
                      --report-path reports/gitleaks.json
                '''
            }
        }

        stage('Filesystem scanning - Trivy') {
            steps {
                sh '''
                    set -eu
                    trivy fs \
                      --scanners vuln,misconfig,secret \
                      --severity HIGH,CRITICAL \
                      --exit-code 1 \
                      --format json \
                      --output reports/trivy-fs.json \
                      app
                '''
            }
        }

        stage('Install locked dependencies') {
            steps {
                dir('app') {
                    sh 'npm ci'
                }
            }
        }

        stage('Dependency audit - npm audit') {
            steps {
                dir('app') {
                    sh '''
                        set -eu
                        set +e
                        npm audit --audit-level=high --json > ../reports/npm-audit.json
                        audit_status=$?
                        set -e
                        if [ "$audit_status" -ne 0 ]; then
                            echo "npm audit failed or found high/critical vulnerabilities (exit ${audit_status})."
                            exit "$audit_status"
                        fi
                    '''
                }
            }
        }

        stage('Lint') {
            steps {
                dir('app') {
                    sh 'npm run lint'
                }
            }
        }

        stage('Build static portfolio') {
            steps {
                dir('app') {
                    sh '''
                        set -eu
                        npm run build
                        test -s out/index.html
                    '''
                }
            }
        }

        stage('Build immutable-tagged Docker image') {
            steps {
                sh '''
                    set -eu
                    DOCKER_BUILDKIT=1 docker build --pull --tag "$IMAGE_REF" app
                    docker image inspect "$IMAGE_REF" --format '{{.Id}}'
                '''
            }
        }

        stage('Container image scan - Trivy') {
            steps {
                sh '''
                    set -eu
                    trivy image \
                      --scanners vuln \
                      --severity HIGH,CRITICAL \
                      --exit-code 1 \
                      --format json \
                      --output reports/trivy-image.json \
                      "$IMAGE_REF"
                '''
            }
        }
    }

    post {
        always {
            archiveArtifacts(
                artifacts: 'reports/**,app/out/**',
                allowEmptyArchive: true,
                fingerprint: true
            )
        }
        success {
            echo "HYBRIDOPS CI passed. Built image: ${env.IMAGE_REF}"
            echo 'Image remains local on the trusted agent; deployment/publishing is a later gated stage.'
        }
        failure {
            echo 'HYBRIDOPS CI failed. Review the failed stage and archived reports before proceeding.'
        }
    }
}
