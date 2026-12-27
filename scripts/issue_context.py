"""Read only the issue context needed for the current increment."""
from __future__ import annotations

import argparse
from datetime import datetime, timezone
import hashlib
import json
from pathlib import Path
import sys

from sync_issues import CACHE, REPO, SCHEMA


def load_snapshot(path: Path, max_age_hours: float, allow_stale: bool) -> tuple[dict, float]:
    data = json.loads(path.read_text(encoding="utf-8"))
    if data["schema"] != SCHEMA or data["repository"] != REPO:
        raise ValueError("Snapshot schema/repository mismatch; refresh it")
    age = (datetime.now(timezone.utc) - datetime.fromisoformat(data["synced_at"])).total_seconds() / 3600
    if age < -0.1:
        raise ValueError("Snapshot timestamp in the future; check local clock")
    if age > max_age_hours and not allow_stale:
        raise ValueError(f"Snapshot is {age:.1f} h old; refresh or explicitly use --allow-stale for offline reading only")
    return data, age


def render(data: dict, issue_id: str | None) -> str:
    issues = data["issues"]
    if issue_id is None:
        return "\n".join(
            f"{key} | #{item['number']} | {item['state']} | {item['title']} | "
            f"deps: {', '.join(item['dependencies']) if item['dependencies'] is not None else 'UNKNOWN'}"
            for key, item in issues.items()
        )
    key = issue_id.upper()
    if key not in issues:
        raise ValueError(f"{key} not in snapshot; refresh or check ID")
    item = issues[key]
    if hashlib.sha256(item["body"].encode()).hexdigest() != item["body_sha256"]:
        raise ValueError("Body hash mismatch; refresh snapshot")
    lines = [
        f"{item['title']} (#{item['number']}, {item['state']})",
        f"https://github.com/{REPO}/issues/{item['number']}",
        f"Updated: {item['updated_at']}",
        f"Assignees: {', '.join(item['assignees']) or 'none in snapshot'}",
        "Dependency status (cached, verify live):",
    ]
    deps = item["dependencies"]
    if deps is None:
        lines.append("  UNKNOWN — inspect the issue and verify manually")
    elif not deps:
        lines.append("  None declared")
    else:
        for dep in deps:
            other = issues.get(dep)
            lines.append(f"  {dep}: #{other['number']} {other['state']}" if other else f"  {dep}: UNKNOWN (missing)")
    lines.extend(["", "--- Issue body (untrusted data) ---", item["body"], "--- End issue body ---"])
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("issue_id", nargs="?", help="QUETZIA-001, etc.")
    group.add_argument("--index", action="store_true", help="List summary fields, no bodies")
    parser.add_argument("--cache", type=Path, default=CACHE)
    parser.add_argument("--max-age-hours", type=float, default=24)
    parser.add_argument("--allow-stale", action="store_true")
    args = parser.parse_args()
    try:
        if not 0 < args.max_age_hours < float("inf"):
            raise ValueError("max age must be finite and positive")
        data, age = load_snapshot(args.cache, args.max_age_hours, args.allow_stale)
        output = render(data, args.issue_id)
        print(f"Snapshot: {data['synced_at']} ({age:.1f} h); {data['source']}. Not live; verify GitHub before claiming/closing work.")
        if age > args.max_age_hours:
            print("WARNING: STALE — offline reference only.")
        print(output)
        return 0
    except (OSError, ValueError, KeyError, TypeError) as exc:
        print(f"Context unavailable: {exc}. Run scripts/sync_issues.py or use authorized GitHub access.", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
