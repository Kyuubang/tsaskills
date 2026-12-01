---
name: scanning-secrets
description: Use when code, config, logs, or commits might contain API keys, tokens, passwords, private keys, or credentials, or before committing or pushing changes.
---

# Scanning Secrets

**REQUIRED BACKGROUND:** `secure-by-default` (gate, exit codes, install policy).

## Run

`scan.sh` runs Gitleaks on the working tree and, in a git repo, on the full history.

```bash
gitleaks dir . --no-banner                 # working tree
gitleaks git . --no-banner                 # all commits
```

Optional pre-commit guard: `gitleaks git --pre-commit --staged --no-banner`.

## When a secret is found

1. **Treat it as compromised.** Tell the user to rotate it first; removing it from code does not un-leak it.
2. Move it to an environment variable or secret manager and read it at runtime.
3. Add `.env` and key files to `.gitignore`; commit an `.env.example` with placeholders.
4. Secret in git history: removal means rewriting history and force-pushing. That is the user's decision, so explain and ask.
5. Rescan.

## Rules

- Never print a secret's value in your report; give file, line, and rule name.
- A placeholder that trips the scanner (`example`, `changeme`) gets an obviously fake value, or an inline `gitleaks:allow` with a reason.
- Never commit the scan output directory (`.security-scan/`): add it to `.gitignore`.
