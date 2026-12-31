#!/usr/bin/env python3
"""Publish an unsigned IPA into an AltStore / SideStore source directory.

Writes (or updates) source.json and copies ski-tracker-<version>.ipa plus icon.png.
Keeps the newest --keep versions and deletes pruned IPA files. The source
bundleIdentifier is always the IPA's CFBundleIdentifier (the original id);
SideStore may append a Team ID suffix when it re-signs, but the source must
still list the identifier from the IPA's Info.plist.

Do not add marketplaceID or a top-level Build field: SideStore treats those as
a notarized (PAL) source and will refuse it.
"""

from __future__ import annotations

import argparse
import datetime as dt
import fcntl
import hashlib
import json
import os
import plistlib
import re
import shutil
import sys
import tempfile
import zipfile
from pathlib import Path

DEFAULT_BASE_URL = "https://ski-tracker.maxkendall.com/ios"
DEFAULT_BUNDLE_ID = "com.maxkendall.skitracker"
DEFAULT_KEEP = 5
SOURCE_NAME = "Fall Line: Ski Tracker"
APP_NAME = "Fall Line: Ski Tracker"
DEVELOPER_NAME = "Max Kendall"
APP_SUBTITLE = "Record ski days, map your runs, and share your location with your group."
APP_DESCRIPTION = (
    "Fall Line: Ski Tracker records your ski day: speed, runs, lifts and your track on the map. "
    "It can keep recording with the phone locked in your pocket, and share your "
    "position with a ski group if you join one."
)
TINT_COLOR = "#35C2FF"


def die(msg: str, code: int = 1) -> None:
    print(f"publish-ios-source: {msg}", file=sys.stderr)
    raise SystemExit(code)


def parse_args() -> argparse.Namespace:
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--ipa", required=True, type=Path, help="Path to the unsigned .ipa")
    p.add_argument(
        "--dir",
        type=Path,
        default=Path("/var/www/ski-tracker-ios"),
        help="Destination directory served at /ios/",
    )
    p.add_argument("--keep", type=int, default=DEFAULT_KEEP, help="Versions to retain")
    p.add_argument("--base-url", default=DEFAULT_BASE_URL, help="Public URL prefix, no trailing slash")
    p.add_argument("--icon", type=Path, default=None, help="PNG to publish as icon.png")
    p.add_argument("--date", default=None, help="ISO 8601 release date (default: now UTC)")
    p.add_argument("--notes", default=None, help="Version localizedDescription")
    p.add_argument(
        "--expected-bundle-id",
        default=DEFAULT_BUNDLE_ID,
        help="Refuse to publish if the IPA's CFBundleIdentifier differs",
    )
    return p.parse_args()


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def read_ipa_metadata(ipa: Path) -> dict:
    if not ipa.is_file():
        die(f"IPA not found: {ipa}")
    with zipfile.ZipFile(ipa) as z:
        info_names = [
            n
            for n in z.namelist()
            if n.endswith(".app/Info.plist") and n.count("/") == 2 and n.startswith("Payload/")
        ]
        if len(info_names) != 1:
            die(f"expected exactly one Payload/*.app/Info.plist, found {info_names!r}")
        info = plistlib.loads(z.read(info_names[0]))

        entitlements: set[str] = set()
        for name in z.namelist():
            low = name.lower()
            if low.endswith(".entitlements") or low.endswith(".xcent"):
                try:
                    plist = plistlib.loads(z.read(name))
                except Exception:
                    continue
                if isinstance(plist, dict):
                    entitlements.update(str(k) for k in plist.keys())

    skip = {"com.apple.developer.team-identifier", "application-identifier", "com.app.developer.team-identifier"}
    entitlements -= skip

    privacy = {}
    for key, value in info.items():
        if isinstance(key, str) and "UsageDescription" in key and isinstance(value, str):
            privacy[key] = value

    bundle_id = str(info.get("CFBundleIdentifier") or "")
    version = str(info.get("CFBundleShortVersionString") or "")
    build = str(info.get("CFBundleVersion") or "")
    min_os = info.get("MinimumOSVersion") or "15.0"
    name = info.get("CFBundleDisplayName") or info.get("CFBundleName") or APP_NAME
    if not bundle_id or not version or not build:
        die("IPA Info.plist is missing CFBundleIdentifier, CFBundleShortVersionString or CFBundleVersion")
    if not re.fullmatch(r"\d+\.\d+\.\d+", version):
        die(f"IPA CFBundleShortVersionString must match X.Y.Z, got {version!r}")
    if not re.fullmatch(r"\d+", build):
        die(f"IPA CFBundleVersion must be numeric, got {build!r}")
    return {
        "bundle_id": bundle_id,
        "version": version,
        "build": build,
        "min_os": str(min_os),
        "name": str(name),
        "privacy": privacy,
        "entitlements": sorted(entitlements),
        "size": ipa.stat().st_size,
        "sha256": sha256_file(ipa),
    }


