FROM alpine:3.21 AS build

ARG TARGETARCH
ARG TOFU_VERSION=1.13.11
ARG TFLINT_VERSION=0.54.0
ARG AZCOPY_VERSION=10.34.2
# azcopy publishes no checksum file, so the digests are pinned here, one per
# architecture. Update both together with AZCOPY_VERSION.
ARG AZCOPY_SHA256_AMD64=36c875841adf5122fced85a1e6d2cf7ba6ea9a44897226bd4121609b57dd16b9
ARG AZCOPY_SHA256_ARM64=feb9f59e8a7ce701d2ec9521b85176a243a095525bebab34d7bc240e76620fcc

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

# azcopy: reads and writes the plan store.
RUN if [ "${TARGETARCH}" = "arm64" ]; then AZCOPY_SHA256="${AZCOPY_SHA256_ARM64}"; else AZCOPY_SHA256="${AZCOPY_SHA256_AMD64}"; fi && \
    wget -q https://github.com/Azure/azure-storage-azcopy/releases/download/v${AZCOPY_VERSION}/azcopy_linux_${TARGETARCH}_${AZCOPY_VERSION}.tar.gz && \
    echo "${AZCOPY_SHA256}  azcopy_linux_${TARGETARCH}_${AZCOPY_VERSION}.tar.gz" | sha256sum -c - && \
    tar -xzf azcopy_linux_${TARGETARCH}_${AZCOPY_VERSION}.tar.gz && \
    mv azcopy_linux_${TARGETARCH}_${AZCOPY_VERSION}/azcopy /usr/bin/azcopy && \
    chmod +x /usr/bin/azcopy

FROM alpine:3.21

# gcompat: azcopy is linked against glibc.
RUN apk add --no-cache git make python3 py3-pip jq gcompat

RUN pip3 install --break-system-packages checkov==3.2.495

COPY --from=build /usr/bin/tflint /usr/bin/tflint
COPY --from=build /usr/bin/tofu /usr/bin/tofu
COPY --from=build /usr/bin/azcopy /usr/bin/azcopy
