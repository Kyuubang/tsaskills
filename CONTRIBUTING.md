# Contributing

Thanks for helping make agent-written code verifiably safer.

## Setup

```bash
git clone https://github.com/Kyuubang/tsaskills && cd tsaskills
python3 -I scripts/validate-skills.py
python3 -I -m unittest discover -s tests
bash skills/secure-by-default/scripts/install-tool.sh semgrep gitleaks osv-scanner trivy bandit
bash tests/e2e.sh
```

## Adding a scanner

1. It must be **open source** (OSI license) and have an official release source. Say so in the PR.
2. Add it to `install-tool.sh`: official release asset, the project's published checksum file, **no unverified downloads**. Test it with `BIN_DIR=$(mktemp -d)`.
3. Wire it into `scan.sh` so it emits **SARIF** (or add a parser to `sarif-gate.py` with a test). A step succeeds only if a report file exists.
4. Document it in `skills/secure-by-default/references/tools.md` and the relevant skill.
5. Run it against a real vulnerable sample and paste the output in the PR.

## Adding or editing a skill

- Directory name equals `name:` in the frontmatter; lowercase, hyphens.
- `description:` starts with `Use when` and states triggers only, never the workflow.
- Keep `SKILL.md` under 500 words; move detail to `references/`.
- Every command in a skill must have been run against the real tool.
- The `scripts/` directory lives only in `secure-by-default`; other skills point to it.

## Rules the project will not bend

- The default gate is info/low only.
- Installs need user approval and checksum verification.
- DAST needs explicit authorization.
- A failed scan is never reported as clean.

Commit messages: imperative mood, one logical change per commit.
