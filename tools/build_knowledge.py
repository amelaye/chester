#!/usr/bin/env python3
"""Génère knowledge/{lore,regles,tutoriels,joueurs,constructions,lieux}/*.md à partir des pages DokuWiki du wiki
Minerland.

Joueurs : la liste vient de la page utilisateurs:start (joueurs marqués « (banni) » exclus, décision de
l'administratrice du 2026-11-29), puis chaque page de joueur ; les sous-pages de ses constructions
(utilisateurs:<joueur>:<page>) vont dans constructions/ (un bâtiment n'est pas un joueur).
Lieux : rubrique « Constructions à thèmes » de la barre latérale (sidebar), puis les sous-pages de chaque lieu.
Pages inexistantes ou sans texte (image seule) : pas de fiche.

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
import time
import unicodedata
import urllib.parse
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
    "lieux": "lieu, lieux, place, places, endroit, visiter, visit, batiment, building, quartier, district, "
             "construction, constructions",
    "joueurs": "joueur, joueuse, joueurs, player, players, membre, member, batisseur, builder, constructeur, "
               "construction, constructions, construit, built, build, qui, who",
    "constructions": "construction, constructions, construit, built, build, batiment, building",
}

# Lieux : rubrique « Constructions à thèmes » de la barre latérale du wiki, puis les sous-pages de chaque lieu
SIDEBAR = "sidebar"
PLACES_SECTION = "constructions a themes"
PLACE_WORDS = {   # mots en plus pour quelques lieux (FR + EN)
    "village:start": "beauvallon, capitale, capital, ville, town",
    "village:academie": "academie, academy, ecole, school, apprendre, learn",
    "village:dragon": "dragon, spawn",
    "village:mine_publique": "mine publique, public mine, miner, mining",
    "minitoulouse:start": "toulouse, mini toulouse, capitole",
    "village_romain": "rome, romain, roman, nouvelle rome, new rome",
    "sanandrayas:start": "western, far west, cowboy, san andrayas",
    "sakura_country:start": "japon, japonais, japan, japanese, sakura",
    "tatawine:start": "oriental, orient, desert, tatawine",
}

PLAYERS_INDEX = "utilisateurs:start"
PLAYERS_SKIP = {"utilisateurs:amelaye:start"}   # déjà dans PAGES (mots-clés et titre propres)
PLAYERS_WORDS = ("liste, list, tous, all, actif, actifs, active, nombre, beaucoup, most, principaux, main, "
                 "connus, famous, remarquable, notable, combien, how many")

# Faits confirmés par l'administratrice, placés en tête de la fiche de la page : page -> (titre, texte, source)
CONFIRMED = {
    "utilisateurs:amelaye:start": (
        "amelaye, la Reine de Minerland (administratrice du serveur)",
        "amelaye est la Reine de Minerland et l'administratrice du serveur Amelaye in Minerland : c'est elle qui "
        "l'héberge, met à jour le serveur et les mods et attribue les privilèges.",
        "administratrice, 2026-12-05"),
}

# page wiki -> (catégorie, mots en plus FR + EN, mods liés)
PAGES = {
    "lore": ("lore", "putsch, punition, divine, dieux, gods, armure violette, purple armor, chats, cats", ""),
    "utilisateurs:amelaye:start": ("joueurs", "amelaye, reine, queen, souveraine, royaume, kingdom, minerland, "
                                              "administratrice, administrateur, admin, administrator, hebergeuse, "
                                              "host, fondatrice, founder, chef, boss, proprietaire, owner", ""),
    "moderateurs": ("regles", "moderateur, moderateurs, moderator, moderators, staff, equipe, team", ""),
    "regles:start": ("regles", "", ""),
    "regles:comportement": ("regles", "comportement, behavior, behaviour, politesse, polite, insulte, insult, vol, "
                                      "steal, grief, casser, break, respect", ""),
    "regles:conseils": ("regles", "conseil, conseils, advice, tips, astuce", ""),
    "regles:construction": ("regles", "construction, construire, build, building, protection, proteger, protect, "
                                      "area, areas, terrain, land", "areas, protector"),
    "regles:trains": ("regles", "train, trains, rail, rails, railway, voie", "advtrains"),
    "spawn_station": ("tutoriels", "spawn, station, gare, cabine, cabines, teleportation, teleport", ""),
    "commencer:start": ("tutoriels", "commencer, commence, commences, commencé, debut, debuter, debute, debutant, "
                                     "debutante, premiers pas, premier pas, nouveau, nouvelle, nouveau joueur, "
                                     "arrive, arrivée, beginner, start, started, getting started, first steps, new, "
                                     "newbie, noob", ""),
    "commencer:tuto_arrivee": ("tutoriels", "arrivee, arrival, commence, commencer, debut, debute, debutant, "
                                          "beginner, construire, build, maison, "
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
        url = WIKI.format(page=urllib.parse.quote(page, safe=":"))
        req = urllib.request.Request(url, headers={"User-Agent": "chester-build-knowledge"})
        try:
            with urllib.request.urlopen(req, timeout=25) as r:
                data = r.read().decode("utf-8", "replace")
        except Exception as e:  # noqa: BLE001 — on garde les autres pages
            print(f"ÉCHEC  {page} : {e}")
            continue
        if not data.strip() or data.lstrip().lower().startswith(("<!doctype", "<html")):
            print(f"absent {page} (page inexistante)")
            continue
        with open(dest, "w", encoding="utf-8") as f:
            f.write(data)
        print(f"ok     {page} ({len(data)} caractères)")
        time.sleep(0.3)                      # politesse envers le wiki


def player_pages():
    """Pages des joueurs (depuis le cache) : {page: (catégorie, mots en plus, mods, propriétaire ou None)}."""
    out = {}
    src = find_source(PLAYERS_INDEX)
    if not src:
        return out
    parents = []
    for line in open(src, encoding="utf-8", errors="replace"):
        m = re.search(r"\[\[(utilisateurs:[^\]|]+)\|?([^\]]*)\]\]", line)
        if not m or "(banni)" in line:
            continue
        page, name = m.group(1).strip().lower(), inline(m.group(2)) or m.group(1).split(":")[1]
        parents.append((page, name))
        if page not in PLAYERS_SKIP:
            out[page] = ("joueurs", name_variants(name), "", None)
    # sous-pages : constructions liées depuis la page du joueur, puis depuis ces sous-pages (ex. un hôtel en
    # utilisateurs:amelaye:banoi:start et ses propres pages), toujours dans l'espace utilisateurs:<joueur>:
    queue, seen = list(parents), {p for p, _ in parents}
    while queue:
        page, name = queue.pop(0)
        src = find_source(page)
        if not src:
            continue
        ns = ":".join(page.split(":")[:2]) + ":"
        root = {ns[:-1], ns + "start"}      # la page du joueur elle-même, sous ses deux noms
        for link in re.findall(r"\[\[(utilisateurs:[^\]|#]+)", open(src, encoding="utf-8", errors="replace").read()):
            link = link.strip().lower()
            if link.startswith(ns) and link not in seen and link not in root and link not in PAGES:
                seen.add(link)
                out[link] = ("constructions", name_variants(name), "", name)
                queue.append((link, name))
    return out


def place_pages():
    """Lieux (depuis le cache) : {page: ("lieux", mots en plus, "", nom du lieu parent ou None)}."""
    out = {}
    src = find_source(SIDEBAR)
    if not src:
        return out
    roots, inside = [], False
    for line in open(src, encoding="utf-8", errors="replace"):
        if line.startswith("**"):
            inside = PLACES_SECTION in fold(line)
            continue
        m = inside and re.search(r"\[\[([^\]|]+)\|?([^\]]*)\]\]", line)
        if m:
            page, label = m.group(1).strip().lower(), inline(m.group(2)) or m.group(1)
            roots.append((page, label))
            out[page] = ("lieux", PLACE_WORDS.get(page, ""), "", None)
    for root, label in roots:
        src = find_source(root)
        if not src:
            continue
        ns = (root.rsplit(":", 1)[0] if ":" in root else root) + ":"
        for link in re.findall(r"\[\[([^\]|#]+)", open(src, encoding="utf-8", errors="replace").read()):
            link = link.strip().lower()
            if link.startswith(ns) and link != root and link not in out:
                out[link] = ("lieux", PLACE_WORDS.get(link, ""), "", label)   # le titre porte déjà le nom du lieu
    return out


def all_pages():
    pages = place_pages()
    pages.update(player_pages())
    pages[PLAYERS_INDEX] = ("joueurs", PLAYERS_WORDS, "", None)
    pages.update((k, v + (None,)) for k, v in PAGES.items())   # PAGES a toujours le dernier mot
    return pages


def players_overview(raw):
    """Page utilisateurs:start -> fiche « bâtisseurs », groupés selon les repères du wiki : astérisque = les plus
    actifs, gras = constructions qui valent le coup d'œil, italique = juste une maison. Bannis exclus."""
    groups = {"actifs": [], "remarquables": [], "autres": [], "maison": []}
    in_list = False
    for line in raw.splitlines():
        if re.match(r"^\s*=+\s*[A-Z]\s*=+\s*$", line):          # rubriques A, B, C… : la liste commence
            in_list = True
            continue
        m = re.match(r"^\s{2,}\*\s*(.*?)\s*$", line)
        if not in_list or not m or "(banni)" in line:
            continue
        entry = m.group(1)
        link = re.search(r"\[\[[^\]|]*\|?([^\]]*)\]\]", entry)
        name = inline(link.group(1)) if link and link.group(1) else inline(re.sub(r"\s\*$", "", entry))
        if not name:
            continue
        if re.search(r"\]\]\W*\s\*$", entry):
            group = "actifs"
        elif entry.startswith("**"):
            group = "remarquables"
        elif entry.startswith("//"):
            group = "maison"
        else:
            group = "autres"
        if fold(name) == "amelaye":
            name += " (la Reine de Minerland, administratrice du serveur)"
        groups[group].append(name)
    total = sum(len(v) for v in groups.values())
    labels = [
        ("actifs", "Les plus actifs", "Ceux qui ont fait le plus de constructions (bâtiments et trains) : "),
        ("remarquables", "Des constructions qui valent le coup d'œil", ""),
        ("autres", "Les autres bâtisseurs", ""),
        ("maison", "Peu actifs", "Ils n'ont pas fait de gros projets, juste une maison : "),
    ]
    sections = [("", [f"Le wiki du serveur présente {total} bâtisseurs, les « builders » du serveur (joueurs bannis "
                      "exclus). Chacun a sa page avec ses constructions."])]
    for key, heading, lead in labels:
        if groups[key]:
            sections.append((heading, split_long(lead + ", ".join(groups[key]) + ".")))
    return "Les bâtisseurs de Minerland (liste des joueurs)", sections, []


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


