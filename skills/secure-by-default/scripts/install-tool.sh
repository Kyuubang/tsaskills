#!/usr/bin/env bash
# Install security scanners from their official releases, verified by SHA-256.
# Usage: install-tool.sh <tool>... | --list        BIN_DIR defaults to ~/.local/bin
set -euo pipefail

BIN_DIR=${BIN_DIR:-$HOME/.local/bin}
TOOLS="semgrep gitleaks osv-scanner trivy grype syft gosec hadolint bandit govulncheck cargo-audit"

case $(uname -s) in
  Darwin) OS=darwin ;;
  Linux) OS=linux ;;
  *) echo "Unsupported OS: use WSL or Git Bash on Windows" >&2; exit 1 ;;
esac
case $(uname -m) in
  arm64|aarch64) ARCH=arm64 ;;
  x86_64|amd64) ARCH=amd64 ;;
  *) echo "Unsupported CPU: $(uname -m)" >&2; exit 1 ;;
esac

die() { echo "$*" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }
sha256() { if have sha256sum; then sha256sum "$1"; else shasum -a 256 "$1"; fi | awk '{print $1}'; }

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

# install_release REPO BIN ASSET SUMS — @V@ in ASSET/SUMS is replaced by the latest version
install_release() {
  local repo=$1 bin=$2 asset=$3 sums=$4 tag ver base want got
  tag=$(curl -fsSL -o /dev/null -w '%{url_effective}' "https://github.com/$repo/releases/latest") \
    || die "cannot reach github.com/$repo"
  tag=${tag##*/}; ver=${tag#v}
  asset=${asset//@V@/$ver}; sums=${sums//@V@/$ver}
  base="https://github.com/$repo/releases/download/$tag"
  curl -fsSL -o "$TMP/$asset" "$base/$asset" || die "download failed: $base/$asset"
  curl -fsSL -o "$TMP/sums" "$base/$sums" || die "checksum file missing: $base/$sums"
  want=$(awk -v f="$asset" '{n=$2; sub(/^\*/,"",n); if (n==f) print $1}' "$TMP/sums")
  [ -n "$want" ] || die "no checksum listed for $asset"
  got=$(sha256 "$TMP/$asset")
  [ "$want" = "$got" ] || die "CHECKSUM MISMATCH for $asset — refusing to install"
  mkdir -p "$BIN_DIR"
  case $asset in
    *.tar.gz) tar -xzf "$TMP/$asset" -C "$TMP" "$bin"; install -m 0755 "$TMP/$bin" "$BIN_DIR/$bin" ;;
    *) install -m 0755 "$TMP/$asset" "$BIN_DIR/$bin" ;;
  esac
  echo "✓ $bin $tag → $BIN_DIR/$bin (sha256 verified)"
}

need() { have "$1" || die "$1 is required first: $2"; }

install_one() {
  local t=$1 x a h ha
  case $t in
    gitleaks)
      [ $ARCH = amd64 ] && x=x64 || x=arm64
      install_release gitleaks/gitleaks gitleaks "gitleaks_@V@_${OS}_$x.tar.gz" "gitleaks_@V@_checksums.txt" ;;
    osv-scanner)
      install_release google/osv-scanner osv-scanner "osv-scanner_${OS}_${ARCH}" osv-scanner_SHA256SUMS ;;
    trivy)
      [ $OS = darwin ] && x=macOS || x=Linux
      [ $ARCH = arm64 ] && a=ARM64 || a=64bit
      install_release aquasecurity/trivy trivy "trivy_@V@_$x-$a.tar.gz" "trivy_@V@_checksums.txt" ;;
    grype|syft)
      install_release "anchore/$t" "$t" "${t}_@V@_${OS}_${ARCH}.tar.gz" "${t}_@V@_checksums.txt" ;;
    gosec)
      install_release securego/gosec gosec "gosec_@V@_${OS}_${ARCH}.tar.gz" "gosec_@V@_checksums.txt" ;;
    hadolint)
      [ $OS = darwin ] && h=macos || h=linux
      [ $ARCH = arm64 ] && ha=arm64 || ha=x86_64
      install_release hadolint/hadolint hadolint "hadolint-$h-$ha" checksums.sha256 ;;
    semgrep)
      need pipx "https://pipx.pypa.io"; pipx install --force semgrep ;;
    bandit)
      need pipx "https://pipx.pypa.io"; pipx install --force 'bandit[sarif]' ;;
    govulncheck)
      need go "install Go from https://go.dev/dl/"; mkdir -p "$BIN_DIR"
      GOBIN="$BIN_DIR" go install golang.org/x/vuln/cmd/govulncheck@latest ;;
    cargo-audit)
      need cargo "install Rust from https://rustup.rs"; cargo install cargo-audit --locked ;;
    go) die "go cannot be auto-installed: use the official installer at https://go.dev/dl/" ;;
    docker) die "docker cannot be auto-installed: use the official installer at https://docs.docker.com/get-started/get-docker/" ;;
    *) die "unknown tool '$t' (supported: $TOOLS)" ;;
  esac
}

[ $# -gt 0 ] || die "usage: $0 <tool>... | --list"
[ "$1" = "--list" ] && { echo "$TOOLS"; exit 0; }
for t in "$@"; do install_one "$t"; done
case ":$PATH:" in *":$BIN_DIR:"*) ;; *) echo "Add to PATH: export PATH=\"$BIN_DIR:\$PATH\"" ;; esac
