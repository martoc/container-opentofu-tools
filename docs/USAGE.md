# Usage

## Overview

This Docker image provides a containerised environment with OpenTofu and the tools used
beside it: validation, linting, security scanning, planning and applying. It is the image the
`nodals-ai/workflow-terraform` v1 pipelines run in, and the one to use locally so a laptop and
CI run the same binary.

It sits beside `martoc/terraform-tools`, which carries HashiCorp Terraform and is not changed
by this image.

## Installed Tools

| Tool | Version | Description |
|------|---------|-------------|
| **tofu** | 1.13.11 | OpenTofu, the infrastructure as code tool |
| **tflint** | 0.54.0 | Linter for finding errors and enforcing best practices |
| **checkov** | 3.2.495 | Static analysis for infrastructure-as-code security scanning |
| **azcopy** | 10.34.2 | Copies saved plans to and from the plan store in Azure Blob Storage |
| **jq**, **git**, **make**, **python3** | Alpine 3.21 packages | Used by the pipelines and by each repository's `Makefile` |

`tflint` and `checkov` are deliberately the same versions as in `martoc/terraform-tools`, so a
repository moving from one image to the other changes one thing: the binary.

## Quick Start

```bash
docker pull martoc/opentofu-tools:latest
```

## Examples

### Initialise against the committed lock file

`-lockfile=readonly` fails rather than changes `.terraform.lock.hcl`, so a provider is never
upgraded by accident:

```bash
docker run --rm -v $(pwd):/workspace -w /workspace martoc/opentofu-tools:latest \
  tofu init -lockfile=readonly
```

### Validate

```bash
docker run --rm -v $(pwd):/workspace -w /workspace martoc/opentofu-tools:latest tofu validate
```

### Format

```bash
docker run --rm -v $(pwd):/workspace -w /workspace martoc/opentofu-tools:latest tofu fmt -recursive
```

### Lint with TFLint

```bash
docker run --rm -v $(pwd):/workspace -w /workspace martoc/opentofu-tools:latest tflint
```

### Security Scanning with Checkov

```bash
docker run --rm -v $(pwd):/workspace -w /workspace martoc/opentofu-tools:latest checkov -d .
```

### Check the version a repository expects

A repository's `.opentofu-version` must equal the version in the image:

```bash
docker run --rm -v $(pwd):/workspace -w /workspace martoc/opentofu-tools:latest \
  sh -c 'test "$(tofu version -json | jq -r .terraform_version)" = "$(cat .opentofu-version)"'
```

## How downloads are verified

Nothing is installed unverified; a mismatch fails the build.

| Tool | Verified against |
|------|------------------|
| tofu | The release's own `tofu_<version>_SHA256SUMS` |
| tflint | The release's own `checksums.txt` |
| azcopy | A SHA-256 pinned per architecture in the `Dockerfile` (the project publishes no checksum file) |
| checkov | Version pinned; installed from PyPI by pip |

## Changing a version

1. Change the `ARG` in the `Dockerfile`. For azcopy, change both digests as well.
2. Update the tables in this file and in `README.md`.
3. Build both architectures locally and run each tool's version command before opening the
   pull request:

   ```bash
   for arch in amd64 arm64; do
     docker build --platform linux/${arch} -t opentofu-tools:test-${arch} .
     docker run --rm --platform linux/${arch} opentofu-tools:test-${arch} \
       sh -c 'tofu version; tflint --version; checkov --version; azcopy --version'
   done
   ```

An OpenTofu version change is a change to every infrastructure pipeline. Do not raise it
without a decision to do so.

## References

- [OpenTofu Documentation](https://opentofu.org/docs/)
- [TFLint Documentation](https://github.com/terraform-linters/tflint)
- [Checkov Documentation](https://www.checkov.io/)
- [AzCopy Documentation](https://learn.microsoft.com/azure/storage/common/storage-use-azcopy-v10)
