#!/usr/bin/env python3
"""Convert Firefox browsing history (places.sqlite) into browser tracker backups."""

from __future__ import annotations

import argparse
import base64
import configparser
import json
import os
import re
import secrets
import shutil
import sqlite3
import string
import time
from collections import defaultdict
from dataclasses import dataclass
from datetime import datetime
from pathlib import Path
from urllib.parse import urlparse

MAX_VISIT_DELTA_SECONDS = 180.0
ISOLATED_VISIT_SECONDS = 30.0
TMP_DB_PATH = Path("/tmp/places_copy.sqlite")
DEFAULT_TIME_TRACKER_OUTPUT = "timer_backup_firefox.json"
DEFAULT_STAYFREE_OUTPUT = "stayfree_firefox_backup.sfweb"
DEFAULT_TIME_TRACKER_TEMPLATE = (
    Path.home() / "Downloads" / "timer_backup_11_25_2026,_15_43_35.json"
)
DEFAULT_STAYFREE_TEMPLATE = (
    Path.home() / "StayFree 2026-11-25T10_23_45.463Z.sfweb"
)
META_VERSION = "4.7.1"
STAYFREE_MAGIC_PREFIX = base64.b64decode("usageenc")  # b"\xba\xc6\xa0y\xe9\xdc"
STAYFREE_BACKUP_VERSION = 8
STAYFREE_DEFAULT_INSTALL_ID = "32zfaw6cgk7gz"
NANOID_ALPHABET = string.ascii_letters + string.digits + "_-"
STAYFREE_HOST_RE = re.compile(
    r"^(?=.{1,255}$)[0-9A-Za-z_](?:(?:[0-9A-Za-z_]|-){0,61}[0-9A-Za-z_])?"
    r"(?:\.[0-9A-Za-z_](?:(?:[0-9A-Za-z_]|-){0,61}[0-9A-Za-z_])?)*\.?$"
)


@dataclass(frozen=True)
class EstimatedVisit:
    """Single HTTP/HTTPS visit with estimated dwell duration."""

    host: str
    path: str
    query: str
    started_us: int
    duration_sec: float


def find_default_firefox_profile(firefox_dir: Path | None = None) -> Path:
    """Locate the default Firefox profile directory under ~/.mozilla/firefox/."""
    base_dir = firefox_dir or (Path.home() / ".mozilla" / "firefox")
    if not base_dir.is_dir():
        raise FileNotFoundError(f"Firefox directory not found: {base_dir}")

    profiles_ini = base_dir / "profiles.ini"
    if profiles_ini.is_file():
        config = configparser.ConfigParser(interpolation=None)
        config.read(profiles_ini, encoding="utf-8")

        for section in config.sections():
            if section.startswith("Install") and "Default" in config[section]:
                candidate = base_dir / config[section]["Default"]
                if (candidate / "places.sqlite").is_file():
                    return candidate

        for section in config.sections():
            if section.startswith("Profile") and config[section].get("Default") == "1":
                path_val = config[section].get("Path")
                if not path_val:
                    continue
                is_relative = config[section].get("IsRelative", "1") == "1"
                candidate = (base_dir / path_val) if is_relative else Path(path_val)
                if (candidate / "places.sqlite").is_file():
                    return candidate

    for pattern in ("*.default-release", "*.default"):
        for candidate in sorted(base_dir.glob(pattern)):
            if (candidate / "places.sqlite").is_file():
                return candidate

    raise FileNotFoundError(
        f"Could not locate a default Firefox profile with places.sqlite in {base_dir}"
    )


def copy_places_db(profile_dir: Path, tmp_db: Path = TMP_DB_PATH) -> list[Path]:
    """Safely copy places.sqlite (and WAL/SHM sidecars if present) to a temp path."""
    src_db = profile_dir / "places.sqlite"
    if not src_db.is_file():
        raise FileNotFoundError(f"Database not found: {src_db}")

    copied: list[Path] = []
    for suffix in ("", "-wal", "-shm"):
        src = Path(f"{src_db}{suffix}")
        dst = Path(f"{tmp_db}{suffix}")
        if src.is_file():
            shutil.copy2(src, dst)
            copied.append(dst)
    return copied


def parse_http_url(url: str) -> tuple[str, str, str] | None:
    """Extract lowercase (hostname, path, query) for HTTP/HTTPS URLs."""
    try:
        parsed = urlparse(url)
    except ValueError:
        return None
    if parsed.scheme not in ("http", "https") or not parsed.hostname:
        return None
    path = parsed.path or "/"
    if not path.startswith("/"):
        path = "/" + path
    return parsed.hostname.lower(), path, parsed.query


