FROM jenkins/inbound-agent:jdk21

USER root

ARG TERRAFORM_VERSION=1.17.2
ARG HELM_VERSION=4.3.2
ARG KUBECTL_VERSION=1.34.0
ARG OCI_CLI_VERSION=3.97.1
ARG TFLINT_VERSION=0.66.0
ARG CHECKOV_VERSION=3.4.12

RUN apt-get update && apt-get install -y \
    curl \
    wget \
    unzip \
    git \
    jq \
    ca-certificates \
    python3 \
    python3-venv \
    gnupg \
    && rm -rf /var/lib/apt/lists/*

# Terraform
RUN curl -fsSL \
    https://releases.hashicorp.com/terraform/${TERRAFORM_VERSION}/terraform_${TERRAFORM_VERSION}_linux_amd64.zip \
    -o /tmp/terraform.zip \
    && unzip /tmp/terraform.zip -d /usr/local/bin \
    && rm /tmp/terraform.zip

# Helm
RUN curl -fsSL \
    https://get.helm.sh/helm-v${HELM_VERSION}-linux-amd64.tar.gz \
    | tar -xz -C /tmp \
    && mv /tmp/linux-amd64/helm /usr/local/bin/helm \
    && rm -rf /tmp/linux-amd64

# kubectl
RUN curl -fsSL \
    https://dl.k8s.io/release/v${KUBECTL_VERSION}/bin/linux/amd64/kubectl \
    -o /usr/local/bin/kubectl \
    && chmod +x /usr/local/bin/kubectl

# OCI CLI
RUN python3 -m venv /opt/oci-cli \
    && /opt/oci-cli/bin/pip install --no-cache-dir \
    oci-cli==${OCI_CLI_VERSION} \
    && ln -s /opt/oci-cli/bin/oci /usr/local/bin/oci


# Docker CLI and Buildx
RUN install -m 0755 -d /etc/apt/keyrings \
    && curl -fsSL https://download.docker.com/linux/debian/gpg \
       -o /etc/apt/keyrings/docker.asc \
    && chmod a+r /etc/apt/keyrings/docker.asc \
    && echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/debian $(. /etc/os-release && echo "$VERSION_CODENAME") stable" \
       > /etc/apt/sources.list.d/docker.list \
    && apt-get update \
    && apt-get install -y --no-install-recommends \
       docker-ce-cli=5:29.10.1-1~debian.13~trixie docker-buildx-plugin=0.39.1-1~debian.13~trixie \
    && rm -rf /var/lib/apt/lists/*

# Trivy
RUN curl -fsSL https://aquasecurity.github.io/trivy-repo/deb/public.key \
    -o /tmp/trivy.key \
    && gpg --dearmor -o /etc/apt/keyrings/trivy.gpg /tmp/trivy.key \
    && chmod a+r /etc/apt/keyrings/trivy.gpg \
    && echo "deb [signed-by=/etc/apt/keyrings/trivy.gpg] https://aquasecurity.github.io/trivy-repo/deb generic main" \
       > /etc/apt/sources.list.d/trivy.list \
    && apt-get update \
    && apt-get install -y --no-install-recommends trivy=0.76.2 \
    && rm -rf /var/lib/apt/lists/* /tmp/trivy.key


# Kind CLI
ARG KIND_VERSION=0.30.0

RUN curl -fsSL \
    https://kind.sigs.k8s.io/dl/v${KIND_VERSION}/kind-linux-amd64 \
    -o /usr/local/bin/kind \
    && chmod +x /usr/local/bin/kind


# kubectl for OCI OKE
ARG OKE_KUBECTL_VERSION=1.36.4

RUN curl -fsSL \
    https://dl.k8s.io/release/v${OKE_KUBECTL_VERSION}/bin/linux/amd64/kubectl \
    -o /usr/local/bin/kubectl-oke \
    && chmod +x /usr/local/bin/kubectl-oke

# TFLint
RUN curl -fsSL \
    https://github.com/terraform-linters/tflint/releases/download/v${TFLINT_VERSION}/tflint_linux_amd64.zip \
    -o /tmp/tflint.zip \
    && unzip /tmp/tflint.zip -d /usr/local/bin \
    && chmod +x /usr/local/bin/tflint \
    && rm /tmp/tflint.zip

# Checkov
RUN python3 -m venv /opt/checkov \
    && /opt/checkov/bin/pip install --no-cache-dir \
       checkov==${CHECKOV_VERSION} \
    && ln -s /opt/checkov/bin/checkov /usr/local/bin/checkov

USER jenkins
