# Usage

## Overview

This Docker image provides a containerised environment with Terraform tools for validation, linting, and security scanning.

## Installed Tools

| Tool | Version | Description |
|------|---------|-------------|
| **terraform** | 1.14.0 | Infrastructure as code tool for building, changing, and versioning infrastructure |
| **tflint** | 0.54.0 | Terraform linter for finding errors and enforcing best practices |
| **checkov** | 3.2.495 | Static code analysis tool for infrastructure-as-code security scanning |

## Quick Start

Pull the image from Docker Hub:

```bash
docker pull martoc/opentofu-tools:latest
```

## Examples

### Validate Terraform Configuration

Run tofu validate:

```bash
docker run --rm -v $(pwd):/workspace -w /workspace martoc/opentofu-tools:latest tofu validate
```

### Initialise Terraform

Run tofu init:

```bash
docker run --rm -v $(pwd):/workspace -w /workspace martoc/opentofu-tools:latest tofu init
```

### Format Terraform Files

Run tofu fmt:

```bash
docker run --rm -v $(pwd):/workspace -w /workspace martoc/opentofu-tools:latest tofu fmt -recursive
```

### Lint with TFLint

Run tflint:

```bash
docker run --rm -v $(pwd):/workspace -w /workspace martoc/opentofu-tools:latest tflint
```

### Security Scanning with Checkov

Run checkov for security analysis:

```bash
docker run --rm -v $(pwd):/workspace -w /workspace martoc/opentofu-tools:latest checkov -d .
```

## References

- [Terraform Documentation](https://developer.hashicorp.com/terraform/docs)
- [TFLint Documentation](https://github.com/terraform-linters/tflint)
- [Checkov Documentation](https://www.checkov.io/)
