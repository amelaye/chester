#!/usr/bin/env python3
"""Génère les textures du Guide de Chester (pixel art) dans textures/. Aucune dépendance : encodeur PNG intégré.

  chester_guide.png             32x32  icône de l'objet : livre de cuir violet, dorures, emblème, signet
  chester_guide_bg.png         128x128 cadre de la fenêtre (9-slice, bordure 24 px) : cuir, filet d'or, parchemin
  chester_guide_page.png        64x64  page de parchemin (9-slice, bordure 10 px)
  chester_guide_tab.png         48x16  onglet (9-slice, bordure 4 px) : cuir et liseré d'or
  chester_guide_tab_active.png  48x16  onglet actif : or

Déterministe (graine fixe) : relancer le script redonne exactement les mêmes fichiers.
Usage : python3 tools/make_textures.py [--preview DOSSIER]   (--preview : copies agrandies x8 pour les regarder)
"""
import argparse
import os
import random
import struct
import zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "textures")


def hexc(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


# Palettes (du plus sombre au plus clair)
OUTLINE = hexc("1a0726")
LEATHER = [hexc(c) for c in ("2a0b3d", "3d1157", "521a72", "6a2391", "8233ad", "9c4bc6")]
GOLD = [hexc(c) for c in ("5c3d0c", "8c6118", "b98a25", "dcb33f", "f2d66b", "fff3b0")]
PARCH = [hexc(c) for c in ("a8864e", "c4a56d", "d9c08c", "e8d6aa", "f2e6c6", "faf3e0")]
RED = [hexc(c) for c in ("5e0b0b", "8f1616", "c02a22", "e05343")]
GEM = [hexc(c) for c in ("4a1070", "7a22b0", "a94ee0", "d79bff", "f6e2ff")]
CLEAR = (0, 0, 0, 0)


class Img:
    def __init__(self, w, h, fill=CLEAR):
        self.w, self.h = w, h
        self.px = [[fill] * w for _ in range(h)]

    def set(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[y][x] = c

    def get(self, x, y):
        return self.px[y][x]

    def rect(self, x0, y0, x1, y1, c):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.set(x, y, c)

    def save(self, path, scale=1):
        raw = b""
        for y in range(self.h * scale):
            row = self.px[y // scale]
            raw += b"\x00" + b"".join(bytes(row[x // scale]) for x in range(self.w * scale))

        def chunk(tag, data):
            return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

        png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", self.w * scale, self.h * scale, 8, 6, 0,
                                                                    0, 0))
        png += chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")
        with open(path, "wb") as f:
            f.write(png)


def shade(pal, level):
    return pal[max(0, min(len(pal) - 1, level))]


def lerp_level(base, dx, dy, w, h, strength=1.5):
    """Éclairage venant d'en haut à gauche : +strength en haut à gauche, -strength en bas à droite."""
    t = (dx / max(1, w - 1) + dy / max(1, h - 1)) / 2   # 0 en haut à gauche, 1 en bas à droite
    return base + round(strength * (0.5 - t) * 2)


# --- icône : livre ------------------------------------------------------------------------------------------------
def make_icon(rng):
    im = Img(32, 32)
    # épaisseur du bloc de pages (dessous et droite), puis couverture
    cx0, cy0, cx1, cy1 = 6, 3, 25, 26        # couverture (face avant)
    # pages : décalées de 2 px vers la droite et le bas
    for y in range(cy0 + 2, cy1 + 3):
        for x in range(cx0 + 2, cx1 + 3):
            if x > cx1 or y > cy1:
                stripe = (x + y) % 2 == 0
                lv = 4 if stripe else 3
                if y == cy1 + 2 or x == cx1 + 2:
                    lv = 2
                im.set(x, y, shade(PARCH, lv))
    # contour des pages
    for x in range(cx0 + 2, cx1 + 4):
        im.set(x, cy1 + 3, OUTLINE)
    for y in range(cy0 + 2, cy1 + 4):
        im.set(cx1 + 3, y, OUTLINE)
    # couverture en cuir avec grain
    for y in range(cy0, cy1 + 1):
        for x in range(cx0, cx1 + 1):
            lv = lerp_level(3, x - cx0, y - cy0, cx1 - cx0 + 1, cy1 - cy0 + 1, 1.4)
            r = rng.random()
            if r < 0.12:
                lv -= 1
            elif r > 0.93:
                lv += 1
            im.set(x, y, shade(LEATHER, lv))
    # dos (reliure) à gauche, plus sombre, avec nervures dorées
    for y in range(cy0, cy1 + 1):
        im.set(cx0, y, shade(LEATHER, 1))
        im.set(cx0 + 1, y, shade(LEATHER, 2))
        im.set(cx0 - 1, y, shade(LEATHER, 0))
    for band in (cy0 + 4, cy1 - 4):
        for x in range(cx0 - 1, cx0 + 2):
            im.set(x, band, shade(GOLD, 4 if x == cx0 else 3))
            im.set(x, band + 1, shade(GOLD, 2))
    # biseau de la couverture : arête claire en haut, sombre en bas et à droite
    for x in range(cx0 + 1, cx1 + 1):
        im.set(x, cy0, shade(LEATHER, 5))
        im.set(x, cy1, shade(LEATHER, 1))
    for y in range(cy0, cy1 + 1):
        im.set(cx1, y, shade(LEATHER, 1))
    # filet d'or intérieur
    fx0, fy0, fx1, fy1 = cx0 + 3, cy0 + 2, cx1 - 2, cy1 - 2
    for x in range(fx0, fx1 + 1):
        im.set(x, fy0, shade(GOLD, 4))
        im.set(x, fy1, shade(GOLD, 2))
    for y in range(fy0, fy1 + 1):
        im.set(fx0, y, shade(GOLD, 3))
        im.set(fx1, y, shade(GOLD, 2))
    # écoinçons dorés (coins de la couverture)
    for (ox, oy, sx, sy) in ((cx0 + 2, cy0 + 1, 1, 1), (cx1 - 1, cy0 + 1, -1, 1),
                             (cx0 + 2, cy1 - 1, 1, -1), (cx1 - 1, cy1 - 1, -1, -1)):
        for i in range(3):
            for j in range(3 - i):
                lv = 5 if (i == 0 and j == 0) else (4 if i + j == 1 else 3)
                im.set(ox + sx * j, oy + sy * i, shade(GOLD, lv))
    # emblème : anneau d'or et gemme violette
    ex, ey, R = 15.5, 13.5, 4.6
    for y in range(32):
        for x in range(32):
            d = ((x - ex) ** 2 + (y - ey) ** 2) ** 0.5
            if R - 1.3 <= d <= R + 0.5:
                light = (x - ex) + (y - ey) < 0
                im.set(x, y, shade(GOLD, 4 if light else 2))
            elif d < R - 1.3:
                lv = 2 + (1 if (x - ex) + (y - ey) < -1 else 0) - (1 if (x - ex) + (y - ey) > 2 else 0)
                im.set(x, y, shade(GEM, lv))
    im.set(14, 12, GEM[4])                     # reflet de la gemme
    im.set(13, 12, GEM[3])
    im.set(14, 11, GEM[3])
    for (x, y) in ((15, 7), (15, 20), (10, 13), (21, 13)):   # pointes de l'étoile autour de l'anneau
        im.set(x, y, shade(GOLD, 5))
    # plaque de titre
    for x in range(11, 21):
        im.set(x, 21, shade(GOLD, 3))
        im.set(x, 22, shade(GOLD, 1))
    for x in (12, 14, 15, 17, 19):             # « lettres » gravées
        im.set(x, 21, shade(GOLD, 5))
    # signet rouge qui dépasse en bas
    for y in range(cy1 + 1, 31):
        im.set(19, y, shade(RED, 3 if y < 29 else 2))
        im.set(20, y, shade(RED, 2 if y < 29 else 1))
    im.set(19, 31, CLEAR)
    im.set(20, 30, shade(RED, 1))
    im.set(19, 30, shade(RED, 2))
    # contour extérieur (coins arrondis)
    for x in range(cx0, cx1 + 1):
        im.set(x, cy0 - 1, OUTLINE)
        im.set(x, cy1 + 1, OUTLINE)
    for y in range(cy0, cy1 + 1):
        im.set(cx0 - 2, y, OUTLINE)
        im.set(cx1 + 1, y, OUTLINE)
    im.set(cx0 - 1, cy0 - 1, OUTLINE)
    im.set(cx0 - 1, cy1 + 1, OUTLINE)
    for (x, y) in ((19, cy1 + 1), (20, cy1 + 1)):
        im.set(x, y, shade(RED, 1))
    return im


# --- fond de fenêtre : cuir, filet d'or, parchemin ------------------------------------------------------------------
def make_background(rng, size=128, border=24):
    im = Img(size, size)
    for y in range(size):
        for x in range(size):
            d = min(x, y, size - 1 - x, size - 1 - y)     # distance au bord
            if d <= 1:
                c = OUTLINE
            elif d <= 13:
                lv = 3 + (1 if d <= 3 else 0) - (1 if d >= 12 else 0)
                if x < y and x < size - 1 - y:
                    pass
                lv += (1 if (x + y) < size * 0.5 else 0) - (1 if (x + y) > size * 1.5 else 0)
                r = rng.random()
                lv += -1 if r < 0.10 else (1 if r > 0.95 else 0)
                c = shade(LEATHER, lv)
            elif d == 14:
                c = shade(GOLD, 2)
            elif d == 15:
                c = shade(GOLD, 4 if (x + y) % 4 else 5)
            elif d == 16:
                c = shade(GOLD, 1)
            elif d <= 18:
                c = shade(LEATHER, 1)
            elif d <= 21:
                c = shade(PARCH, 1 + (d - 19))             # ombre portée sur le parchemin
            else:
                lv = 4
                r = rng.random()
                lv += -1 if r < 0.06 else (1 if r > 0.97 else 0)
                c = shade(PARCH, lv)
            im.set(x, y, c)
    # écoinçons dorés dans les coins de la bordure
    for (ox, oy, sx, sy) in ((2, 2, 1, 1), (size - 3, 2, -1, 1), (2, size - 3, 1, -1), (size - 3, size - 3, -1, -1)):
        for i in range(12):
            for j in range(12 - i):
                if i + j >= 11 or i == 0 or j == 0:
                    lv = 5 if i + j < 3 else 3
                else:
                    lv = 4 if (i + j) % 3 else 2
                im.set(ox + sx * j, oy + sy * i, shade(GOLD, lv))
        im.set(ox + sx * 3, oy + sy * 3, GEM[3])        # petit rivet violet
        im.set(ox + sx * 4, oy + sy * 3, GEM[2])
        im.set(ox + sx * 3, oy + sy * 4, GEM[1])
    return im


# --- page de parchemin ------------------------------------------------------------------------------------------------
def make_page(rng, size=64):
    im = Img(size, size)
    for y in range(size):
        for x in range(size):
            d = min(x, y, size - 1 - x, size - 1 - y)
            if d == 0:
                c = shade(PARCH, 0)
            elif d == 1:
                c = shade(PARCH, 2)
            elif d <= 4:
                c = shade(PARCH, 3)
            else:
                lv = 5
                r = rng.random()
                lv -= 1 if r < 0.08 else 0
                c = shade(PARCH, lv)
            im.set(x, y, c)
    return im


# --- onglets ----------------------------------------------------------------------------------------------------------
def make_tab(rng, active, w=48, h=16):
    im = Img(w, h)
    pal = GOLD if active else LEATHER
    for y in range(h):
        for x in range(w):
            d = min(x, y, w - 1 - x, h - 1 - y)
            if d == 0:
                c = shade(GOLD, 1) if active else OUTLINE
            elif d == 1:
                c = shade(GOLD, 5 if y < h / 2 else 2) if not active else shade(GOLD, 5 if y < h / 2 else 1)
            else:
                lv = (3 if active else 3) + (1 if y < h / 2 - 1 else 0) - (1 if y > h - 4 else 0)
                if not active:
                    r = rng.random()
                    lv += -1 if r < 0.08 else 0
                c = shade(pal, lv)
            im.set(x, y, c)
    for (x, y) in ((0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)):   # coins arrondis
        im.set(x, y, CLEAR)
    return im


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--preview", help="écrit aussi des copies agrandies x8 dans ce dossier")
    a = ap.parse_args()
    rng = random.Random(20261129)
    images = {
        "chester_guide.png": make_icon(rng),
        "chester_guide_bg.png": make_background(rng),
        "chester_guide_page.png": make_page(rng),
        "chester_guide_tab.png": make_tab(rng, False),
        "chester_guide_tab_active.png": make_tab(rng, True),
    }
    for name, im in images.items():
        im.save(os.path.join(OUT, name))
        if a.preview:
            os.makedirs(a.preview, exist_ok=True)
            scale = 8 if im.w <= 48 else 4
            im.save(os.path.join(a.preview, name), scale)
        print("écrit", os.path.join("textures", name), f"{im.w}x{im.h}")


if __name__ == "__main__":
    main()
