"""Package PortalTaxi, extract release changelog, and upload to CurseForge API."""

from __future__ import annotations

import json
import os
import pathlib
import re
import sys
import urllib.error
import urllib.request
import uuid
import zipfile


ROOT = pathlib.Path(__file__).resolve().parents[2]
ADDON_DIR = ROOT / "PortalTaxi"
TOC_FILE = ADDON_DIR / "PortalTaxi.toc"
CHANGELOG_FILE = ROOT / "CHANGELOG.md"


def read_toc_meta() -> tuple[str, str | None]:
    version = "1.2.0"
    project_id = None
    if TOC_FILE.exists():
        for line in TOC_FILE.read_text(encoding="utf-8").splitlines():
            m_ver = re.match(r"^##\s*Version:\s*(.+)$", line)
            if m_ver:
                version = m_ver.group(1).strip()
            m_cf = re.match(r"^##\s*X-Curse-Project-ID:\s*(\d+)\s*$", line)
            if m_cf:
                project_id = m_cf.group(1).strip()
    return version, project_id


def extract_changelog(tag_ver: str) -> str:
    if not CHANGELOG_FILE.exists():
        return f"Release {tag_ver}"
    text = CHANGELOG_FILE.read_text(encoding="utf-8")
    ver_num = tag_ver.lstrip("v")
    pat = re.compile(rf"^##\s+v?{re.escape(ver_num)}\b[^\n]*\n(.*?)(?=^##\s+|\Z)", re.M | re.S)
    m = pat.search(text)
    if m and m.group(1).strip():
        return f"## PortalTaxi {tag_ver}\n\n" + m.group(1).strip()
    return text.strip()[:4000]


