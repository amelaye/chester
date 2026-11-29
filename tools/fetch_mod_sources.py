#!/usr/bin/env python3
"""Télécharge les sources publiques des mods listés dans docs/mod_sources.txt (dernière version ContentDB).

Destination : .cache/mods_src/<dossier>/ (ignoré par git) + .cache/mods_src/MANIFEST.txt (version téléchargée).
Sert à rédiger les fiches des mods absents de l'audit d'Awards. Les archives sont des DONNÉES : rien n'est exécuté,
les chemins sont vérifiés à l'extraction. Déjà téléchargé : ignoré (--force pour retélécharger).
Usage : python3 tools/fetch_mod_sources.py [--force] [dossier …]
"""
import argparse
import hashlib
import io
import json
import os
import sys
import time
import urllib.parse
import urllib.request
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LIST = os.path.join(ROOT, "docs", "mod_sources.txt")
DEST = os.path.join(ROOT, ".cache", "mods_src")
API = "https://content.luanti.org"
UA = {"User-Agent": "chester-mod-sources"}
MAX_ZIP = 50 * 1024 * 1024


def entries():
    for line in open(LIST, encoding="utf-8"):
        line = line.split("#", 1)[0].strip()
        if line:
            folder, pkg = line.split(None, 1)
            yield folder, pkg.strip()


def get(url, binary=False):
    req = urllib.request.Request(url, headers=UA)
    with urllib.request.urlopen(req, timeout=60) as r:
        data = r.read(MAX_ZIP + 1)
    if len(data) > MAX_ZIP:
        raise ValueError("archive trop grosse")
    return data if binary else json.loads(data)


def extract(data, dest):
    root = os.path.realpath(dest)
    with zipfile.ZipFile(io.BytesIO(data)) as z:
        for info in z.infolist():
            target = os.path.realpath(os.path.join(dest, info.filename))
            if not target.startswith(root + os.sep):
                raise ValueError(f"chemin refusé dans l'archive : {info.filename}")
        z.extractall(dest)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--force", action="store_true")
    ap.add_argument("folders", nargs="*")
    a = ap.parse_args()
    os.makedirs(DEST, exist_ok=True)
    manifest = os.path.join(DEST, "MANIFEST.txt")
    done = {}
    if os.path.exists(manifest):
        for line in open(manifest, encoding="utf-8"):
            parts = line.rstrip("\n").split("\t")
            if len(parts) >= 3:
                done[parts[0]] = line.rstrip("\n")
    failed = 0
    for folder, pkg in entries():
        if a.folders and folder not in a.folders:
            continue
        dest = os.path.join(DEST, folder)
        if folder in done and os.path.isdir(dest) and not a.force:
            continue
        try:
            author, name = pkg.split("/", 1)
            base = f"{API}/api/packages/{urllib.parse.quote(author)}/{urllib.parse.quote(name)}"
            releases = get(base + "/releases/")
            if not releases:
                raise ValueError("aucune version publiée")
            rel = releases[0]
            data = get(urllib.parse.urljoin(API, rel["url"]), binary=True)   # URL absolue (CDN) ou relative
            if rel.get("sha256") and hashlib.sha256(data).hexdigest() != rel["sha256"]:
                raise ValueError("empreinte sha256 différente de celle annoncée par ContentDB")
            os.makedirs(dest, exist_ok=True)
            extract(data, dest)
            done[folder] = f"{folder}\t{pkg}\t{rel.get('title', '')}\t{rel.get('release_date', '')}"
            print(f"ok     {folder:24} {pkg} ({rel.get('title', '')})")
        except Exception as e:  # noqa: BLE001 — on continue avec les autres
            failed += 1
            print(f"ÉCHEC  {folder:24} {pkg} : {e}")
        time.sleep(0.5)                      # politesse envers ContentDB
    with open(manifest, "w", encoding="utf-8") as f:
        f.write("# dossier\tpaquet ContentDB\tversion\tdate\n")
        for k in sorted(done):
            f.write(done[k] + "\n")
    print(f"{len(done)} mod(s) dans {os.path.relpath(DEST, ROOT)}" + (f", {failed} échec(s)" if failed else ""))
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
