#!/usr/bin/env python3
"""Génère knowledge/{lore,regles,tutoriels}/*.md à partir des pages DokuWiki du wiki Minerland.

Sources (première trouvée pour chaque page) : .cache/wiki/ (rempli par --fetch), puis ../Awards/.wiki_cache/.
  --fetch   télécharge d'abord les pages de PAGES dans .cache/wiki/ (export brut, lecture seule du wiki)
  --check   n'écrit rien : code 1 si knowledge/ n'est pas à jour par rapport aux sources

Les fiches générées portent « genere: oui » : ne pas les éditer à la main (corriger ce script ou la page du wiki).
Les fiches de mods (knowledge/mods/) sont rédigées à la main et ne sont jamais touchées.
Format des fiches : skill knowledge-base. Aucune dépendance hors bibliothèque standard.
"""
import argparse
import os
import re
import sys
import unicodedata
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CACHE = os.path.join(ROOT, ".cache", "wiki")
SOURCES = [CACHE, os.path.join(ROOT, "..", "Awards", ".wiki_cache")]
WIKI = "https://www.amelaye-in-minerland.fr/doku.php?id={page}&do=export_raw"

CATEGORY_WORDS = {
    "lore": "lore, histoire, story, history, legende, legend, reine, queen, princesse, princess, roi, king, "
            "royaume, kingdom, minerland, beauvallon, amelaye, fiction",
    "regles": "regles, regle, reglement, rules, rule, interdit, forbidden, autorise, allowed, sanction, ban, kick",
    "tutoriels": "tutoriel, tuto, tutorial, guide, aide, help",
}

# page wiki -> (catégorie, mots en plus FR + EN, mods liés)
PAGES = {
    "lore": ("lore", "putsch, punition, divine, dieux, gods, armure violette, purple armor, chats, cats", ""),
    "village:start": ("lore", "beauvallon, village, capitale, capital, ville, town", ""),
    "village:academie": ("lore", "academie, academy, ecole, school, apprendre, learn", ""),
    "village:dragon": ("lore", "dragon", ""),
    "village:mine_publique": ("lore", "mine publique, public mine, miner, mining", ""),
    "utilisateurs:amelaye:start": ("lore", "amelaye, reine, queen, administratrice, admin, fondatrice, founder", ""),
    "moderateurs": ("regles", "moderateur, moderateurs, moderator, moderators, staff, equipe, team", ""),
    "regles:start": ("regles", "", ""),
    "regles:comportement": ("regles", "comportement, behavior, behaviour, politesse, polite, insulte, insult, vol, "
                                      "steal, grief, casser, break, respect", ""),
    "regles:conseils": ("regles", "conseil, conseils, advice, tips, astuce", ""),
    "regles:construction": ("regles", "construction, construire, build, building, protection, proteger, protect, "
                                      "area, areas, terrain, land", "areas, protector"),
    "regles:trains": ("regles", "train, trains, rail, rails, railway, voie", "advtrains"),
    "spawn_station": ("tutoriels", "spawn, station, gare, cabine, cabines, teleportation, teleport", ""),
    "commencer:start": ("tutoriels", "commencer, debut, debutant, beginner, start, nouveau, new", ""),
    "commencer:tuto_arrivee": ("tutoriels", "arrivee, arrival, debut, debutant, beginner, construire, build, maison, "
                                          "house, home, ou, where, spawn, voyager, travel, loin, far, distance", ""),
    "commencer:maison": ("tutoriels", "maison, house, home, construire, build", ""),
    "commencer:outils": ("tutoriels", "outil, outils, tool, tools, pioche, pickaxe", ""),
    "commencer:animaux": ("tutoriels", "animal, animaux, animals", ""),
    "tutoriels:start": ("tutoriels", "", ""),
    "tutoriels:capture": ("tutoriels", "capture, capturer, catch, attraper, lasso, filet, net", "mobs"),
    "tutoriels:dinosaures": ("tutoriels", "dinosaure, dinosaures, dinosaur, fossile, fossil, prehistoire", "paleotest"),
    "tutoriels:fruits_legumes": ("tutoriels", "fruit, fruits, legume, legumes, vegetable, culture, crop, cultiver, "
                                             "farm", "farming"),
    "tutoriels:celevator": ("tutoriels", "ascenseur, elevator, lift", "celevator"),
    "tutoriels:telesieges": ("tutoriels", "telesiege, telesieges, chairlift, remontee, teleski, ski", "chair_lift"),
    "tutoriels:pipeworks": ("tutoriels", "tuyau, tuyaux, pipe, pipes, tube, tubes", "pipeworks"),
    "tutoriels:armes_et_outils": ("tutoriels", "arme, armes, weapon, weapons, outil, outils, tool, tools", ""),
    "biomes:start": ("tutoriels", "biome, biomes", ""),
    "biomes:base": ("tutoriels", "biome, biomes", ""),
    "biomes:nether": ("tutoriels", "biome, nether, enfer, hell, portail, portal", "nether"),
    "biomes:caverealms": ("tutoriels", "biome, grotte, grottes, cave, caves, caverne", "caverealms"),
    "biomes:geodes": ("tutoriels", "biome, geode, geodes, cristal, crystal", ""),
    "biomes:ethereal": ("tutoriels", "biome, biomes, ethereal", "ethereal"),
    "train:start": ("tutoriels", "train, trains, gare, station, ligne, line, railway", "advtrains"),
    "metro:start": ("tutoriels", "metro, subway, underground", ""),
    "bus:start": ("tutoriels", "bus, autobus", ""),
    "bateaux:start": ("tutoriels", "bateau, bateaux, boat, boats, ship, port, navire", ""),
}

