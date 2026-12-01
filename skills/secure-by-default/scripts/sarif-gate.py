#!/usr/bin/env python3
"""Fail when scanner reports hold findings above a severity threshold.

Reads SARIF (what every scanner we run can emit) and ZAP traditional-json.
Exit: 0 pass, 1 findings above threshold, 2 no report found or unreadable report.
"""
import argparse
import glob
import json
import os
import sys

ORDER = ["info", "low", "medium", "high", "critical"]
LEVEL = {"error": "high", "warning": "medium", "note": "low", "none": "info"}
ZAP_RISK = {"0": "info", "1": "low", "2": "medium", "3": "high"}


def from_score(score):
    return "critical" if score >= 9 else "high" if score >= 7 else "medium" if score >= 4 else "low" if score > 0 else "info"


def sarif_severity(result, rule):
    for props in (result.get("properties") or {}, rule.get("properties") or {}):
        try:
            return from_score(float(props["security-severity"]))
        except (KeyError, TypeError, ValueError):
            pass
    level = result.get("level") or (rule.get("defaultConfiguration") or {}).get("level") or "warning"
    return LEVEL.get(level, "medium")


def sarif_findings(doc, source):
    found, suppressed = [], 0
    for run in doc.get("runs") or []:
        driver = (run.get("tool") or {}).get("driver") or {}
        tool = driver.get("name", source)
        rules = driver.get("rules") or []
        by_id = {r.get("id"): r for r in rules}
        for res in run.get("results") or []:
            if res.get("suppressions"):
                suppressed += 1
                continue
            idx = res.get("ruleIndex")
            rule = by_id.get(res.get("ruleId")) or (rules[idx] if isinstance(idx, int) and 0 <= idx < len(rules) else {})
            loc = ((res.get("locations") or [{}])[0].get("physicalLocation")) or {}
            where = (loc.get("artifactLocation") or {}).get("uri", "?")
            line = (loc.get("region") or {}).get("startLine")
            found.append({
                "tool": tool,
                "rule": res.get("ruleId") or rule.get("id") or "?",
                "severity": sarif_severity(res, rule),
                "where": f"{where}:{line}" if line else where,
                "msg": ((res.get("message") or {}).get("text") or "").strip().splitlines()[0:1],
            })
    return found, suppressed


def zap_findings(doc):
    found = []
    for site in doc.get("site") or []:
        for alert in site.get("alerts") or []:
            uris = [i.get("uri", "?") for i in alert.get("instances") or []]
            found.append({
                "tool": "zap",
                "rule": str(alert.get("pluginid", "?")),
                "severity": ZAP_RISK.get(str(alert.get("riskcode")), "medium"),
                "where": uris[0] if uris else site.get("@name", "?"),
                "msg": [alert.get("name") or alert.get("alert") or ""],
            })
    return found, 0


def collect(paths):
    files = []
    for p in paths:
        if os.path.isdir(p):
            files += sorted(glob.glob(os.path.join(p, "*.sarif")) + glob.glob(os.path.join(p, "zap.json")))
        else:
            files.append(p)
    return files


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("paths", nargs="+", help="report files or directories")
    ap.add_argument("--max-severity", default="low", choices=ORDER,
                    help="highest severity allowed to remain (default: low)")
    ap.add_argument("--limit", type=int, default=50, help="max findings to print")
    ap.add_argument("--root", default="", help="strip this directory from printed paths")
    args = ap.parse_args()

    files = collect(args.paths)
    if not files:
        print("gate: no reports found — a scan that did not run is not a clean scan", file=sys.stderr)
        return 2

    findings, suppressed = [], 0
    for f in files:
        try:
            with open(f, encoding="utf-8") as fh:
                doc = json.load(fh)
        except (OSError, ValueError) as e:
            print(f"gate: cannot read {f}: {e}", file=sys.stderr)
            return 2
        got, sup = zap_findings(doc) if "site" in doc else sarif_findings(doc, os.path.basename(f))
        findings += got
        suppressed += sup

    root = args.root.rstrip("/") + "/" if args.root else None
    for x in findings:
        x["where"] = x["where"].replace("file://", "")
        if root:
            x["where"] = x["where"].replace(root, "")

    rank = {s: i for i, s in enumerate(ORDER)}
    bad = sorted((x for x in findings if rank[x["severity"]] > rank[args.max_severity]),
                 key=lambda x: -rank[x["severity"]])
    counts = {s: sum(1 for x in findings if x["severity"] == s) for s in reversed(ORDER)}
    print(f"reports: {len(files)}  " + "  ".join(f"{s}={n}" for s, n in counts.items()) + f"  suppressed={suppressed}")
    for x in bad[: args.limit]:
        print(f"  [{x['severity'].upper():8}] {x['tool']}: {x['rule']}  {x['where']}  {' '.join(x['msg'])[:120]}")
    if len(bad) > args.limit:
        print(f"  ... {len(bad) - args.limit} more")
    if bad:
        print(f"GATE FAILED: {len(bad)} finding(s) above '{args.max_severity}'")
        return 1
    print(f"GATE PASSED: nothing above '{args.max_severity}'")
    return 0


if __name__ == "__main__":
    sys.exit(main())
