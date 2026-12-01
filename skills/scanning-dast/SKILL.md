---
name: scanning-dast
description: Use when a web app or API is deployed or running locally and needs dynamic testing for runtime issues such as missing security headers, insecure cookies, injection, or exposed endpoints.
---

# Scanning Running Apps (DAST)

**REQUIRED BACKGROUND:** `secure-by-default` (gate, exit codes, install policy).

## Authorization first

DAST sends attack traffic. Before any run, ask the user to confirm they own the target or have written permission to test it. Never scan third-party hosts. Prefer staging; confirm before touching production. `scan.sh` refuses `--url` without `--authorized`, so pass that flag only after the user says yes.

## Run

Needs Docker (official image `ghcr.io/zaproxy/zaproxy:stable`).

```bash
# Passive baseline: spider plus passive rules, safe for most environments
bash <secure-by-default-dir>/scripts/scan.sh --skip-code --url https://staging.example.com --authorized

# Active attack scan: can create, change, or delete data. Staging with disposable data only
bash <secure-by-default-dir>/scripts/scan.sh --skip-code --url https://staging.example.com --authorized --active
```

An app on the host machine is reachable from the container as `http://host.docker.internal:PORT`, not `localhost`.

## Coverage limits

The baseline scan does not log in. Authenticated pages and API endpoints it cannot crawl stay untested. Point ZAP at an OpenAPI spec or configure an authentication context, and say in your report what was not exercised.

## Fix

Common findings map to code: missing `Content-Security-Policy`, `X-Content-Type-Options`, `Strict-Transport-Security` (set in middleware or the reverse proxy), cookies without `Secure`/`HttpOnly`/`SameSite`, verbose errors, exposed `.git` or admin paths. Fix, redeploy, rescan the **deployed** app.
