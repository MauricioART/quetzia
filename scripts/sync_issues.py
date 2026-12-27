"""Refresh a local, read-only projection of the Quetzia backlog."""
from __future__ import annotations

import argparse
from datetime import datetime, timezone
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile

REPO = "MauricioART/quetzia"
CACHE = Path(__file__).resolve().parents[1] / ".cache/github/snapshot.json"
ID = re.compile(r"^QUETZIA-\d{3,}\b", re.ASCII)
DEPENDENCY = re.compile(r"\b(QUETZIA-\d{3,})\b")
SCHEMA = 1


def utc_now() -> str:
    return datetime.now(timezone.utc).isoformat()


def parse_dependencies(body: str) -> list[str] | None:
    section = re.search(r"^## Dependencias\s*\n(.*?)(?=^## |\Z)", body, re.M | re.S)
    if section is None:
        return None
    content = section[1].strip()
    if content == "Sin dependencias previas.":
        return []
    lines = [line.strip() for line in content.splitlines() if line.strip()]
    matches = [DEPENDENCY.findall(line) for line in lines]
    if not matches or any(len(ids) != 1 for ids in matches):
        return None
    return list(dict.fromkeys(ids[0] for ids in matches))


def build_snapshot(payload: list, source: str) -> dict:
    if not isinstance(payload, list):
        raise ValueError("Expected REST issue array or paginated arrays")
    if payload and all(isinstance(page, list) for page in payload):
        payload = [issue for page in payload for issue in page]
    issues = {}
    numbers = set()
    for raw in payload:
        if not isinstance(raw, dict):
            raise ValueError("Invalid item in issue export")
        if "pull_request" in raw:
            continue
        match = ID.match(raw["title"])
        if not match:
            continue
        key = match[0]
        number = raw["number"]
        if key in issues or number in numbers:
            raise ValueError(f"Duplicate issue: {key} / #{number}")
        if type(number) is not int or number < 1 or raw["state"] not in ("open", "closed"):
            raise ValueError(f"Invalid issue metadata: {key}")
        if raw.get("repository_url") not in (None, f"https://api.github.com/repos/{REPO}"):
            raise ValueError(f"Wrong repository: {key}")
        body = raw["body"] or ""
        updated = raw["updated_at"]
        if not isinstance(body, str) or not isinstance(updated, str):
            raise ValueError(f"Invalid issue content: {key}")
        issues[key] = {
            "number": number, "title": raw["title"], "state": raw["state"],
            "updated_at": updated,
            "assignees": [a["login"] for a in raw.get("assignees", [])],
            "dependencies": parse_dependencies(body),
            "body_sha256": hashlib.sha256(body.encode()).hexdigest(),
            "body": body,
        }
        numbers.add(number)
    if not issues:
        raise ValueError("No QUETZIA issues; refusing to replace snapshot")
    return {"schema": SCHEMA, "repository": REPO, "synced_at": utc_now(),
            "source": source, "issues": dict(sorted(issues.items()))}


def write_snapshot(path: Path, snapshot: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    temp = None
    try:
        with tempfile.NamedTemporaryFile(mode="w", encoding="utf-8", dir=path.parent,
                                         delete=False) as file:
            temp = Path(file.name)
            json.dump(snapshot, file, ensure_ascii=False, indent=2)
            file.write("\n")
            file.flush()
            os.fsync(file.fileno())
        os.replace(temp, path)
    finally:
        if temp is not None:
            temp.unlink(missing_ok=True)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--cache", type=Path, default=CACHE)
    parser.add_argument("--input", type=Path, help="Complete, freshly fetched GitHub REST issue export")
    args = parser.parse_args()
    try:
        if args.input:
            payload = json.loads(args.input.read_text(encoding="utf-8"))
            source = "import (freshness of export must be verified by operator)"
        else:
            result = subprocess.run(
                ["gh", "api", "--paginate", "--slurp",
                 f"repos/{REPO}/issues?state=all&per_page=100"],
                capture_output=True, text=True, encoding="utf-8", timeout=120, check=True,
            )
            payload = json.loads(result.stdout)
            source = "gh api (paginated)"
        snapshot = build_snapshot(payload, source)
        write_snapshot(args.cache, snapshot)
        print(f"OK: {len(snapshot['issues'])} QUETZIA issues; {snapshot['synced_at']}; {source}")
        return 0
    except (OSError, ValueError, TypeError, KeyError, subprocess.SubprocessError) as exc:
        print(f"Sync failed ({type(exc).__name__}): {exc if isinstance(exc, ValueError) else 'check export or gh authentication/network'}. Previous snapshot retained.", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
