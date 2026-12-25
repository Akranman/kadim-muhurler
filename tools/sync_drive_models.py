#!/usr/bin/env python3
"""
Kadim Mühürler — Google Drive -> Godot 4.3 3B Model (.glb) Senkronizasyon Aracı

Kullanım (Windows / Google Drive Desktop):
    python tools/sync_drive_models.py --local-drive-dir "G:/My Drive/KadimMuhurler-3D-Factory/exports"

Kullanım (Linux / Cloud - gdrive CLI):
    python tools/sync_drive_models.py --use-gdrive-cli --import-godot
"""

import argparse
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

CATEGORIES = ("hands", "enemies", "dungeon")


def sync_from_local_drive(source_root: Path, project_root: Path) -> int:
    if not source_root.exists():
        print(f"HATA: Kaynak klasör bulunamadı: {source_root}", file=sys.stderr)
        return 1

    copied = 0
    for cat in CATEGORIES:
        src_dir = source_root / cat
        dst_dir = project_root / "models" / cat
        if not src_dir.exists():
            continue
        dst_dir.mkdir(parents=True, exist_ok=True)
        for glb in sorted(src_dir.glob("*.glb")):
            target = dst_dir / glb.name
            if not target.exists() or glb.stat().st_mtime > target.stat().st_mtime or glb.stat().st_size != target.stat().st_size:
                shutil.copy2(glb, target)
                print(f"[KOPYALANDI] {cat}/{glb.name} ({glb.stat().st_size:,} bayt)")
                copied += 1
            else:
                print(f"[GÜNCEL]     {cat}/{glb.name}")
    print(f"\nToplam güncellenen .glb dosyası: {copied}")
    return 0


def _run_gdrive_json(args: list[str]) -> dict | list:
    cmd = ["gdrive", *args, "--json"]
    res = subprocess.run(cmd, check=True, capture_output=True, text=True)
    return json.loads(res.stdout)


def _find_child_folder(parent_id: str | None, name: str) -> str | None:
    query = ["readonly", "search", "--name-exact", name, "--type", "folder"]
    if parent_id:
        query.extend(["--parent-id", parent_id])
    data = _run_gdrive_json(query)
    items = data if isinstance(data, list) else data.get("files", [])
    for it in items:
        if it.get("name") == name:
            return it.get("id")
    return None


def sync_from_gdrive_cli(project_root: Path, root_name: str) -> int:
    root_id = _find_child_folder(None, root_name)
    if not root_id:
        print(f"HATA: Google Drive üzerinde '{root_name}' klasörü bulunamadı.", file=sys.stderr)
        return 1
    exports_id = _find_child_folder(root_id, "exports")
    if not exports_id:
        print(f"HATA: '{root_name}/exports' klasörü bulunamadı.", file=sys.stderr)
        return 1

    downloaded = 0
    for cat in CATEGORIES:
        cat_id = _find_child_folder(exports_id, cat)
        if not cat_id:
            continue
        dst_dir = project_root / "models" / cat
        dst_dir.mkdir(parents=True, exist_ok=True)
        listing = _run_gdrive_json(["readonly", "ls", cat_id, "--max", "100"])
        files = listing if isinstance(listing, list) else listing.get("files", [])
        for f in files:
            fname = f.get("name", "")
            fid = f.get("id", "")
            if not fname.endswith(".glb") or not fid:
                continue
            out_path = dst_dir / fname
            print(f"[İNDİRİLİYOR] {cat}/{fname} ...")
            subprocess.run(["gdrive", "readonly", "download", fid, "--out", str(out_path)], check=True)
            downloaded += 1
    print(f"\nToplam indirilen .glb dosyası: {downloaded}")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="Kadim Mühürler Google Drive .glb model senkronizasyonu")
    parser.add_argument("--project-root", type=Path, default=Path(__file__).resolve().parent.parent)
    parser.add_argument("--local-drive-dir", type=Path, help="Yerel Google Drive exports klasör yolu")
    parser.add_argument("--use-gdrive-cli", action="store_true", help="gdrive CLI ile indir")
    parser.add_argument("--drive-folder-name", default="KadimMuhurler-3D-Factory")
    parser.add_argument("--import-godot", action="store_true", help="İndirmeden sonra godot --headless --import çalıştır")
    parser.add_argument("--godot-bin", default=shutil.which("godot") or str(Path.home() / ".local/bin/godot"))
    args = parser.parse_args()

    if args.local_drive_dir:
        rc = sync_from_local_drive(args.local_drive_dir, args.project_root)
    elif args.use_gdrive_cli:
        rc = sync_from_gdrive_cli(args.project_root, args.drive_folder_name)
    else:
        parser.error("--local-drive-dir veya --use-gdrive-cli parametresinden birini belirtin.")
        return 2

    if rc == 0 and args.import_godot:
        print(f"\nGodot import çalıştırılıyor: {args.godot_bin}")
        subprocess.run([args.godot_bin, "--headless", "--path", str(args.project_root), "--import"], check=True)
    return rc


if __name__ == "__main__":
    raise SystemExit(main())
