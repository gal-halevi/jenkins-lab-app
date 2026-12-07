pipeline {
    agent none

    options {
        buildDiscarder(logRotator(numToKeepStr: '20', artifactNumToKeepStr: '5'))
        timestamps()
        timeout(time: 3, unit: 'MINUTES')
        disableConcurrentBuilds()
        skipDefaultCheckout()
    }

    // Nightly full run, on main only. Every branch runs this Jenkinsfile, so other branches and PRs
    // get an empty spec (= no schedule). Jenkins saves triggers into the branch job when a build runs:
    // a change here takes effect after that branch's next build.
    triggers {
        cron(env.BRANCH_NAME == 'main' ? 'TZ=Asia/Jerusalem\nH 2 * * *' : '')
    }

    environment {
        PYTEST_REPORT = "reports/pytest-report.xml"
    }

    stages {
        stage('Build') {
            options {
                // The dockerfile agent reads ci/Dockerfile before any step runs, so the checkout must happen
                // first: the automatic checkout, not a step inside the container.
                skipDefaultCheckout(false)
            }
            agent {
                dockerfile {
                    filename 'Dockerfile'
                    dir 'ci'
                    label 'docker'
                    // Pip cache from the agent, so downloads survive between builds (the directory must exist
                    // and be owned by jenkins, or Docker creates it as root). HOME: the build's UID has no
                    // home directory in the image, and tools that write to ~ need one.
                    args '-v /home/jenkins/.cache/pip:/pip-cache -e PIP_CACHE_DIR=/pip-cache -e HOME=/tmp'
                }
            }
            stages {

                stage('Lint CI Scripts') {
                    steps {
                        sh 'ci/shellcheck.sh'
                    }
                }

                stage('Install Dependencies') {
                    steps {
                        sh 'ci/setup.sh'
                    }
                }

                stage('Version') {
                    steps {
                        script {
                            def version = sh(script: 'ci/version.sh', returnStdout: true).trim()
                            if (!version) {
                                error('ci/version.sh printed no version')
                            }
                            env.APP_VERSION = version

                            // A timer build is the nightly run: full test suite, marked in the build name.
                            def nightly = !currentBuild.getBuildCauses('hudson.triggers.TimerTrigger$TimerTriggerCause').isEmpty()
                            env.TEST_SUITE = nightly ? 'full' : 'fast'
                            currentBuild.displayName = "${version}${nightly ? ' nightly' : ''} #${env.BUILD_NUMBER}"
                        }
                    }
                }

                stage('Checks') {
                    failFast true
                    parallel {
                        stage('Lint') {
                            steps {
                                sh 'ci/lint.sh'
                            }
                        }
                        stage('Run Tests') {
                            steps {
                                sh 'ci/test.sh'
                            }
                            post {
                                always {
                                    junit testResults: "${env.PYTEST_REPORT}"
                                }
                            }
                        }
                        stage('Security') {
                            steps {
                                script {
                                    // ci/security.sh: 0 = clean, 3 = warnings only, anything else = failure
                                    def rc = sh(script: 'ci/security.sh', returnStatus: true)
                                    if (rc == 3) {
                                        unstable('Security findings below the blocking threshold: see the log and reports/')
                                    } else if (rc != 0) {
                                        error("Security checks failed (exit ${rc})")
                                    }
                                }
                            }
                            post {
                                always {
                                    // Empty allowed on purpose: if security.sh stops before writing a report
                                    // (e.g. jq missing), its own error already explains why.
                                    archiveArtifacts artifacts: 'reports/pip-audit-*.json,reports/bandit.json',
                                                     allowEmptyArchive: true
                                }
                            }
                        }
                    }
                }

                stage('Package') {
                    when {
                        anyOf {
                            branch 'main'
                            changeRequest()
                        }
                    }
                    steps {
                        sh 'ci/package.sh'
                        archiveArtifacts artifacts: "dist/**", fingerprint: true
                        stash name: 'verify', includes: 'dist/**,requirements.txt,.python-version,ci/verify.sh,ci/common.sh'
                    }
                }
            }
        }

        stage('Verify') {
            when {
                beforeAgent true
                anyOf {
                    branch 'main'
                    changeRequest()
                }
            }
            agent {
                docker {
                    // same base as ci/Dockerfile; update both together
                    image 'python:3.12-slim@sha256:5b5fe805d367f8f5a359ded6ab2652b7f9a206453ee6ee789c0045ba6ec15016'
                    label 'docker'
                    args '-v /home/jenkins/.cache/pip:/pip-cache -e PIP_CACHE_DIR=/pip-cache -e HOME=/tmp'
                }
            }
            steps {
                // Work in a subdirectory: deleting the workspace itself would delete the directory
                // the container has mounted, and the next sh step would never start.
                dir('verify') {
                    deleteDir()
                    unstash 'verify'
                    sh 'ci/verify.sh'
                }
            }
        }
    }
}
