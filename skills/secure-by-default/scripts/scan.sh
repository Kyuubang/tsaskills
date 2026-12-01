#!/usr/bin/env bash
# Run the open-source scanners that fit a project, then apply the severity gate.
#
# Usage: scan.sh [--path DIR] [--out DIR] [--max-severity info|low|medium|high|critical]
#                [--image REF] [--binary FILE] [--url URL --authorized [--active]]
#                [--skip-code] [--include-unfixed] [--plan]
#   --plan  evaluate the project and print the tools it needs; runs and writes nothing
#
# Exit: 0 clean (only info/low left) · 1 findings above the gate
#       2 a scanner failed or nothing ran · 3 tools missing (ask the user, then install-tool.sh)
# shellcheck disable=SC2329  # run_* functions are invoked through step()
set -o pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
# official releases in ~/.local/bin win over dev builds that may sit in ~/go/bin
export PATH="$HOME/.local/bin:$PATH:$HOME/go/bin"

TARGET=. OUT='' IMAGE='' BINARY='' URL='' ACTIVE=0 AUTH=0 SKIP_CODE=0 PLAN=0 UNFIXED="--ignore-unfixed" MAX=low
usage() { sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; }
while [ $# -gt 0 ]; do
  case $1 in
    --path) TARGET=$2; shift 2 ;;
    --out) OUT=$2; shift 2 ;;
    --max-severity) MAX=$2; shift 2 ;;
    --image) IMAGE=$2; shift 2 ;;
    --binary) BINARY=$2; shift 2 ;;
    --url) URL=$2; shift 2 ;;
    --authorized) AUTH=1; shift ;;
    --active) ACTIVE=1; shift ;;
    --skip-code) SKIP_CODE=1; shift ;;
    --include-unfixed) UNFIXED=""; shift ;;
    --plan) PLAN=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "unknown option: $1" >&2; usage >&2; exit 64 ;;
  esac
done
[ -d "$TARGET" ] || { echo "no such directory: $TARGET" >&2; exit 64; }
[ -z "$BINARY" ] || [ -f "$BINARY" ] || { echo "no such file: $BINARY" >&2; exit 64; }
if [ -n "$URL" ] && [ $AUTH = 0 ]; then
  echo "DAST sends attack traffic: pass --authorized only after the user confirms they own or may test $URL" >&2
  exit 64
fi
TARGET=$(cd "$TARGET" && pwd)
[ -n "$OUT" ] || OUT=$TARGET/.security-scan

# ---- detect what applies -------------------------------------------------
has() {
  [ -n "$(find "$TARGET" -maxdepth 5 \( -name node_modules -o -name .git -o -name vendor -o -name .venv -o -name .security-scan \) -prune -o -name "$1" -print -quit 2>/dev/null)" ]
}
iac_present() {
  has '*.tf' || has 'Dockerfile*' || has 'docker-compose*.y*ml' || has Chart.yaml || has kustomization.yaml ||
    grep -rqsE --include='*.y*ml' --exclude-dir={node_modules,.git,vendor,.venv,.security-scan} \
      '^apiVersion:|AWSTemplateFormatVersion' "$TARGET"
}
NEED="" WHY=""
# need TOOL REASON — first reason wins, each tool is listed once
need() { case " $NEED " in *" $1 "*) ;; *) NEED="$NEED $1"; WHY="$WHY$1|$2"$'\n' ;; esac; }
DEPS=0 PY=0 GO=0 IAC=0 GITREPO=0 DEPFILE=''
ALL_TOOLS="semgrep gitleaks osv-scanner bandit go gosec govulncheck trivy grype docker"
if [ $SKIP_CODE = 0 ]; then
  need semgrep "source code of any language (SAST)"; need gitleaks "secrets in files and git history"
  for f in package-lock.json yarn.lock pnpm-lock.yaml bun.lock requirements.txt poetry.lock Pipfile.lock uv.lock \
           go.mod Cargo.lock Gemfile.lock composer.lock pom.xml gradle.lockfile packages.lock.json pubspec.lock; do
    [ $DEPS = 0 ] && has "$f" && { DEPS=1; DEPFILE=$f; }
  done
  [ $DEPS = 1 ] && need osv-scanner "dependency manifest found ($DEPFILE)"
  has '*.py' && { PY=1; need bandit "Python files found"; }
  has go.mod && { GO=1; need go "go.mod found"; need gosec "go.mod found"; need govulncheck "go.mod found"; }
  iac_present && { IAC=1; need trivy "IaC, Dockerfile or compose files found"; }
  [ -d "$TARGET/.git" ] && GITREPO=1
fi
[ -n "$IMAGE" ] && need trivy "--image given"
[ -n "$BINARY" ] && need grype "--binary given"
[ -n "$URL" ] && need docker "--url given (ZAP runs in Docker)"