STOP = set("""le la les un une des du de d l et ou a au aux en dans sur pour par avec sans ce cet cette ces son sa ses
leur leurs qui que quoi dont il elle on nous vous ils elles est sont etre avoir fait faire plus tres tout tous
the a an of and or to in on for with is are be this that""".split())


def fold(s):
    s = unicodedata.normalize("NFD", s.lower())
    return "".join(c for c in s if unicodedata.category(c) != "Mn")


def find_source(page):
    fname = page.replace(":", "_") + ".txt"   # même nommage que ../Awards/tools/fetch_wiki.sh
    for d in SOURCES:
        p = os.path.join(d, fname)
        if os.path.isfile(p) and os.path.getsize(p) > 0:
            return p
    return None


def fetch(pages):
    os.makedirs(CACHE, exist_ok=True)
    for page in pages:
        dest = os.path.join(CACHE, page.replace(":", "_") + ".txt")
        req = urllib.request.Request(WIKI.format(page=page), headers={"User-Agent": "chester-build-knowledge"})
        try:
            with urllib.request.urlopen(req, timeout=25) as r:
                data = r.read().decode("utf-8", "replace")
        except Exception as e:  # noqa: BLE001 — on garde les autres pages
            print(f"ÉCHEC  {page} : {e}")
            continue
        if not data.strip():
            print(f"vide   {page} (page inexistante ?)")
            continue
        with open(dest, "w", encoding="utf-8") as f:
            f.write(data)
        print(f"ok     {page} ({len(data)} caractères)")


def inline(text):
    """Syntaxe DokuWiki en ligne -> texte brut."""
    text = re.sub(r"\{\{[^}]*\}\}", "", text)                         # images, médias
    text = re.sub(r"\[\[[^|\]]*\|([^\]]*)\]\]", r"\1", text)           # [[lien|texte]]
    text = re.sub(r"\[\[([^\]]*)\]\]", lambda m: m.group(1).split(":")[-1].replace("_", " "), text)
    text = re.sub(r"</?(?:adm|WRAP|wrap|note|box|color|font|sup|sub|del|ins|html|php|nowiki|code|file)[^>]*>", "",
                  text)
    text = re.sub(r"<[^>]{1,40}>", "", text)
    text = re.sub(r"\(\((.*?)\)\)", r" (\1)", text)                    # notes de bas de page
    text = text.replace("**", "").replace("__", "").replace("''", "")
    text = re.sub(r"(?<![:/])//(.+?)(?<![:/])//", r"\1", text)         # italique (pas les URL)
    text = re.sub(r"\\\\\s*", " ", text)                               # retours forcés
    text = re.sub(r"~~[A-Z]+~~", "", text)
    text = re.sub(r"[ \t]+", " ", text)
    return text.strip()


def split_long(par, limit=650):
    if len(par) <= limit:
        return [par]
    out, cur = [], ""
    for sentence in re.split(r"(?<=[.!?])\s+", par):
        if cur and len(cur) + len(sentence) + 1 > limit:
            out.append(cur)
            cur = sentence
        else:
            cur = (cur + " " + sentence).strip()
    if cur:
        out.append(cur)
    return out