MEDIA = object()   # repère interne de convert() : image ou vidéo retirée


def dangling_colon(p):
    """« Voici sa maison : » -> « Voici sa maison. » (« ! » ou « ? » déjà présents : gardés)."""
    p = p.rstrip(" :\u00a0")
    return p if p.endswith((".", "!", "?", "…")) else p + "."


def name_variants(name):
    """« Luffy0805 » -> luffy0805, luffy ; « Serrot74 / Irresponsable » -> serrot74, serrot, irresponsable."""
    out = []
    for part in re.split(r"[\s/&,]+", fold(name)):
        part = part.strip("_-.")
        if part and part not in out:
            out.append(part)
        letters = re.sub(r"[\d_]+$", "", part)
        if len(letters) >= 3 and letters not in out:
            out.append(letters)
    return ", ".join(out)


def convert(raw):
    """Retourne (titre, [(section, [paragraphes])], [intertitres des sections faites seulement de photos])."""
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
        if re.match(r"^\s*(\{\{[^}]*\}\}\s*)+$", line):            # image ou vidéo seule (retirée)
            flush_par(); flush_items()
            sections[-1][1].append(MEDIA)
            continue
        if re.match(r"^\s*(-{4,})?\s*$", line):                 # ligne vide ou trait horizontal « ---- »
            flush_par(); flush_items()
            continue
        li = re.match(r"^\s{2,}[*-]\s*(.*)$", line)
        if li:
            flush_par()
            items.append(li.group(1))
            continue
        if line.lstrip().startswith(("^", "|")):                      # tableaux -> lignes de texte
            flush_par()
            row = re.sub(r"\{\{[^}]*\}\}", "", line)              # images d'abord : leur « | » n'est pas une cellule
            cells = [inline(c) for c in re.split(r"[|^]", row) if inline(c)]
            if cells:
                items.append(" : ".join(cells))
            continue
        flush_items()
        buf.append(line.strip())
    flush_par(); flush_items()
    cleaned, photos = [], []
    for heading, pars in sections:
        if heading and pars and all(p is MEDIA for p in pars):
            photos.append(heading)
        out = []
        for i, p in enumerate(pars):
            if p is MEDIA:
                continue
            nxt = next((q for q in pars[i + 1:]), None)
            if p.endswith(":") and (nxt is None or nxt is MEDIA):
                p = dangling_colon(p)       # « … : » suivi d'une image ou de rien : pas de suite, on ferme la phrase
            out.append(p)
        cleaned.append((heading, out))
    return title, [(s, p) for s, p in cleaned if p], photos


