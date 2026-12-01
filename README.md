<p align="center">
  <img src="assets/banner.svg" alt="tsaskills: secure-by-default agentic development" width="100%">
</p>

<p align="center">
  <a href="LICENSE"><img alt="License: MIT" src="https://img.shields.io/badge/license-MIT-22d3ee"></a>
  <a href="https://github.com/Kyuubang/tsaskills/actions/workflows/ci.yml"><img alt="CI" src="https://github.com/Kyuubang/tsaskills/actions/workflows/ci.yml/badge.svg"></a>
  <img alt="8 agent skills" src="https://img.shields.io/badge/agent%20skills-8-34d399">
  <img alt="Open-source scanners only" src="https://img.shields.io/badge/scanners-100%25%20open%20source-34d399">
  <a href="CONTRIBUTING.md"><img alt="PRs welcome" src="https://img.shields.io/badge/PRs-welcome-22d3ee"></a>
</p>

<h3 align="center">AI agents write mostly-secure code. <b>tsaskills makes them prove it.</b></h3>

Agent skills that turn "I think this is secure" into "the scanners say so". After every change, your coding agent runs open-source **SAST, dependency, secret, container, IaC, binary and DAST** scanners, fixes what they find, and stops only when nothing above **low** severity is left. Missing a scanner? It asks you, then installs the official release with a verified checksum.

```text
$ bash scan.sh
▶ semgrep   ▶ gitleaks   ▶ osv-scanner   ▶ bandit   ▶ trivy-config
reports: 5  critical=0  high=0  medium=0  low=3  info=0  suppressed=0
GATE PASSED: nothing above 'low'
```

## Why

| Without tsaskills | With tsaskills |
|---|---|
| "Done! The code is secure." | "Done. 5 scanners ran, exit 0, 3 low findings listed below." |
| Vulnerable pinned dependency ships | OSV-Scanner flags it, agent upgrades and rescans |
| Scanner missing, so the check is skipped | Agent asks you, installs a verified release, scans |
| Scan errors out, agent reports success | Errors fail the gate. A scan that did not run is never "clean" |

## How it works

```mermaid
flowchart LR
  A[Agent writes code<br/>with secure defaults] --> B[scan.sh]
  B -- "exit 3: tool missing" --> C[Ask you, verified install]
  C --> B
  B -- "exit 1: findings above low" --> D[Fix root cause]
  D --> B
  B -- "exit 0: only info/low" --> E[Report with scanner evidence]
```

The skills load automatically when your agent writes or changes code, Dockerfiles, IaC or dependencies, or is about to say "done".

## Install

Pick your platform. All options install the same 8 skills.

<details open>
<summary><b>Claude Code</b>: plugin marketplace</summary>

```text
/plugin marketplace add Kyuubang/tsaskills
/plugin install tsaskills@tsaskills
```
</details>

<details>
<summary><b>Any agent</b>: <code>npx skills</code> (Claude Code, Codex, Copilot, Cursor, Gemini CLI, OpenCode and 40+ more)</summary>

```bash
npx skills add Kyuubang/tsaskills
```
</details>

<details>
<summary><b>Codex · GitHub Copilot CLI · Gemini CLI</b>: shared <code>~/.agents/skills</code></summary>

```bash
git clone https://github.com/Kyuubang/tsaskills && cd tsaskills
./install.sh --target agents
```
</details>

<details>
<summary><b>Cursor · OpenCode · Claude Code (manual)</b></summary>

```bash
git clone https://github.com/Kyuubang/tsaskills && cd tsaskills
./install.sh --target cursor      # or: opencode | claude | all
./install.sh --target claude --project   # install into the current project only
./install.sh --dir /path/to/skills       # any other skills directory
```
</details>

<details>
<summary><b>Agents without skills support</b> (Windsurf, Aider, Cline, ...)</summary>

