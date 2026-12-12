FROM alpine:3.21 AS build

ARG TARGETARCH
ARG TOFU_VERSION=1.13.11
ARG TFLINT_VERSION=0.54.0
ARG AZCOPY_VERSION=10.34.2
# azcopy publishes no checksum file, so the digests are pinned here, one per
# architecture. Update both together with AZCOPY_VERSION.
ARG AZCOPY_SHA256_AMD64=36c875841adf5122fced85a1e6d2cf7ba6ea9a44897226bd4121609b57dd16b9
ARG AZCOPY_SHA256_ARM64=feb9f59e8a7ce701d2ec9521b85176a243a095525bebab34d7bc240e76620fcc

ARG KUBECTL_VERSION=1.37.4
ARG HELM_VERSION=4.3.3
ARG GCLOUD_VERSION=595.0.0
# Google publishes no checksum file beside the archive, so the digests are pinned here, one
# per architecture. Update both together with GCLOUD_VERSION.
ARG GCLOUD_SHA256_AMD64=74261a128caf8741c2b6aefff463cc452d2d39c0ece612b8d105a50526853134
ARG GCLOUD_SHA256_ARM64=3b18e6179c79ec5b29b8adc4b8b4084f80c2d59cdd2d438bcc3cd0f960808895
ARG AZURE_CLI_VERSION=2.94.1

WORKDIR /tmp/build

# OpenTofu: the archive must match the release's own SHA256SUMS or the build fails.
RUN wget -q https://github.com/opentofu/opentofu/releases/download/v${TOFU_VERSION}/tofu_${TOFU_VERSION}_linux_${TARGETARCH}.zip && \
    wget -q https://github.com/opentofu/opentofu/releases/download/v${TOFU_VERSION}/tofu_${TOFU_VERSION}_SHA256SUMS && \
    grep " tofu_${TOFU_VERSION}_linux_${TARGETARCH}.zip\$" tofu_${TOFU_VERSION}_SHA256SUMS | sha256sum -c - && \
    unzip -q tofu_${TOFU_VERSION}_linux_${TARGETARCH}.zip tofu && \
    mv tofu /usr/bin/tofu && \
    chmod +x /usr/bin/tofu

# TFLint: same version as martoc/terraform-tools, verified against its checksums.txt.
RUN wget -q https://github.com/terraform-linters/tflint/releases/download/v${TFLINT_VERSION}/tflint_linux_${TARGETARCH}.zip && \
    wget -q https://github.com/terraform-linters/tflint/releases/download/v${TFLINT_VERSION}/checksums.txt && \
    grep " tflint_linux_${TARGETARCH}.zip\$" checksums.txt | sha256sum -c - && \
    unzip -q tflint_linux_${TARGETARCH}.zip tflint && \
    mv tflint /usr/bin/tflint && \
    chmod +x /usr/bin/tflint

# TFLint rule sets, each verified against its release's checksums.txt. `tflint --init` asks
# the GitHub API for a rule set it does not find, and that request is refused when the
# caller's address has used its hourly allowance; with the pinned versions already in the
# plugin directory it asks for nothing.
COPY tflint-rule-sets.txt .
RUN grep -Ev '^(#|$)' tflint-rule-sets.txt | while read -r name version; do \
      base="https://github.com/terraform-linters/tflint-ruleset-${name}/releases/download/v${version}" && \
      dir="/opt/tflint/plugins/github.com/terraform-linters/tflint-ruleset-${name}/${version}" && \
      mkdir -p "${dir}" rs && cd rs && \
      wget -q "${base}/tflint-ruleset-${name}_linux_${TARGETARCH}.zip" && \
      wget -q "${base}/checksums.txt" && \
      grep " tflint-ruleset-${name}_linux_${TARGETARCH}.zip\$" checksums.txt | sha256sum -c - && \
      unzip -q "tflint-ruleset-${name}_linux_${TARGETARCH}.zip" -d "${dir}" && \
      chmod +x "${dir}/tflint-ruleset-${name}" && \
      cd .. && rm -rf rs || exit 1; \
    done && \
    test "$(find /opt/tflint/plugins -type f -name 'tflint-ruleset-*' | wc -l)" -eq "$(grep -Evc '^(#|$)' tflint-rule-sets.txt)"

# azcopy: reads and writes the plan store.
RUN if [ "${TARGETARCH}" = "arm64" ]; then AZCOPY_SHA256="${AZCOPY_SHA256_ARM64}"; else AZCOPY_SHA256="${AZCOPY_SHA256_AMD64}"; fi && \
    wget -q https://github.com/Azure/azure-storage-azcopy/releases/download/v${AZCOPY_VERSION}/azcopy_linux_${TARGETARCH}_${AZCOPY_VERSION}.tar.gz && \
    echo "${AZCOPY_SHA256}  azcopy_linux_${TARGETARCH}_${AZCOPY_VERSION}.tar.gz" | sha256sum -c - && \
    tar -xzf azcopy_linux_${TARGETARCH}_${AZCOPY_VERSION}.tar.gz && \
    mv azcopy_linux_${TARGETARCH}_${AZCOPY_VERSION}/azcopy /usr/bin/azcopy && \
    chmod +x /usr/bin/azcopy