def convert(raw):
    """Retourne (titre, [(section, [paragraphes])])."""
    title, sections = None, []
    current, buf, items = "", [], []

    def flush_par():
        nonlocal buf
        if buf:
            text = inline(" ".join(buf))
            if len(text) > 2:
                sections[-1][1].extend(split_long(text))
            buf = []

    def flush_items():
        nonlocal items
        if items:
            text = " ; ".join(i for i in (inline(x) for x in items) if i)
            if text:
                sections[-1][1].extend(split_long(text))
            items = []

    sections.append(("", []))
    for line in raw.splitlines():
        m = re.match(r"^\s*(=+)\s*(.*?)\s*=+\s*$", line)
        if m:
            flush_par(); flush_items()
            heading = inline(m.group(2))
            if title is None and len(m.group(1)) >= 5:
                title = heading
                continue
            current = heading
            sections.append((current, []))
            continue
        if re.match(r"^\s*$", line):
            flush_par(); flush_items()
            continue
        li = re.match(r"^\s{2,}[*-]\s*(.*)$", line)
        if li:
            flush_par()
            items.append(li.group(1))
            continue
        if line.lstrip().startswith(("^", "|")):                      # tableaux -> lignes de texte
            flush_par()
            cells = [inline(c) for c in re.split(r"[|^]", line) if inline(c)]
            if cells:
                items.append(" : ".join(cells))
            continue
        flush_items()
        buf.append(line.strip())
    flush_par(); flush_items()
    return title, [(s, p) for s, p in sections if p]


def keywords(page, title, sections):
    cat, extra, _ = PAGES[page]
    words = []
    for w in re.findall(r"[a-z0-9]+", fold(" ".join([title or ""] + [s for s, _ in sections]))):
        if len(w) >= 4 and w not in STOP:
            words.append(w)
    for chunk in (CATEGORY_WORDS[cat], extra):
        words += [w.strip() for w in chunk.split(",") if w.strip()]
    seen, out = set(), []
    for w in words:
        f = fold(w)
        if f not in seen:
            seen.add(f)
            out.append(f)
    return ", ".join(out)


def render(page, src):
    raw = open(src, encoding="utf-8", errors="replace").read()
    title, sections = convert(raw)
    if not sections:
        return None
    cat, _, mods = PAGES[page]
    title = title or page.split(":")[-1].replace("_", " ").capitalize()
    head = ["---", f"titre: {title}", f"mots: {keywords(page, title, sections)}"]
    if mods:
        head.append(f"mods: {mods}")
    head.append(f"source: wiki {page}")
    if cat == "lore":
        head.append("fiction: oui")
    head += ["genere: oui", "---", ""]
    body = []
    if cat == "lore":
        body += ["Ce lore est une fiction : les personnes citées sont des personnages, pas les vraies personnes.", ""]
    for heading, pars in sections:
        if heading:
            body += [f"## {heading}", ""]
        for p in pars:
            body += [p, ""]
    text = "\n".join(head + body).rstrip() + "\n"
    if len(re.sub(r"\s+", "", "".join(p for _, ps in sections for p in ps))) < 80:
        return None  # page d'index sans contenu utile
    return cat, page.replace(":start", "").replace(":", "_") + ".md", text


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--fetch", action="store_true")
    ap.add_argument("--check", action="store_true")
    a = ap.parse_args()
    if a.fetch:
        fetch(PAGES)
    if a.check and not os.path.isdir(CACHE):
        print("knowledge-check : cache du wiki absent (.cache/wiki) — vérification ignorée "
              "(python3 tools/build_knowledge.py --fetch pour l'activer)")
        return

    outputs, missing = {}, []
    for page in PAGES:
        src = find_source(page)
        if a.check and src and not src.startswith(CACHE):
            src = None  # --check ne compare qu'avec le cache de référence (.cache/wiki)
        if not src:
            missing.append(page)
            continue
        r = render(page, src)
        if r:
            cat, name, text = r
            outputs[os.path.join(ROOT, "knowledge", cat, name)] = text

    stale = []
    for path, text in outputs.items():
        old = open(path, encoding="utf-8").read() if os.path.exists(path) else None
        if old != text:
            stale.append(path)
            if not a.check:
                os.makedirs(os.path.dirname(path), exist_ok=True)
                with open(path, "w", encoding="utf-8") as f:
                    f.write(text)
    # fiches générées dont la page n'est plus dans PAGES (qu'une source soit disponible ou non sur ce poste)
    expected = {os.path.join(ROOT, "knowledge", PAGES[pg][0], pg.replace(":start", "").replace(":", "_") + ".md")
                for pg in PAGES}
    for cat in ("lore", "regles", "tutoriels"):
        d = os.path.join(ROOT, "knowledge", cat)
        for name in (os.listdir(d) if os.path.isdir(d) else []):
            p = os.path.join(d, name)
            if p not in expected and "genere: oui" in open(p, encoding="utf-8").read():
                stale.append(p + " (orpheline)")

    print(f"{len(outputs)} fiche(s) générée(s), {len(stale)} modifiée(s)"
          + (f", pages absentes : {', '.join(missing)} (--fetch)" if missing else ""))
    if a.check and stale:
        for s in stale:
            print("  pas à jour :", os.path.relpath(s, ROOT))
        sys.exit(1)


if __name__ == "__main__":
    main()
