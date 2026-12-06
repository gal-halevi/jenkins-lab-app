# CI toolbox for the Build stage: Python + the tools ci/*.sh call (git, jq, shellcheck).
# Python packages are NOT installed here: ci/setup.sh installs the lock at build time.
# Base pinned by multi-arch index digest; update it deliberately (docker buildx imagetools inspect).
FROM python:3.12-slim@sha256:5b5fe805d367f8f5a359ded6ab2652b7f9a206453ee6ee789c0045ba6ec15016

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      git \
      jq \
      shellcheck \
 && rm -rf /var/lib/apt/lists/*
