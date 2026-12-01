---
name: scanning-code-sast
description: Use when verifying source code for injection, XSS, insecure deserialization, weak crypto, or other code-level vulnerabilities, or when a SAST finding needs triage or a fix.
---

# Scanning Code (SAST)

**REQUIRED BACKGROUND:** `secure-by-default` (gate, exit codes, install policy).

## Run

`bash <secure-by-default-dir>/scripts/scan.sh` runs Semgrep on every project plus the language-native scanner (Bandit for Python, gosec for Go). The matrix is in `secure-by-default/references/tools.md`.

Run one tool by hand:

```bash
semgrep scan --config p/default --config p/security-audit --metrics=off --sarif --output out.sarif .
bandit -r . -f sarif -o out.sarif
(cd svc && gosec -no-fail -fmt sarif -out ../out.sarif ./...)
```

Deeper, build-integrated checks when the project supports them: SpotBugs + Find Security Bugs (Java/Kotlin, needs compiled classes), `cppcheck` and `flawfinder` (C/C++), `psalm --taint-analysis` (PHP).

## Triage

1. Open the flagged line and trace the data source to the sink. Do not judge from the rule message alone.
2. Real: fix the **root cause** (parameterize, encode, validate, remove the dangerous call), not the pattern the rule matches. Renaming a variable to dodge a rule is not a fix.
3. False positive: suppress inline, put the reason in a comment on the line above, then tell the user.
   - Semgrep: `# nosemgrep: <rule-id>`
   - Bandit: `# nosec B602`
   - gosec: `// #nosec G204 -- <reason>`
4. Rescan until exit 0.

## Common mistakes

| Mistake | Fix |
|---------|-----|
| Fixing the one flagged line when the same pattern repeats | Grep for the pattern, fix all sites |
| Escaping input instead of parameterizing | Parameterize SQL and process args |
| Suppressing medium+ findings to pass | Only with a verified false positive, a reason, and telling the user |