def keywords(page, title, sections, pages):
    cat, extra, _, _ = pages[page]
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


def render(page, src, pages):
    raw = open(src, encoding="utf-8", errors="replace").read()
    title, sections, photos = players_overview(raw) if page == PLAYERS_INDEX else convert(raw)
    cat, _, mods, owner = pages[page]
    confirmed = CONFIRMED.get(page)
    if not sections or sections[0][0] != "":
        sections.insert(0, ("", []))
    intro = sections[0][1]
    if confirmed:
        intro.insert(0, confirmed[1])
    if cat in ("joueurs", "constructions") and photos:   # montrées en photo, sans texte : leurs noms restent utiles
        intro.append("Constructions présentées en photo sur le wiki : " + " ; ".join(photos) + ".")
    sections = [(s, p) for s, p in sections if p]
    if not sections:
        return None
    title = title or page.split(":")[-1].replace("_", " ").capitalize()
    if confirmed:
        title = confirmed[0]
    elif cat == "constructions":
        title = f"{title} — construction de {owner}"
    elif cat == "joueurs" and page != PLAYERS_INDEX:
        title = f"{title} (joueur du serveur)"
    elif cat == "lieux" and owner:
        title = f"{title} — {owner}"
    head = ["---", f"titre: {title}", f"mots: {keywords(page, title, sections, pages)}"]
    if mods:
        head.append(f"mods: {mods}")
    if cat == "constructions":
        head.append("poids: 0.8")     # la fiche du joueur, qui résume ses bâtiments, passe devant
    head.append(f"source: wiki {page}" + (f" ; {confirmed[2]}" if confirmed else ""))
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
    minimum = 40 if cat in ("joueurs", "constructions") else 80
    if len(re.sub(r"\s+", "", "".join(p for _, ps in sections for p in ps))) < minimum:
        return None  # page d'index sans contenu utile
    return cat, page.replace(":start", "").replace(":", "_") + ".md", text


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--fetch", action="store_true")
    ap.add_argument("--check", action="store_true")
    a = ap.parse_args()
    if a.fetch:
        fetch(list(PAGES) + [PLAYERS_INDEX, SIDEBAR])
        done = set(PAGES) | {PLAYERS_INDEX, SIDEBAR}
        for _ in range(5):                   # joueurs et lieux, puis sous-pages, et leurs sous-pages…
            new = [pg for pg in all_pages() if pg not in done]
            if not new:
                break
            fetch(new)
            done.update(new)
    pages = all_pages()
    if a.check and not os.path.isdir(CACHE):
        print("knowledge-check : cache du wiki absent (.cache/wiki) — vérification ignorée "
              "(python3 tools/build_knowledge.py --fetch pour l'activer)")
        return

    outputs, missing = {}, []
    for page in pages:
        src = find_source(page)
        if a.check and src and not src.startswith(CACHE):
            src = None  # --check ne compare qu'avec le cache de référence (.cache/wiki)
        if not src:
            if pages[page][0] not in ("joueurs", "constructions"):  # page de joueur absente du wiki : normal
                missing.append(page)
            continue
        r = render(page, src, pages)
        if r:
            cat, name, text = r
            outputs[os.path.join(ROOT, "knowledge", cat, name)] = text

    stale, manual = [], 0
    for path, text in outputs.items():
        old = open(path, encoding="utf-8").read() if os.path.exists(path) else None
        if old is not None and "genere: oui" not in old:
            manual += 1                      # fiche reformulée à la main : on n'y touche plus
            continue
        if old != text:
            stale.append(path)
            if not a.check:
                os.makedirs(os.path.dirname(path), exist_ok=True)
                with open(path, "w", encoding="utf-8") as f:
                    f.write(text)
    # fiches générées dont la page n'est plus dans PAGES (qu'une source soit disponible ou non sur ce poste)
    # attendues : les fiches produites, et celles des pages sans source sur ce poste (on ne peut pas en juger) ;
    # une page qui ne produit plus rien (devenue vide) laisse une orpheline
    def path_of(pg):
        return os.path.join(ROOT, "knowledge", pages[pg][0], pg.replace(":start", "").replace(":", "_") + ".md")
    expected = set(outputs) | {path_of(pg) for pg in missing}
    for cat in ("lore", "regles", "tutoriels", "joueurs", "constructions", "lieux"):
        d = os.path.join(ROOT, "knowledge", cat)
        for name in (os.listdir(d) if os.path.isdir(d) else []):
            p = os.path.join(d, name)
            if p not in expected and "genere: oui" in open(p, encoding="utf-8").read():
                stale.append(p + " (orpheline)")

    print(f"{len(outputs)} fiche(s) générée(s), {len(stale)} modifiée(s), {manual} reformulée(s) laissée(s) telle(s)"
          + (f", pages absentes : {', '.join(missing)} (--fetch)" if missing else ""))
    if a.check and stale:
        for s in stale:
            print("  pas à jour :", os.path.relpath(s, ROOT))
        sys.exit(1)


if __name__ == "__main__":
    main()
