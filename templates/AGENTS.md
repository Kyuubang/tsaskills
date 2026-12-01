# Security verification (tsaskills)

Never say code is secure, safe, or done on your own judgment. Prove it with scanner output from this session.

After writing or changing code, dependencies, Dockerfiles, or infrastructure code:

1. Run `bash <tsaskills>/skills/secure-by-default/scripts/scan.sh` from the project root. Add `--image REF`, `--binary FILE`, or `--url URL --authorized` when those exist.
2. Exit 0: only info/low findings remain. Report the tools run, the counts, and each remaining finding.
3. Exit 1: fix the root cause of every finding above low, then rescan. Do not suppress, hide, or lower the gate. A suppression needs a verified false positive, a reason in a comment above it, and a note to the user.
4. Exit 2: a scanner failed or nothing ran. That is not clean. Read `.security-scan/*.log`, fix, rescan.
5. Exit 3: tools are missing. Ask the user to approve, then run `bash <tsaskills>/skills/secure-by-default/scripts/install-tool.sh <tools>` (official releases, SHA-256 verified). Never use `curl | sh`.

DAST (`--url`) sends attack traffic: run it only after the user confirms they own or may test the target.

Secure coding defaults: validate input at boundaries, parameterize queries, no shell with user input, no secrets in code, non-root containers, least-privilege IAM.
