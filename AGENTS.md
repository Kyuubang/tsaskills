# Working on tsaskills

Agent skills for secure-by-default development. Skills live in `skills/<name>/SKILL.md`; all scripts live in `skills/secure-by-default/scripts/`.

- Check your changes: `python3 -I scripts/validate-skills.py && python3 -I -m unittest discover -s tests`
- Scanner behavior changes need `bash tests/e2e.sh` (needs the scanners and network).
- Every command written into a skill must have been run against the real tool.
- Never weaken the gate (info/low only), the checksum check, or the DAST authorization flag.
- Scanners must be open source. Read `CONTRIBUTING.md` before adding one.
