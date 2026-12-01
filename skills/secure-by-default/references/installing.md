# Installing scanners

`scan.sh` evaluates the project first (languages, manifests, IaC, artifacts) and needs only the matching tools: a JavaScript repo needs three, a Go repo six, a docs-only repo two. `scan.sh --plan` shows the list with reasons and installs nothing. When a real run exits 3 it prints `MISSING: <tools>`, a subset of that plan. Installing changes the user's machine, so:

1. Tell the user which tools, why the project needs each (from the plan), and where they install (`~/.local/bin`, or pipx for Python tools).
2. Wait for an explicit yes.
3. Run `bash <this-skill-dir>/scripts/install-tool.sh <tools>`.
4. Rescan.

## What the installer guarantees
- Resolves the **latest stable release** from the project's official GitHub releases (or PyPI via `pipx`, `go install ...@latest`).
- Downloads the release asset plus the project's published SHA-256 checksum file and **refuses to install on mismatch**.
- Never pipes a script into a shell.

The checksum comes from the same release, so it catches corruption and tampered mirrors but not a compromised upstream release. For stricter supply-chain checks, verify the project's signature or attestation (`cosign verify-blob`, `gh attestation verify`) when it publishes one.

## Not auto-installable
`go`, `docker`: tell the user to use the official installers (go.dev/dl, docs.docker.com/get-started/get-docker).

## Staying current
Re-running `install-tool.sh <tool>` upgrades to the latest release. If a tool prints "new version available" or its vulnerability database is stale, offer an upgrade. Tools like Trivy, Grype, and OSV-Scanner refresh their vulnerability data themselves on each run.

## Troubleshooting
- `error getting credentials ... docker-credential-...` while Trivy downloads its DB: the Docker config references a missing credential helper. Retry with `DOCKER_CONFIG=$(mktemp -d)`.
- `bandit` rejects `-f sarif`: it was installed without the extra. Reinstall with `install-tool.sh bandit`.
- Corporate proxy: set `HTTPS_PROXY` before running the installer and scanners.
- Windows: use WSL or Git Bash.