def build_zip(out_zip: pathlib.Path) -> pathlib.Path:
    out_zip.parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(out_zip, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        for p in sorted(ADDON_DIR.rglob("*")):
            if p.is_file():
                zf.write(p, "PortalTaxi/" + p.relative_to(ADDON_DIR).as_posix())
    return out_zip


def api_get(url: str, token: str) -> object:
    req = urllib.request.Request(url, headers={"X-Api-Token": token, "User-Agent": "PortalTaxi-CI"})
    with urllib.request.urlopen(req, timeout=30) as resp:
        return json.loads(resp.read().decode("utf-8"))


def resolve_game_versions(token: str, override_spec: str) -> list[int]:
    versions = api_get("https://wow.curseforge.com/api/game/versions", token)
    if not isinstance(versions, list):
        raise RuntimeError(f"Unexpected game/versions response: {versions!r}")

    if override_spec.strip():
        wanted = [s.strip() for s in override_spec.split(",") if s.strip()]
        ids: list[int] = []
        for w in wanted:
            if w.isdigit():
                ids.append(int(w))
                continue
            for v in versions:
                name = str(v.get("name", ""))
                if name.lower() == w.lower() or w.lower() in name.lower():
                    ids.append(int(v["id"]))
                    break
        if ids:
            return sorted(set(ids))

    # CurseForge WoW: try Forever/1.60 first if listed, otherwise latest Classic Era (gameVersionTypeID 67408)
    forever_ids = [
        int(v["id"])
        for v in versions
        if "1.60" in str(v.get("name", "")) or "forever" in str(v.get("name", "")).lower()
    ]
    if forever_ids:
        return [max(forever_ids)]

    classic_era = [
        v for v in versions
        if v.get("gameVersionTypeID") == 67408
    ]
    if classic_era:
        latest_era = max(classic_era, key=lambda x: int(x.get("id", 0)))
        print(f"Selected latest CurseForge Classic Era version: {latest_era.get('name')} (id={latest_era.get('id')})")
        return [int(latest_era["id"])]

    # Broad fallback: any 1.15.x entry
    era_name = [v for v in versions if str(v.get("name", "")).startswith("1.15.")]
    if era_name:
        latest = max(era_name, key=lambda x: int(x.get("id", 0)))
        print(f"Selected 1.15.x version: {latest.get('name')} (id={latest.get('id')})")
        return [int(latest["id"])]

    raise RuntimeError("Could not resolve a WoW gameVersion ID from https://wow.curseforge.com/api/game/versions")


def encode_multipart(metadata: dict, zip_path: pathlib.Path) -> tuple[bytes, str]:
    boundary = "----PortalTaxiBoundary" + uuid.uuid4().hex
    parts: list[bytes] = []

    meta_json = json.dumps(metadata).encode("utf-8")
    parts.append(
        f"--{boundary}\r\n"
        f'Content-Disposition: form-data; name="metadata"\r\n'
        f"Content-Type: application/json\r\n\r\n".encode("utf-8") + meta_json + b"\r\n"
    )
    zip_bytes = zip_path.read_bytes()
    parts.append(
        f"--{boundary}\r\n"
        f'Content-Disposition: form-data; name="file"; filename="{zip_path.name}"\r\n'
        f"Content-Type: application/zip\r\n\r\n".encode("utf-8") + zip_bytes + b"\r\n"
    )
    parts.append(f"--{boundary}--\r\n".encode("utf-8"))
    return b"".join(parts), f"multipart/form-data; boundary={boundary}"


def write_summary(text: str) -> None:
    summary_path = os.environ.get("GITHUB_STEP_SUMMARY")
    if summary_path:
        with open(summary_path, "a", encoding="utf-8") as fh:
            fh.write(text + "\n")


def main() -> int:
    toc_ver, toc_pid = read_toc_meta()
    tag = os.environ.get("RELEASE_TAG", "").strip() or f"v{toc_ver}"
    if not tag.startswith("v"):
        tag = "v" + tag
    rel_type = os.environ.get("RELEASE_TYPE", "").strip().lower()
    if rel_type not in ("release", "beta", "alpha"):
        rel_type = "beta" if "beta" in tag.lower() else ("alpha" if "alpha" in tag.lower() else "release")

    dist_zip = build_zip(ROOT / "dist" / f"PortalTaxi-{tag}.zip")
    notes_file = ROOT / "dist" / "RELEASE_NOTES.md"
    changelog = extract_changelog(tag)
    notes_file.write_text(changelog, encoding="utf-8")
    print(f"Built {dist_zip} ({dist_zip.stat().st_size} bytes) for tag={tag}, releaseType={rel_type}")

    if "--package-only" in sys.argv:
        return 0

    token = os.environ.get("CF_API_TOKEN", "").strip()
    project_id = os.environ.get("CF_PROJECT_ID", "").strip() or (toc_pid or "")
    if not token or not project_id:
        msg = (
            "::warning::CurseForge upload skipped: configure GitHub Secret `CF_API_TOKEN` "
            "and Variable/Secret `CF_PROJECT_ID` (from your CurseForge addon sidebar)."
        )
        print(msg)
        write_summary("### CurseForge Upload Uebersprungen\nBitte in GitHub hinterlegen:\n- Secret `CF_API_TOKEN` (`https://authors.curseforge.com/account/api-tokens`)\n- Variable `CF_PROJECT_ID` (Project ID aus deiner CurseForge-Sidebar)")
        return 0

    game_versions = resolve_game_versions(token, os.environ.get("CF_GAME_VERSIONS", ""))
    metadata = {
        "changelog": changelog,
        "changelogType": "markdown",
        "displayName": f"PortalTaxi {tag}",
        "gameVersions": game_versions,
        "releaseType": rel_type,
    }
    body, content_type = encode_multipart(metadata, dist_zip)
    url = f"https://wow.curseforge.com/api/projects/{project_id}/upload-file"
    req = urllib.request.Request(
        url,
        data=body,
        headers={
            "X-Api-Token": token,
            "Content-Type": content_type,
            "User-Agent": "PortalTaxi-CI",
        },
        method="POST",
    )
    try:
        with urllib.request.urlopen(req, timeout=60) as resp:
            res = json.loads(resp.read().decode("utf-8"))
            print("CurseForge upload succeeded:", res)
            write_summary(f"### CurseForge Upload Erfolgreich\n- **Version:** `PortalTaxi {tag}`\n- **File ID:** `{res.get('id')}`\n- **GameVersions:** `{game_versions}`")
    except urllib.error.HTTPError as exc:
        err_body = exc.read().decode("utf-8", "replace")
        print(f"CurseForge upload HTTP {exc.code}: {err_body}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