MISSING=""
for t in $NEED; do command -v "$t" >/dev/null 2>&1 || MISSING="$MISSING $t"; done
if [ $PLAN = 1 ]; then
  echo "project: $TARGET"
  for t in $NEED; do
    st=installed; case " $MISSING " in *" $t "*) st=MISSING ;; esac
    printf '  %-12s %-10s %s\n' "$t" "$st" "$(printf '%s' "$WHY" | awk -F'|' -v t="$t" '$1==t{print $2}')"
  done
  skipped=""; for t in $ALL_TOOLS; do case " $NEED " in *" $t "*) ;; *) skipped="$skipped $t" ;; esac; done
  echo "not needed for this project:${skipped:- none}"
  [ -n "$MISSING" ] && echo "install only after the user approves: bash $HERE/install-tool.sh$MISSING"
  exit 0
fi
if [ -n "$MISSING" ]; then
  echo "MISSING:$MISSING"
  echo "Ask the user to approve installing them, then run: bash $HERE/install-tool.sh$MISSING"
  exit 3
fi
tool_version() {
  local v m; v=$("$1" --version 2>&1) || v=$("$1" version 2>&1)
  m=$(printf '%s\n' "$v" | grep -m1 '[0-9]\.[0-9]'); echo "${m:-$(printf '%s\n' "$v" | head -1)}"
}
mkdir -p "$OUT" && OUT=$(cd "$OUT" && pwd)
rm -f "$OUT"/*.sarif "$OUT"/*.log "$OUT"/zap.json "$OUT"/versions.txt
for t in $NEED; do echo "$t: $(tool_version "$t")" >>"$OUT/versions.txt"; done

# ---- run ---------------------------------------------------------------------
RAN=0 FAILED=0
# step NAME REPORT FUNC… — success means a report file exists, not that the tool exited 0
step() {
  local name=$1 report=$2; shift 2
  echo "▶ $name"
  "$@" >"$OUT/$name.log" 2>&1
  if [ -s "$OUT/$report" ]; then RAN=$((RAN + 1)); else echo "  ✗ no report from $name — see $OUT/$name.log"; FAILED=1; fi
}
run_semgrep() { semgrep scan --config p/default --config p/security-audit --metrics=off --quiet --sarif --output "$OUT/semgrep.sarif" "$TARGET"; }
run_gitleaks() { gitleaks dir "$TARGET" --no-banner --exit-code 0 --report-format sarif --report-path "$OUT/gitleaks.sarif"; }
run_gitleaks_history() { gitleaks git "$TARGET" --no-banner --exit-code 0 --report-format sarif --report-path "$OUT/gitleaks-history.sarif"; }
run_osv() { osv-scanner scan source -r --format sarif --output-file "$OUT/osv-scanner.sarif" "$TARGET"; }
run_bandit() { bandit -r "$TARGET" -q -f sarif -o "$OUT/bandit.sarif" -x "$TARGET/.venv,$TARGET/node_modules,$TARGET/.security-scan"; }
run_gosec() { (cd "$TARGET" && gosec -no-fail -fmt sarif -out "$OUT/gosec.sarif" ./...); }
run_govulncheck() { (cd "$TARGET" && govulncheck -format sarif ./... >"$OUT/govulncheck.sarif"); }
run_trivy_config() { trivy config --format sarif --output "$OUT/trivy-config.sarif" "$TARGET"; }
# shellcheck disable=SC2086  # UNFIXED is either empty or one flag
run_trivy_image() { trivy image $UNFIXED --format sarif --output "$OUT/trivy-image.sarif" "$IMAGE"; }
run_grype() { grype "$BINARY" -o sarif --file "$OUT/grype-binary.sarif"; }
run_zap() {
  local script=zap-baseline.py; [ "$ACTIVE" = 1 ] && script=zap-full-scan.py
  chmod a+rwx "$OUT"
  docker run --rm -v "$OUT":/zap/wrk:rw ghcr.io/zaproxy/zaproxy:stable "$script" -t "$URL" -J zap.json -I
}

if [ $SKIP_CODE = 0 ]; then
  step semgrep semgrep.sarif run_semgrep
  step gitleaks gitleaks.sarif run_gitleaks
  [ $GITREPO = 1 ] && step gitleaks-history gitleaks-history.sarif run_gitleaks_history
  [ $DEPS = 1 ] && step osv-scanner osv-scanner.sarif run_osv
  [ $PY = 1 ] && step bandit bandit.sarif run_bandit
  [ $GO = 1 ] && step gosec gosec.sarif run_gosec
  [ $GO = 1 ] && step govulncheck govulncheck.sarif run_govulncheck
  [ $IAC = 1 ] && step trivy-config trivy-config.sarif run_trivy_config
fi
[ -n "$IMAGE" ] && step trivy-image trivy-image.sarif run_trivy_image
[ -n "$BINARY" ] && step grype-binary grype-binary.sarif run_grype
[ -n "$URL" ] && step zap zap.json run_zap

echo; echo "tools:"; sed 's/^/  /' "$OUT/versions.txt" 2>/dev/null; echo
if [ $RAN = 0 ]; then echo "nothing ran: pass --image, --binary, --url, or drop --skip-code" >&2; exit 2; fi
python3 -I "$HERE/sarif-gate.py" --max-severity "$MAX" --root "$TARGET" "$OUT"
RC=$?
if [ $FAILED = 1 ] && [ $RC = 0 ]; then echo "A scanner failed to produce a report: result is NOT clean." >&2; RC=2; fi
exit $RC
