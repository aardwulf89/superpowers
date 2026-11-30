#!/usr/bin/env python3
"""Report vale STE alerts only on lines a branch changed in skills/**/*.md.

Usage: python3 scripts/ste-changed.py [--base <ref>] [--config <vale.ini>]

--base defaults to `git merge-base HEAD main`. Uncommitted edits count, since
the diff compares the base with the working tree. Untracked skills files count
on every line. Prints one `path:line:col:Check:Message` line per alert on a
changed line and exits 1; otherwise prints a PASS line and exits 0. If git
or vale fails, prints one `ste-changed: …` line to stderr and exits 2.
"""
import argparse
import json
import os
import re
import subprocess
import sys

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
HUNK = re.compile(r"^@@ -\S+ \+(\d+)(?:,(\d+))? @@", re.M)


def die(message):
    sys.stderr.write(f"ste-changed: {message}\n")
    sys.exit(2)


def run(*cmd):
    try:
        return subprocess.run(cmd, capture_output=True, text=True)
    except FileNotFoundError:
        die(f"{cmd[0]} is not installed")


def git(*args):
    proc = run("git", "-C", REPO, *args)
    if proc.returncode:
        die(f"git {args[0]} failed: {proc.stderr.strip()}")
    return proc.stdout


def changed_lines(rel, base, untracked):
    """Map a changed skills file to its set of changed line numbers."""
    absolute = os.path.join(REPO, rel)
    if not os.path.exists(absolute):
        return set()
    if rel in untracked:
        with open(absolute, encoding="utf-8") as fh:
            return set(range(1, len(fh.read().splitlines()) + 1))
    diff = git("diff", "-U0", base, "--", rel)
    lines = set()
    for m in HUNK.finditer(diff):
        start = int(m.group(1))
        count = int(m.group(2) or 1)
        lines.update(range(start, start + count))
    return lines


parser = argparse.ArgumentParser()
parser.add_argument("--base")
parser.add_argument("--config",
                    default=os.path.expanduser("~/Projects/lairage/.vale.ini"))
args = parser.parse_args()

base = args.base or git("merge-base", "HEAD", "main").strip()

tracked = [p for p in git("diff", "--name-only", "-z", base, "--", "skills").split("\0") if p]
untracked = {p for p in git("ls-files", "-z", "--others", "--exclude-standard",
                            "--", "skills").split("\0") if p}
files = sorted(f for f in set(tracked) | untracked if f.endswith(".md"))

reported = []
if files:
    absolute = [os.path.join(REPO, f) for f in files if os.path.exists(os.path.join(REPO, f))]
    proc = run("vale", "--config", args.config, "--output", "JSON", *absolute)
    if proc.stdout.strip():
        data = json.loads(proc.stdout)
    else:
        if proc.returncode:
            die(f"vale failed: {proc.stderr.strip()}")
        data = {}
    for path, alerts in data.items():
        rel = os.path.relpath(os.path.realpath(path), os.path.realpath(REPO))
        changed = changed_lines(rel, base, untracked)
        for alert in alerts:
            if alert["Line"] in changed:
                col = alert["Span"][0]
                reported.append(f"{rel}:{alert['Line']}:{col}:{alert['Check']}:{alert['Message']}")

for line in reported:
    print(line)
if reported:
    sys.exit(1)
print("PASS: no STE alerts on changed lines")
