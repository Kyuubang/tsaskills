# Tool matrix

All tools are open source. `scan.sh` runs the **auto** column when it detects the language; the **extra** column is for deeper checks you run by hand when the project's build supports it.

| Language | Auto (scan.sh) | Extra (manual) |
|----------|----------------|----------------|
| Any | Semgrep (SAST), Gitleaks (secrets), Trivy config (IaC/Dockerfile) | |
| Python | Bandit, OSV-Scanner | `pip-audit` |
| JavaScript / TypeScript | OSV-Scanner (npm/yarn/pnpm/bun lockfiles) | `npm audit --omit=dev`, `eslint-plugin-security` |
| Go | gosec, govulncheck, OSV-Scanner | |
| Java / Kotlin | OSV-Scanner (pom.xml, gradle.lockfile) | SpotBugs + Find Security Bugs on compiled classes |
| Ruby / Rails | OSV-Scanner (Gemfile.lock) | `bundler-audit` |
| PHP | OSV-Scanner (composer.lock) | `composer audit`, `psalm --taint-analysis` |
| Rust | OSV-Scanner (Cargo.lock) | `cargo audit` |
| C# / .NET | OSV-Scanner (packages.lock.json) | `dotnet list package --vulnerable --include-transitive` |
| C / C++ | | `cppcheck`, `flawfinder` |

| Artifact | Flag | Tool |
|----------|------|------|
| Container image | `--image REF` | Trivy |
| Compiled binary | `--binary FILE` | Grype (+ Syft SBOM) |
| Running web app | `--url URL --authorized` | OWASP ZAP (Docker) |

## Not bundled
- **Brakeman** (Rails): best-in-class but its license is not OSI-approved, so Semgrep's Rails rules are used instead. Run it yourself if your policy allows.
- **CodeQL**: free only for open-source repositories; not bundled.

## Licenses
Gitleaks MIT · OSV-Scanner, Trivy, Grype, Syft, gosec, Bandit, ZAP Apache-2.0 · govulncheck BSD-3 · Hadolint GPL-3.0 · Semgrep engine LGPL-2.1 (its community rule packs are free to use under the Semgrep Rules License, which is not OSI-approved).
