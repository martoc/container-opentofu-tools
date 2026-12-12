# Usage

## Overview

This Docker image provides a containerised environment with OpenTofu and the tools used
beside it: validation, linting, security scanning, planning and applying. It is the image the
`nodals-ai/workflow-terraform` v1 pipelines run in, and the one to use locally so a laptop and
CI run the same binary.

It sits beside the `martoc/terraform-tools` image (repository `martoc/container-terraform-tools`), which carries HashiCorp Terraform and is not changed
by this image.

## Installed Tools

| Tool | Version | Description |
|------|---------|-------------|
| **tofu** | 1.13.11 | OpenTofu, the infrastructure as code tool |
| **tflint** | 0.54.0 | Linter for finding errors and enforcing best practices |
| **checkov** | 3.2.495 | Static analysis for infrastructure-as-code security scanning |
| **azcopy** | 10.34.2 | Copies saved plans to and from the plan store in Azure Blob Storage |
| **aws** | 2.22.10 (Alpine package) | The `kubernetes` and `helm` providers of EKS stacks authenticate with `aws eks get-token` |
| **az** | 2.94.1 | Azure CLI, for provider `exec` authentication and diagnosis |
| **gcloud** | 595.0.0 | Google Cloud CLI, likewise |
| **kubectl** | 1.37.4 | Diagnosis of cluster stacks |
| **helm** | 4.3.3 | Diagnosis of `helm_release` stacks |
| **jq**, **git**, **make**, **python3** | Alpine 3.21 packages | Used by the pipelines and by each repository's `Makefile` |

`tflint` and `checkov` are deliberately the same versions as in `martoc/terraform-tools`, so a
repository moving from one image to the other changes one thing: the binary.

### TFLint rule sets

The rule sets the stack repositories pin in `.tflint.hcl` (`terraform`, `aws`, `azurerm`,
`google`) are in the image, under `/opt/tflint/plugins`, which `TFLINT_PLUGIN_DIR` points at.
The versions are listed in `tflint-rule-sets.txt`. `tflint --init` then finds them and
downloads nothing, in CI and locally. Without them it asks the GitHub API on every run and is
refused with `403 API rate limit exceeded` once the caller's address has used its hourly
allowance.

A repository pinning a version that is not in the list still works: `tflint --init` fetches
that one from GitHub as before. To bake a new version in, add a line to
`tflint-rule-sets.txt` and release the image.

## Quick Start

```bash
docker pull ghcr.io/martoc/opentofu-tools:latest
```

## Examples

### Initialise against the committed lock file

`-lockfile=readonly` fails rather than changes `.terraform.lock.hcl`, so a provider is never
upgraded by accident:

```bash
docker run --rm -v $(pwd):/workspace -w /workspace ghcr.io/martoc/opentofu-tools:latest \
  tofu init -lockfile=readonly
```

### Validate

```bash
docker run --rm -v $(pwd):/workspace -w /workspace ghcr.io/martoc/opentofu-tools:latest tofu validate
```

### Format

```bash
docker run --rm -v $(pwd):/workspace -w /workspace ghcr.io/martoc/opentofu-tools:latest tofu fmt -recursive
```

### Lint with TFLint

```bash
docker run --rm -v $(pwd):/workspace -w /workspace ghcr.io/martoc/opentofu-tools:latest tflint
```

### Security Scanning with Checkov

```bash
docker run --rm -v $(pwd):/workspace -w /workspace ghcr.io/martoc/opentofu-tools:latest checkov -d .
```

### Check the version a repository expects

A repository's `.opentofu-version` must equal the version in the image:

```bash
docker run --rm -v $(pwd):/workspace -w /workspace ghcr.io/martoc/opentofu-tools:latest \
  sh -c 'test "$(tofu version -json | jq -r .terraform_version)" = "$(cat .opentofu-version)"'
```

## How downloads are verified

Nothing is installed unverified; a mismatch fails the build.

| Tool | Verified against |
|------|------------------|
| tofu | The release's own `tofu_<version>_SHA256SUMS` |
| tflint | The release's own `checksums.txt` |
| tflint rule sets | Each release's own `checksums.txt` |
| azcopy | A SHA-256 pinned per architecture in the `Dockerfile` (the project publishes no checksum file) |
| checkov | Version pinned; installed from PyPI by pip |
| kubectl | The release's own `.sha256` |
| helm | The release's own `.sha256sum` |
| gcloud | A SHA-256 pinned per architecture in the `Dockerfile` (no checksum file is published beside the archive) |
| az | Version pinned; installed from PyPI by pip into its own virtual environment, `/opt/az` |
| aws | Alpine's signed package; the version is whatever Alpine 3.21 carries |

## Changing a version

1. Change the `ARG` in the `Dockerfile`. For azcopy and gcloud, change both digests as well.
2. Update the tables in this file and in `README.md`.
3. Build both architectures locally and run each tool's version command before opening the
   pull request:

   ```bash
   for arch in amd64 arm64; do
     docker build --platform linux/${arch} -t opentofu-tools:test-${arch} .
     docker run --rm --platform linux/${arch} opentofu-tools:test-${arch} \
       sh -c 'tofu version; tflint --version; checkov --version; azcopy --version; \
              aws --version; az version; gcloud version; kubectl version --client; helm version'
   done
   ```

An OpenTofu version change is a change to every infrastructure pipeline. Do not raise it
without a decision to do so.

## References

- [OpenTofu Documentation](https://opentofu.org/docs/)
- [TFLint Documentation](https://github.com/terraform-linters/tflint)
- [Checkov Documentation](https://www.checkov.io/)
- [AzCopy Documentation](https://learn.microsoft.com/azure/storage/common/storage-use-azcopy-v10)

## The cloud and cluster CLIs

`aws`, `az`, `gcloud`, `kubectl` and `helm` are in the image so that **one image runs every
stack**: a provider that authenticates by running a command (`exec` in a `kubernetes` or
`helm` provider block) finds that command here.

They are not how the pipelines log in. `iac-service.yml` and `iac-deployment.yml` exchange
the job's OIDC token natively and call none of them.

The price is size: the image is far larger than `martoc/terraform-tools`, and every job
pulls it. That was accepted in preference to keeping a slim and a full image in step.

## The image runs as root

No `USER` is set, on purpose. GitHub Actions requires a job container to run as root: the
runner mounts the workspace and its own tooling into the container and writes to them as
root, and a non-root image fails at checkout. The cloud credentials a job holds are
short-lived OIDC tokens scoped to that job.
