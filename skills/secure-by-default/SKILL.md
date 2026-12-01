---
name: secure-by-default
description: Use when writing, changing, or reviewing code, dependencies, Dockerfiles, IaC, or deployments, and before saying code is secure, a task is done, or a PR is ready. Triggers on security, vulnerability, CVE, hardening, SAST, scan.
---

# Secure by Default

Write secure code first. Then prove it with external scanners. Your belief that code is secure is not evidence; scanner output is.

## The loop

1. **Write** following `references/secure-coding.md` (validate input, parameterize queries, no secrets in code, least privilege).
2. **Plan** from the project root: `bash <this-skill-dir>/scripts/scan.sh --plan` (add `--image REF`, `--binary FILE`, or `--url URL --authorized` when those artifacts exist). It evaluates the project, lists only the tools it needs with the reason for each, and changes nothing.
3. **Scan** with the same command minus `--plan`, then **act on the exit code:**

| Exit | Meaning | Do |
|------|---------|----|
| 0 | Only info/low remain | Report (below) |
| 1 | Findings above the gate | Fix each root cause, rescan |
| 2 | A scanner failed or nothing ran | Read `.security-scan/*.log`, fix the cause, rescan. This is **not** clean |
| 3 | `MISSING: <tools>` | Ask the user to approve installing **those tools only**. After yes: `bash <this-skill-dir>/scripts/install-tool.sh <tools>`, rescan |

4. **Report** in this shape: tools and versions run · gate result with counts · every remaining info/low finding · anything not scanned and why.

The gate is fixed: only **info** and **low** may remain. See `references/installing.md` (install policy) and `references/tools.md` (tool matrix).

## Specialised skills

`scanning-code-sast` · `scanning-dependencies` · `scanning-secrets` · `scanning-containers` · `scanning-iac` · `scanning-binaries` · `scanning-dast`. Load the one that matches the artifact you are verifying.

## Rules

- Never raise `--max-severity`, delete reports, or add ignore comments just to get green.
- A suppression needs: a fix that is truly impossible, a one-line reason in the code next to it, and a mention to the user.
- Install tools only through `install-tool.sh`, only after the user says yes, and only the ones the plan lists. Never install the whole toolbox "to be ready". Never `curl | sh`.
- DAST sends attack traffic: run it only against a target the user confirms they own or may test.

## Rationalizations

| Thought | Reality |
|---------|---------|
| "I wrote it carefully, it's a small change" | Careful code still ships injection bugs. Run the scan. |
| "The scanner isn't installed, I'll skip it" | Exit 3 means ask the user. Skipping silently is claiming safety you did not check. |
| "Those findings are false positives" | Read the code path first. If truly false, suppress inline with a reason and tell the user. |
| "That finding is in code I didn't touch" | The gate covers the project. Fix it or list it to the user explicitly. |
| "The scan errored, but nothing was flagged" | Exit 2 is unverified, not clean. |
| "Lower the gate so CI goes green" | Only the user can change the gate. |

## Red flags — stop

Saying "secure", "no vulnerabilities", or "done" without a scan exit code from this session. Editing scanner config to hide results. Installing from an unofficial source.