def atomic_copy(src: Path, dest: Path) -> None:
    dest.parent.mkdir(parents=True, exist_ok=True)
    fd, tmp = tempfile.mkstemp(prefix=dest.name + ".", dir=dest.parent)
    tmp_path = Path(tmp)
    try:
        os.close(fd)
        shutil.copyfile(src, tmp_path)
        os.chmod(tmp_path, 0o644)
        tmp_path.replace(dest)
    except Exception:
        tmp_path.unlink(missing_ok=True)
        raise


def atomic_write_json(dest: Path, data: dict) -> None:
    dest.parent.mkdir(parents=True, exist_ok=True)
    fd, tmp = tempfile.mkstemp(prefix=dest.name + ".", dir=dest.parent)
    tmp_path = Path(tmp)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            json.dump(data, f, indent=2, ensure_ascii=False)
            f.write("\n")
        os.chmod(tmp_path, 0o644)
        tmp_path.replace(dest)
    except Exception:
        tmp_path.unlink(missing_ok=True)
        raise


def empty_source(meta: dict, base_url: str) -> dict:
    return {
        "name": SOURCE_NAME,
        "subtitle": "Updates for the Fall Line: Ski Tracker iPhone app",
        "description": (
            "Sideload Fall Line: Ski Tracker with SideStore or AltStore. Add this source once; "
            "new version tags appear as an Update button on the phone."
        ),
        "iconURL": f"{base_url}/icon.png",
        "website": "https://github.com/madmax755/fall-line",
        "tintColor": TINT_COLOR,
        "nsfw": False,
        "featuredApps": [meta["bundle_id"]],
        "apps": [
            {
                "name": meta["name"] or APP_NAME,
                "bundleIdentifier": meta["bundle_id"],
                "developerName": DEVELOPER_NAME,
                "subtitle": APP_SUBTITLE,
                "localizedDescription": APP_DESCRIPTION,
                "iconURL": f"{base_url}/icon.png",
                "tintColor": TINT_COLOR,
                "category": "utilities",
                "appPermissions": {
                    "entitlements": list(meta["entitlements"]),
                    "privacy": dict(meta["privacy"]),
                },
                "versions": [],
            }
        ],
        "news": [],
    }


def load_or_init_source(path: Path, meta: dict, base_url: str) -> dict:
    if not path.is_file():
        return empty_source(meta, base_url)
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except json.JSONDecodeError as e:
        die(f"existing source.json is not valid JSON: {e}")
    if not isinstance(data, dict) or not isinstance(data.get("apps"), list) or not data["apps"]:
        return empty_source(meta, base_url)
    app = data["apps"][0]
    if app.get("bundleIdentifier") != meta["bundle_id"]:
        die(
            f"source.json bundleIdentifier {app.get('bundleIdentifier')!r} "
            f"does not match IPA {meta['bundle_id']!r}"
        )
    # Refresh static metadata and permissions from this IPA (keep version history).
    # The official name is APP_NAME; the IPA's CFBundleDisplayName is the short
    # launcher label and is not what the source listing should show.
    data["name"] = SOURCE_NAME
    data["subtitle"] = "Updates for the Fall Line: Ski Tracker iPhone app"
    data["description"] = (
        "Sideload Fall Line: Ski Tracker with SideStore or AltStore. Add this source once; "
        "new version tags appear as an Update button on the phone."
    )
    app["name"] = APP_NAME
    app["subtitle"] = APP_SUBTITLE
    app["localizedDescription"] = APP_DESCRIPTION
    app["iconURL"] = f"{base_url}/icon.png"
    app["tintColor"] = TINT_COLOR
    app["appPermissions"] = {
        "entitlements": list(meta["entitlements"]),
        "privacy": dict(meta["privacy"]),
    }
    if not isinstance(app.get("versions"), list):
        app["versions"] = []
    data["iconURL"] = f"{base_url}/icon.png"
    data["nsfw"] = False
    data["featuredApps"] = [meta["bundle_id"]]
    # Strip fields that would make SideStore treat this as a notarized source.
    data.pop("marketplaceID", None)
    data.pop("Build", None)
    app.pop("marketplaceID", None)
    return data


def _version_sort_key(v: dict) -> tuple[int, int, int, int, str]:
    raw_ver = str(v.get("version") or "")
    m = re.fullmatch(r"(\d+)\.(\d+)\.(\d+)", raw_ver)
    if m:
        ver_tuple = (int(m.group(1)), int(m.group(2)), int(m.group(3)))
    else:
        ver_tuple = (0, 0, 0)
    raw_build = str(v.get("buildVersion") or "")
    build_num = int(raw_build) if raw_build.isdigit() else 0
    return (*ver_tuple, build_num, str(v.get("date") or ""))


