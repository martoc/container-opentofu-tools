[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

# container-opentofu-tools

Docker image with OpenTofu tools for validation, linting, security scanning, planning and
applying. Includes tofu, tflint, checkov and azcopy, and the AWS, Azure and Google Cloud
CLIs with kubectl and helm, so one image runs every stack.

It sits beside [`container-terraform-tools`](https://github.com/martoc/container-terraform-tools)
(HashiCorp Terraform) and `container-cloudformation-tools`; neither is changed by it.

## Features

- OpenTofu validation, formatting, plan and apply
- Static analysis and linting with TFLint
- Infrastructure security scanning with Checkov
- AzCopy for the saved-plan store in Azure Blob Storage
- Every download verified against a checksum at build time
- Multi-architecture support (amd64, arm64)
- Lightweight Alpine-based image

## Quick Start

```bash
docker pull ghcr.io/martoc/opentofu-tools:latest

# Validate configuration
docker run --rm -v $(pwd):/workspace -w /workspace ghcr.io/martoc/opentofu-tools:latest tofu validate

# Lint with tflint
docker run --rm -v $(pwd):/workspace -w /workspace ghcr.io/martoc/opentofu-tools:latest tflint

# Security scan
docker run --rm -v $(pwd):/workspace -w /workspace ghcr.io/martoc/opentofu-tools:latest checkov -d .
```

## Documentation

- [Usage Guide](./docs/USAGE.md) - Detailed usage instructions and examples
- [Code Style](./docs/CODESTYLE.md) - Code style guidelines for contributors

## Installed Tools

| Tool | Version | Purpose |
|------|---------|---------|
| tofu | 1.13.11 | Infrastructure as code |
| tflint | 0.54.0 | Linting |
| tflint rule sets | see `tflint-rule-sets.txt` | Baked in, so `tflint --init` downloads nothing |
| checkov | 3.2.495 | Security scanning |
| azcopy | 10.34.2 | Saved-plan store access |
| aws | 2.22.10 | Provider `exec` authentication (EKS) |
| az | 2.94.1 | Azure CLI |
| gcloud | 595.0.0 | Google Cloud CLI |
| kubectl | 1.37.4 | Cluster diagnosis |
| helm | 4.3.3 | Release diagnosis |

## Licence

This project is licenced under the MIT Licence - see the [LICENSE](LICENSE) file for details.