def query_history_visits(db_path: Path) -> list[tuple[str, int]]:
    """Query (url, visit_date_microseconds) ordered chronologically."""
    conn = sqlite3.connect(str(db_path))
    try:
        cursor = conn.cursor()
        cursor.execute(
            """
            SELECT p.url, v.visit_date
            FROM moz_historyvisits AS v
            JOIN moz_places AS p ON v.place_id = p.id
            WHERE p.url IS NOT NULL
              AND v.visit_date IS NOT NULL
              AND v.visit_date > 0
            ORDER BY v.visit_date ASC
            """
        )
        return cursor.fetchall()
    finally:
        conn.close()


def estimate_visits(
    rows: list[tuple[str, int]],
    strip_www: bool = False,
) -> list[EstimatedVisit]:
    """Estimate per-visit dwell duration using consecutive same-domain deltas."""
    grouped: dict[str, list[tuple[int, str, str]]] = defaultdict(list)
    for url, visit_us in rows:
        parsed = parse_http_url(url)
        if parsed is None:
            continue
        host, path, query = parsed
        if strip_www and host.startswith("www."):
            host = host[4:]
        grouped[host].append((visit_us, path, query))

    estimated: list[EstimatedVisit] = []
    for host, visits in grouped.items():
        count = len(visits)
        for idx, (visit_us, path, query) in enumerate(visits):
            if idx < count - 1:
                delta_sec = max(0.0, (visits[idx + 1][0] - visit_us) / 1_000_000.0)
                duration_sec = min(delta_sec, MAX_VISIT_DELTA_SECONDS)
            else:
                duration_sec = ISOLATED_VISIT_SECONDS
            estimated.append(
                EstimatedVisit(
                    host=host,
                    path=path,
                    query=query,
                    started_us=visit_us,
                    duration_sec=duration_sec,
                )
            )

    estimated.sort(key=lambda v: v.started_us)
    return estimated


def load_time_tracker_template(template_path: Path | None) -> dict[str, object]:
    """Load __meta__, __limit__, __merge__, and __site__ defaults from an export file."""
    defaults: dict[str, object] = {
        "__meta__": {"version": META_VERSION, "ts": int(time.time() * 1000)},
        "__limit__": [],
        "__merge__": [{"origin": "__local_*__", "merged": "__local_files__"}],
        "__site__": {"categories": [], "sites": []},
    }
    if template_path is None or not template_path.is_file():
        return defaults

    with template_path.open("r", encoding="utf-8") as fh:
        raw = json.load(fh)

    meta = raw.get("__meta__", {})
    defaults["__meta__"] = {
        "version": meta.get("version", META_VERSION),
        "ts": int(time.time() * 1000),
    }
    for key in ("__limit__", "__merge__", "__site__"):
        if key in raw:
            defaults[key] = raw[key]
    return defaults


def build_time_tracker_backup(
    rows: list[tuple[str, int]],
    template_path: Path | None = None,
) -> dict[str, object]:
    """Build a backup dict matching timer_backup (v4.7.1) schema."""
    stats: dict[tuple[str, str], list[float]] = defaultdict(lambda: [0.0, 0])
    for visit in estimate_visits(rows, strip_www=False):
        day_key = datetime.fromtimestamp(visit.started_us / 1_000_000.0).strftime("%Y%m%d")
        bucket = stats[(visit.host, day_key)]
        bucket[0] += visit.duration_sec
        bucket[1] += 1

    stat_entries = [
        {
            "host": host,
            "date": date_str,
            "focus": int(round(seconds * 1000)),
            "time": int(visit_count),
        }
        for (host, date_str), (seconds, visit_count) in sorted(
            stats.items(), key=lambda kv: (kv[0][1], kv[0][0])
        )
    ]

    sections = load_time_tracker_template(template_path)
    return {
        "__meta__": sections["__meta__"],
        "__stat__": stat_entries,
        "__limit__": sections["__limit__"],
        "__merge__": sections["__merge__"],
        "__site__": sections["__site__"],
    }


def make_nanoid(length: int = 21) -> str:
    """Generate a NanoID string matching StayFree's ZodNanoID validator."""
    return "".join(secrets.choice(NANOID_ALPHABET) for _ in range(length))


def load_stayfree_template_meta(template_path: Path | None) -> tuple[int, str]:
    """Extract (version, createdBy installId) from a reference .sfweb file."""
    if template_path is None or not template_path.is_file():
        return STAYFREE_BACKUP_VERSION, STAYFREE_DEFAULT_INSTALL_ID

    raw = template_path.read_bytes()
    if raw.startswith(STAYFREE_MAGIC_PREFIX):
        raw = raw[len(STAYFREE_MAGIC_PREFIX) :]
    data = json.loads(raw.decode("utf-8"))

    version = int(data.get("version", STAYFREE_BACKUP_VERSION))
    stores = data.get("stores", {})
    for store_name in ("sessions_2", "page_views"):
        for item in stores.get(store_name, []):
            created_by = item.get("createdBy")
            if isinstance(created_by, str) and created_by:
                return version, created_by
    return version, STAYFREE_DEFAULT_INSTALL_ID


