---
name: scanning-dependencies
description: Use when adding, updating, or auditing third-party packages, or when asked about CVEs, vulnerable libraries, outdated dependencies, lockfiles, SBOM, or supply chain risk.
---

# Scanning Dependencies (SCA)

**REQUIRED BACKGROUND:** `secure-by-default` (gate, exit codes, install policy).

## Run

`bash <secure-by-default-dir>/scripts/scan.sh` runs OSV-Scanner on every lockfile it finds (npm, yarn, pnpm, bun, pip, poetry, uv, go.mod, Cargo, Bundler, Composer, Maven, Gradle, NuGet, pub). Go projects also get `govulncheck`, which reports only vulnerabilities your code actually calls.

```bash
osv-scanner scan source -r .
syft dir:. -o cyclonedx-json=sbom.json     # optional SBOM
```

Cross-checks with ecosystem tools: `pip-audit`, `npm audit --omit=dev`, `cargo audit`, `bundler-audit`, `composer audit`, `dotnet list package --vulnerable --include-transitive`.

## Fix

1. Upgrade to the fixed version named in the finding, regenerate the lockfile, run the project's tests.
2. Transitive dependency: upgrade the parent; if none exists, use an override (`overrides` in npm, `resolutions` in yarn, `constraints` in pip).
3. No fix released: replace the package, or report it to the user with the advisory ID. Do not hide it.
4. Commit the lockfile. A manifest without a lockfile cannot be verified.

## Rules

- Never `npm audit fix --force` or blanket major upgrades without running tests.
- Never pin a vulnerable version "temporarily" without telling the user.
- Adding a dependency: check it is maintained and needed, then scan before declaring done.