# kubectl: verified against the release's own .sha256.
RUN wget -q https://dl.k8s.io/release/v${KUBECTL_VERSION}/bin/linux/${TARGETARCH}/kubectl && \
    echo "$(wget -q -O - https://dl.k8s.io/release/v${KUBECTL_VERSION}/bin/linux/${TARGETARCH}/kubectl.sha256)  kubectl" | sha256sum -c - && \
    mv kubectl /usr/bin/kubectl && \
    chmod +x /usr/bin/kubectl

# Helm: verified against the release's own .sha256sum.
RUN wget -q https://get.helm.sh/helm-v${HELM_VERSION}-linux-${TARGETARCH}.tar.gz && \
    wget -q https://get.helm.sh/helm-v${HELM_VERSION}-linux-${TARGETARCH}.tar.gz.sha256sum && \
    sha256sum -c helm-v${HELM_VERSION}-linux-${TARGETARCH}.tar.gz.sha256sum && \
    tar -xzf helm-v${HELM_VERSION}-linux-${TARGETARCH}.tar.gz && \
    mv linux-${TARGETARCH}/helm /usr/bin/helm && \
    chmod +x /usr/bin/helm

# Google Cloud CLI: the archive without its bundled Python (the image's own is used) and
# without the component updater's backup copy.
RUN if [ "${TARGETARCH}" = "arm64" ]; then GCLOUD_ARCH=arm; GCLOUD_SHA256="${GCLOUD_SHA256_ARM64}"; else GCLOUD_ARCH=x86_64; GCLOUD_SHA256="${GCLOUD_SHA256_AMD64}"; fi && \
    wget -q https://dl.google.com/dl/cloudsdk/channels/rapid/downloads/google-cloud-cli-${GCLOUD_VERSION}-linux-${GCLOUD_ARCH}.tar.gz && \
    echo "${GCLOUD_SHA256}  google-cloud-cli-${GCLOUD_VERSION}-linux-${GCLOUD_ARCH}.tar.gz" | sha256sum -c - && \
    mkdir -p /opt && \
    tar -xzf google-cloud-cli-${GCLOUD_VERSION}-linux-${GCLOUD_ARCH}.tar.gz -C /opt && \
    rm -rf /opt/google-cloud-sdk/platform/bundledpythonunix /opt/google-cloud-sdk/.install/.backup && \
    find /opt/google-cloud-sdk -name __pycache__ -type d -prune -exec rm -rf {} +

# Azure CLI: in its own virtual environment, so that its dependencies and checkov's never
# have to agree. Built here because some of them compile; only the result is copied.
RUN apk add --no-cache python3 py3-pip gcc musl-dev python3-dev libffi-dev openssl-dev linux-headers cargo make && \
    python3 -m venv /opt/az && \
    /opt/az/bin/pip install --no-cache-dir azure-cli==${AZURE_CLI_VERSION} && \
    find /opt/az -name __pycache__ -type d -prune -exec rm -rf {} +

FROM alpine:3.21

# gcompat: azcopy is linked against glibc.
# aws-cli: the kubernetes and helm providers of the EKS stacks authenticate by running
# `aws eks get-token`. Alpine's own build of version 2, which is linked against musl.
RUN apk add --no-cache git make python3 py3-pip jq gcompat aws-cli libffi openssl bash

# checkov in its own virtual environment, so that pip never touches the system Python:
# Alpine's aws-cli package lives there with the exact libraries it was built against.
RUN python3 -m venv /opt/checkov && \
    /opt/checkov/bin/pip install --no-cache-dir checkov==3.2.495 && \
    find /opt/checkov -name __pycache__ -type d -prune -exec rm -rf {} + && \
    ln -s /opt/checkov/bin/checkov /usr/bin/checkov

COPY --from=build /usr/bin/tflint /usr/bin/tflint
COPY --from=build /opt/tflint/plugins /opt/tflint/plugins
COPY --from=build /usr/bin/tofu /usr/bin/tofu
COPY --from=build /usr/bin/azcopy /usr/bin/azcopy
COPY --from=build /usr/bin/kubectl /usr/bin/kubectl
COPY --from=build /usr/bin/helm /usr/bin/helm
COPY --from=build /opt/google-cloud-sdk /opt/google-cloud-sdk
COPY --from=build /opt/az /opt/az

# The cloud CLIs are for the providers' exec authentication and for diagnosis. The pipelines'
# own logins stay OIDC-native and call none of them.
ENV CLOUDSDK_PYTHON=/usr/bin/python3 \
    TFLINT_PLUGIN_DIR=/opt/tflint/plugins \
    CLOUDSDK_CORE_DISABLE_PROMPTS=1 \
    CLOUDSDK_COMPONENT_MANAGER_DISABLE_UPDATE_CHECK=1 \
    AZURE_CORE_COLLECT_TELEMETRY=false \
    PATH=/opt/google-cloud-sdk/bin:${PATH}
RUN ln -s /opt/az/bin/az /usr/bin/az

# Smoke test: the build fails, on each architecture, if any tool cannot start. A binary can
# be present and still broken at run time (azcopy without gcompat is one), and nothing else
# runs the image before it is published.
RUN tofu version && \
    tflint --version && \
    checkov --version && \
    azcopy --version && \
    aws --version && \
    az version && \
    gcloud version && \
    kubectl version --client && \
    helm version --short
