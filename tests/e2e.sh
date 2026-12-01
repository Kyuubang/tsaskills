#!/usr/bin/env bash
# End-to-end check: a deliberately vulnerable app must FAIL the gate, the fixed app must PASS.
# Needs network (rule packs, vulnerability DBs) and the scanners: run install-tool.sh first.
set -uo pipefail
SCAN="$(cd "$(dirname "$0")/.." && pwd)/skills/secure-by-default/scripts/scan.sh"
APP=$(mktemp -d)
trap 'rm -rf "$APP"' EXIT
fail() { echo "E2E FAIL: $*" >&2; exit 1; }

mkdir -p "$APP/web"
cat >"$APP/web/app.py" <<'EOF'
import sqlite3, subprocess, yaml
from flask import Flask, request
app = Flask(__name__)
API_KEY = "kd83hf72jd9s0a1b2c3d4e5f6g7h8i9j0k1l2m3n"

@app.route("/user")
def user():
    db = sqlite3.connect("app.db")
    return str(db.execute("SELECT * FROM users WHERE name = '%s'" % request.args["name"]).fetchall())

@app.route("/ping")
def ping():
    return subprocess.check_output("ping -c1 " + request.args["host"], shell=True)

@app.route("/cfg", methods=["POST"])
def cfg():
    return str(yaml.load(request.data, Loader=yaml.Loader))

app.run(host="0.0.0.0", debug=True)
EOF
printf 'flask==0.12\npyyaml==5.3\n' >"$APP/web/requirements.txt"
printf 'FROM python:latest\nCOPY . /app\nCMD ["python","/app/app.py"]\n' >"$APP/web/Dockerfile"

echo "== vulnerable app: expect exit 1"
bash "$SCAN" --path "$APP/web"; rc=$?
[ $rc = 1 ] || fail "vulnerable app exited $rc, expected 1"

cat >"$APP/web/app.py" <<'EOF'
import os, sqlite3, subprocess, yaml
from flask import Flask, request
app = Flask(__name__)
API_KEY = os.environ["API_KEY"]

@app.route("/user")
def user():
    db = sqlite3.connect("app.db")
    return str(db.execute("SELECT * FROM users WHERE name = ?", (request.args["name"],)).fetchall())

@app.route("/ping")
def ping():
    return subprocess.check_output(["ping", "-c1", "--", request.args["host"]])

@app.route("/cfg", methods=["POST"])
def cfg():
    return str(yaml.safe_load(request.data))

if __name__ == "__main__":
    app.run(host="127.0.0.1")
EOF
printf 'flask>=3.1.0\npyyaml>=6.0.2\n' >"$APP/web/requirements.txt"
printf 'FROM python:3.13-slim\nRUN useradd -m app\nUSER app\nCOPY --chown=app . /app\nHEALTHCHECK CMD python -c "print(1)"\nCMD ["python","/app/app.py"]\n' >"$APP/web/Dockerfile"

echo "== fixed app: expect exit 0"
bash "$SCAN" --path "$APP/web"; rc=$?
[ $rc = 0 ] || fail "fixed app exited $rc, expected 0"
echo "E2E OK"
