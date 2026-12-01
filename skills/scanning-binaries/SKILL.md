---
name: scanning-binaries
description: Use when verifying a compiled artifact (Go, Rust, C/C++, Java or .NET build output, CLI, firmware, release asset) for known-vulnerable embedded libraries, or before publishing a release binary.
---

# Scanning Binaries

**REQUIRED BACKGROUND:** `secure-by-default` (gate, exit codes, install policy).

## Run

```bash
bash <secure-by-default-dir>/scripts/scan.sh --skip-code --binary ./dist/app
```

Grype reads package metadata embedded in the file (Go build info, Rust `cargo-auditable` data, JARs, .NET assemblies, Python wheels, and OS packages in directories) and matches it against vulnerability data. A binary built **without** that metadata (stripped, statically linked C) can look falsely clean: say so in your report.

Language-native, call-graph aware checks:

```bash
govulncheck -mode=binary ./dist/app          # Go: only reachable vulns
cargo audit bin ./dist/app                   # Rust: needs `cargo auditable build`
syft ./dist/app -o cyclonedx-json=sbom.json  # SBOM to ship with the release
```

## Make binaries scannable and hardened

- Go: build without `-ldflags=-s -w` stripping build info, or keep an SBOM next to the artifact.
- Rust: `cargo install cargo-auditable`, then `cargo auditable build --release`.
- C/C++: PIE, RELRO, stack protector, `_FORTIFY_SOURCE`; check with `checksec --file=./app` (Linux).
- Publish checksums and sign releases (`cosign sign-blob`, GitHub artifact attestations).

## Fix

Upgrade the vulnerable embedded dependency in source, rebuild, rescan the new artifact. Scanning the old file again proves nothing.
