# CLAUDE.md

Guidance for Claude Code when working in this repository.

## What this is

The container image `ghcr.io/martoc/opentofu-tools`: OpenTofu plus tflint, checkov, azcopy, the three
cloud CLIs, kubectl and helm on
Alpine. It is what the `nodals-ai/workflow-terraform` `iac-*` pipelines run in. The repository is
one `Dockerfile`; there is no application code and no build system beyond Docker.

`martoc/container-terraform-tools` is the HashiCorp Terraform sibling. Keep the two apart: do
not add Terraform here or OpenTofu there.

## Rules

- **The OpenTofu version is not raised casually.** Every infrastructure repository pins the
  same version in `.opentofu-version` and CI fails when the two differ, so a bump here is a
  change to every pipeline.
- **Every download is verified.** tofu against its release `SHA256SUMS`, tflint against its
  `checksums.txt`, kubectl and helm against their releases' checksum files, azcopy and gcloud
  against the per-architecture digests in the `Dockerfile`. Never add
  a tool that is fetched and installed unchecked.
- **The two pip installs are the exception.** checkov and the Azure CLI are pinned by
  version, but their dependencies are resolved at build time and are not hash-pinned, so two
  builds of the same commit can differ. A hash-locked constraints file per architecture is
  the fix and has not been done.
- **The tflint rule sets are baked in** (`tflint-rule-sets.txt`, one `<name> <version>` per
  line, installed under `/opt/tflint/plugins`, `TFLINT_PLUGIN_DIR`). They must cover every
  version a stack repository pins in `.tflint.hcl`: a missing one is not an error, it is
  silently downloaded at run time, which is the rate-limited request this exists to avoid.
- **tflint and checkov track `container-terraform-tools`.** They are the same versions on
  purpose, so a repository changing image changes only the binary.
- **The cloud CLIs are there for provider `exec` authentication, not for pipeline logins.**
  Do not add an `az login`, `gcloud auth` or `aws configure` step to a workflow because the
  binary is available; the pipelines stay OIDC-native.
- **Nothing is pip-installed into the system Python.** checkov (`/opt/checkov`) and the Azure
  CLI (`/opt/az`) each have their own virtual environment. The system Python belongs to
  Alpine's `aws-cli` package and the libraries it was built against.
- **gcloud uses the image's Python** (`CLOUDSDK_PYTHON`); its bundled one is removed, and the
  component updater is off - the version is the `ARG`, changed by a pull request.
- **azcopy needs `gcompat`.** It is linked against glibc; removing the package breaks it at
  run time, not at build time.
- When a version changes, update the tables in `README.md` and `docs/USAGE.md` in the same
  pull request.

## Checking a change

Build both architectures and run each tool before opening a pull request — the commands are
in [docs/USAGE.md](docs/USAGE.md#changing-a-version).

## Releasing

`.github/workflows/main.yml` calls `martoc/workflow-container-image`. A merge to `main` tags
the commit from its Conventional Commit message, builds `linux/amd64` and `linux/arm64`, and
pushes to the GitHub Container Registry as `ghcr.io/martoc/opentofu-tools`, using the
workflow's own token (`packages: write`). There is no registry secret, and it is not
published to Docker Hub.
