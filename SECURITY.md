# Security policy

## Reporting a vulnerability

Please report privately through GitHub: **Security → Report a vulnerability** on this repository. Do not open a public issue.

Include what you found, how to reproduce it, and the version (`.claude-plugin/plugin.json`). Expect an acknowledgement within a few days.

## In scope
- `install-tool.sh`: checksum bypass, unsafe download or extraction, command injection
- `scan.sh` and `sarif-gate.py`: ways a failed or tampered scan can be reported as clean, argument injection through paths or URLs
- Skill text that could push an agent into unsafe actions (unauthorized DAST, unverified installs)

## Out of scope
Vulnerabilities in the third-party scanners themselves: report those upstream.

## Supported versions
The latest release.