def upsert_version(app: dict, entry: dict, keep: int) -> list[str]:
    versions = [v for v in app["versions"] if isinstance(v, dict)]
    # Deduplicate by version so replacing an IPA never leaves stale build metadata.
    versions = [v for v in versions if str(v.get("version")) != entry["version"]]
    versions.append(entry)
    versions.sort(key=_version_sort_key, reverse=True)
    kept = versions[:keep]
    app["versions"] = kept
    return [str(v.get("version")) for v in kept if v.get("version")]


def prune_ipas(dest: Path, kept_versions: list[str]) -> None:
    keep = {f"ski-tracker-{v}.ipa" for v in kept_versions}
    for path in dest.glob("ski-tracker-*.ipa"):
        if path.name not in keep:
            path.unlink()
            print(f"pruned {path.name}")


def validate_source(data: dict, meta: dict) -> None:
    if data.get("marketplaceID") or data.get("Build"):
        die("source.json must not contain marketplaceID or Build (SideStore would treat it as notarized)")
    apps = data.get("apps")
    if not isinstance(apps, list) or len(apps) != 1:
        die("source.json must list exactly one app")
    app = apps[0]
    for key in ("name", "bundleIdentifier", "developerName", "localizedDescription", "iconURL", "versions", "appPermissions"):
        if key not in app:
            die(f"app is missing required key {key!r}")
    if app["bundleIdentifier"] != meta["bundle_id"]:
        die("app bundleIdentifier does not match the IPA")
    versions = app["versions"]
    if not versions:
        die("source.json has no versions")
    latest = versions[0]
    for key in ("version", "buildVersion", "date", "downloadURL", "size"):
        if key not in latest:
            die(f"latest version is missing {key!r}")
    matching = [
        v for v in versions
        if v.get("version") == meta["version"] and str(v.get("buildVersion")) == meta["build"]
    ]
    if matching:
        entry = matching[0]
        for key in ("version", "buildVersion", "date", "downloadURL", "size"):
            if key not in entry:
                die(f"published version is missing {key!r}")
        if not isinstance(entry["size"], int) or entry["size"] != meta["size"]:
            die(f"published version size {entry.get('size')!r} != IPA size {meta['size']}")
    perms = app["appPermissions"]
    if not isinstance(perms, dict) or "entitlements" not in perms or "privacy" not in perms:
        die("appPermissions must include entitlements and privacy")
    for key in meta["privacy"]:
        if key not in perms["privacy"]:
            die(f"appPermissions.privacy is missing {key}")


def main() -> None:
    args = parse_args()
    if args.keep < 1:
        die("--keep must be at least 1")
    base_url = args.base_url.rstrip("/")
    ipa = args.ipa.resolve()
    dest = args.dir
    meta = read_ipa_metadata(ipa)
    if meta["bundle_id"] != args.expected_bundle_id:
        die(
            f"IPA bundle id is {meta['bundle_id']!r}, expected {args.expected_bundle_id!r}"
        )

    date = args.date or dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    notes = args.notes or f"Fall Line: Ski Tracker {meta['version']}"
    filename = f"ski-tracker-{meta['version']}.ipa"
    dest_path = (dest / filename).resolve()
    if dest_path.parent != dest.resolve():
        die(f"refusing unsafe output path: {filename!r}")
    download_url = f"{base_url}/{filename}"

    dest.mkdir(parents=True, exist_ok=True)
    lock_path = dest / ".publish.lock"
    lock_fd = os.open(lock_path, os.O_CREAT | os.O_RDWR, 0o600)
    with os.fdopen(lock_fd, "a+", encoding="utf-8") as lock_file:
        fcntl.flock(lock_file.fileno(), fcntl.LOCK_EX)
        source_path = dest / "source.json"
        data = load_or_init_source(source_path, meta, base_url)
        app = data["apps"][0]
        entry = {
            "version": meta["version"],
            "buildVersion": meta["build"],
            "date": date,
            "localizedDescription": notes,
            "downloadURL": download_url,
            "size": meta["size"],
            "sha256": meta["sha256"],
            "minOSVersion": meta["min_os"],
        }
        kept = upsert_version(app, entry, args.keep)
        validate_source(data, meta)
        retained = meta["version"] in kept

        if retained:
            atomic_copy(ipa, dest_path)

        if args.icon:
            if not args.icon.is_file():
                die(f"icon not found: {args.icon}")
            atomic_copy(args.icon, dest / "icon.png")
        elif not (dest / "icon.png").is_file():
            die("no icon.png in the destination and --icon was not given")

        atomic_write_json(source_path, data)
        prune_ipas(dest, kept)

    print(
        json.dumps(
            {
                "ok": True,
                "retained": retained,
                "bundleIdentifier": meta["bundle_id"],
                "version": meta["version"],
                "buildVersion": meta["build"],
                "minOSVersion": meta["min_os"],
                "size": meta["size"],
                "sha256": meta["sha256"],
                "downloadURL": download_url,
                "source": f"{base_url}/source.json",
                "versions": kept,
                "entitlements": meta["entitlements"],
                "privacy": list(meta["privacy"].keys()),
            },
            indent=2,
        )
    )


if __name__ == "__main__":
    main()