def build_stayfree_backup(
    rows: list[tuple[str, int]],
    template_path: Path | None = None,
) -> dict[str, object]:
    """Build a backup dict matching StayFree's .sfweb v8 schema."""
    version, created_by = load_stayfree_template_meta(template_path)
    page_views: list[dict[str, object]] = []
    sessions: list[dict[str, object]] = []

    for visit in estimate_visits(rows, strip_www=True):
        if not STAYFREE_HOST_RE.match(visit.host):
            continue
        started_ms = visit.started_us // 1000
        if started_ms <= 0:
            continue
        ended_ms = started_ms + int(round(visit.duration_sec * 1000))

        pv: dict[str, object] = {
            "id": make_nanoid(),
            "appId": visit.host,
            "path": visit.path,
        }
        if visit.query:
            pv["query"] = visit.query
        pv["createdBy"] = created_by
        pv["endedAt"] = ended_ms
        pv["startedAt"] = started_ms
        page_views.append(pv)

        sessions.append(
            {
                "id": make_nanoid(),
                "appId": visit.host,
                "createdBy": created_by,
                "endedAt": ended_ms,
                "startedAt": started_ms,
            }
        )

    return {
        "version": version,
        "stores": {
            "ads-2": [],
            "page_views": page_views,
            "sessions_2": sessions,
        },
    }


def cleanup_temp_files(paths: list[Path]) -> None:
    """Remove temporary SQLite files if they exist."""
    for path in paths:
        try:
            if path.exists():
                os.remove(path)
        except OSError:
            pass


def parse_args() -> argparse.Namespace:
    """Parse CLI arguments."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "-f",
        "--format",
        choices=("stayfree", "time-tracker"),
        default="stayfree",
        help="Target backup format (default: stayfree).",
    )
    parser.add_argument(
        "-t",
        "--template",
        type=Path,
        default=None,
        help="Reference export file for metadata/settings.",
    )
    parser.add_argument(
        "-o",
        "--output",
        type=Path,
        default=None,
        help="Output file path.",
    )
    return parser.parse_args()


def main() -> None:
    """Locate default profile, export browser tracker backup, and clean up."""
    args = parse_args()
    profile_dir = find_default_firefox_profile()
    copied_files: list[Path] = []
    try:
        copied_files = copy_places_db(profile_dir, TMP_DB_PATH)
        rows = query_history_visits(TMP_DB_PATH)
    finally:
        cleanup_temp_files(copied_files)

    if args.format == "stayfree":
        template = args.template or (
            DEFAULT_STAYFREE_TEMPLATE if DEFAULT_STAYFREE_TEMPLATE.is_file() else None
        )
        output = args.output or (Path.cwd() / DEFAULT_STAYFREE_OUTPUT)
        payload = build_stayfree_backup(rows, template_path=template)
        json_bytes = json.dumps(
            payload, separators=(",", ":"), ensure_ascii=False
        ).encode("utf-8")
        output.write_bytes(STAYFREE_MAGIC_PREFIX + json_bytes)

        sessions = payload["stores"]["sessions_2"]
        unique_hosts = len({s["appId"] for s in sessions})
        total_ms = sum(s["endedAt"] - s["startedAt"] for s in sessions)
        print(f"Profile: {profile_dir}")
        print(f"Visits processed: {len(rows)} (exported: {len(sessions)})")
        print(f"Unique hosts: {unique_hosts}")
        print(f"Total tracked time: {total_ms}ms ({total_ms / 3_600_000:.2f}h)")
        print(f"Saved: {output}")
        return

    template = args.template or (
        DEFAULT_TIME_TRACKER_TEMPLATE if DEFAULT_TIME_TRACKER_TEMPLATE.is_file() else None
    )
    output = args.output or (Path.cwd() / DEFAULT_TIME_TRACKER_OUTPUT)
    payload = build_time_tracker_backup(rows, template_path=template)
    with output.open("w", encoding="utf-8") as fh:
        json.dump(payload, fh, indent=4, ensure_ascii=False)

    stat_rows = payload["__stat__"]
    unique_hosts = len({entry["host"] for entry in stat_rows})
    total_focus_ms = sum(entry["focus"] for entry in stat_rows)
    total_visits = sum(entry["time"] for entry in stat_rows)
    print(f"Profile: {profile_dir}")
    print(f"Visits processed: {len(rows)} (HTTP/HTTPS exported: {total_visits})")
    print(f"Stat entries: {len(stat_rows)} across {unique_hosts} hosts")
    print(f"Total focus time: {total_focus_ms}ms ({total_focus_ms / 3_600_000:.2f}h)")
    print(f"Saved: {output}")


if __name__ == "__main__":
    main()
