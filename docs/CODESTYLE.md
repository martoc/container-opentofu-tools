# Code Style

## General Formatting

Code should be formatted using editorconfig. The configuration file is located at `.editorconfig` in the root of the repository.

### Key Guidelines

- Use 2 spaces for indentation in YAML and 4 in the Dockerfile, as `.editorconfig` sets
- Avoid trailing whitespace
- Ensure files end with a newline

## Dockerfile Best Practices

- Use multi-stage builds to reduce image size
- Pin specific versions for reproducibility
- Order instructions from least to most frequently changing
- Minimise the number of layers

## Commit Messages

Follow the [Conventional Commits](https://www.conventionalcommits.org/) specification:

- `feat:` for new features
- `fix:` for bug fixes
- `docs:` for documentation changes
- `chore:` for maintenance tasks

## Pull Requests

- Create feature branches from `main`
- Use descriptive branch names: `feat/description`, `fix/description`
- Ensure all CI checks pass before requesting review