Copy [`templates/AGENTS.md`](templates/AGENTS.md) into your project root (or your tool's rules file) and point it at a clone of this repo's `scripts/`.
</details>

Uninstall: `./install.sh --target <name> --uninstall`.

## Use it

Just work normally. Ask your agent to build a feature and it will scan before it says done. To run the scanners yourself:

```bash
bash skills/secure-by-default/scripts/scan.sh                                  # code, deps, secrets, IaC
bash skills/secure-by-default/scripts/scan.sh --skip-code --image app:1.0      # container image
bash skills/secure-by-default/scripts/scan.sh --skip-code --binary dist/app    # compiled binary
bash skills/secure-by-default/scripts/scan.sh --skip-code \
     --url https://staging.example.com --authorized                            # DAST (you own it)
```

| Exit | Meaning |
|---|---|
| `0` | Clean: only info/low remain |
| `1` | Findings above the gate |
| `2` | A scanner failed or nothing ran (**not** clean) |
| `3` | Tools missing: approve, then `install-tool.sh` (only the ones listed) |

Not sure what a project needs? `scan.sh --plan` evaluates it first and lists only the scanners it requires, with the reason for each. A JavaScript repo needs 3 tools, a Go repo 6, and nothing is installed or written. Agents install only that list, and only after you approve.

Reports land in `.security-scan/` as SARIF. Add it to `.gitignore`.

## The skills

| Skill | Use when |
|---|---|
| [`secure-by-default`](skills/secure-by-default) | Always: the write, scan, fix, report loop, severity gate, installer |
| [`scanning-code-sast`](skills/scanning-code-sast) | Injection, XSS, deserialization, weak crypto |
| [`scanning-dependencies`](skills/scanning-dependencies) | CVEs in packages, lockfiles, SBOM |
| [`scanning-secrets`](skills/scanning-secrets) | Keys, tokens, credentials in code or history |
| [`scanning-containers`](skills/scanning-containers) | Dockerfiles and built images |
| [`scanning-iac`](skills/scanning-iac) | Terraform, Kubernetes, Helm, CloudFormation |
| [`scanning-binaries`](skills/scanning-binaries) | Compiled artifacts and release assets |
| [`scanning-dast`](skills/scanning-dast) | Deployed or running web apps and APIs |

## Scanners

Every tool is open source and chosen per language. Details and extras in [`tools.md`](skills/secure-by-default/references/tools.md).

| Language | Runs automatically |
|---|---|
| Python | Semgrep · Bandit · OSV-Scanner |
| JavaScript / TypeScript | Semgrep · OSV-Scanner |
| Go | Semgrep · gosec · govulncheck · OSV-Scanner |
| Java / Kotlin · Ruby · PHP · Rust · C# | Semgrep · OSV-Scanner |
| C / C++ | Semgrep (+ `cppcheck`, `flawfinder` by hand) |
| Any repo | Gitleaks (tree and git history) · Trivy (IaC, Dockerfile) |
| Images · binaries · live apps | Trivy · Grype · OWASP ZAP |

## Safe by design

- **The gate is fixed.** Only info and low severity may remain. Agents may not raise it, delete reports, or silence findings without a written reason and telling you.
- **Installs need your yes.** Tools come from official release pages (or PyPI and `go install`), at the latest stable version, and the installer **refuses on SHA-256 mismatch**. No `curl | sh`.
- **DAST needs authorization.** `--url` is rejected without `--authorized`, which the agent may pass only after you confirm you own the target.
- **No telemetry.** Semgrep runs with `--metrics=off`.

## Limits, honestly

- Scanners find known patterns and known CVEs, not every flaw. Business-logic bugs and broken authorization still need human review.
- Checksums come from the same release as the binary, so a compromised upstream release is not caught. Verify signatures or attestations if your threat model needs it.
- DAST baseline does not log in. Authenticated areas stay untested unless you configure ZAP.
- Semgrep's engine is LGPL-2.1; its community rule packs are free to use but not OSI-licensed. Brakeman is not bundled for the same reason.
- Shell scripts need macOS or Linux (Windows: WSL or Git Bash). DAST needs Docker.
- DAST was verified against fixtures only, not a live ZAP run.

## Development

```bash
python3 -I scripts/validate-skills.py     # lint every skill
python3 -I -m unittest discover -s tests  # severity-gate tests
bash tests/e2e.sh                         # vulnerable app must fail, fixed app must pass
```

See [CONTRIBUTING.md](CONTRIBUTING.md) to add a language, scanner or skill.

## License

[MIT](LICENSE). The scanners keep their own licenses.
