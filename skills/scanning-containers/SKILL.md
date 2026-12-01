---
name: scanning-containers
description: Use when writing or changing a Dockerfile or docker-compose file, building a container image, or verifying an image for OS and library vulnerabilities before deploy.
---

# Scanning Containers

**REQUIRED BACKGROUND:** `secure-by-default` (gate, exit codes, install policy).

## Run

```bash
# Dockerfile and compose misconfigurations (runs automatically from the project root)
bash <secure-by-default-dir>/scripts/scan.sh

# Built image: OS packages and app libraries
docker build -t app:test .
bash <secure-by-default-dir>/scripts/scan.sh --skip-code --image app:test
```

`--image` ignores vulnerabilities with no available fix, since nothing can be done about them yet. Add `--include-unfixed` to see them and report the count to the user. Trivy also scans images from a registry reference when no Docker daemon is running.

Optional Dockerfile lint: `hadolint Dockerfile` (`install-tool.sh hadolint`).

## Dockerfile defaults

- Minimal pinned base (`-slim`, distroless, or alpine) by version tag, ideally by digest. Never `latest`.
- Multi-stage build: compilers and build tools stay out of the final image.
- `USER` set to a non-root user; `COPY --chown`.
- No secrets in `ARG`, `ENV`, or layers. Use build secrets (`RUN --mount=type=secret`).
- `HEALTHCHECK`, no `ADD` of remote URLs, no `curl | sh`.

## Fix order

Base image upgrade first (clears most OS findings), then app libraries, then Dockerfile hygiene. Rebuild and rescan after each.

If Trivy fails with `error getting credentials`, see Troubleshooting in `secure-by-default/references/installing.md`.
