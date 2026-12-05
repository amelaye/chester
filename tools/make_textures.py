#!/usr/bin/env python3
"""Génère les textures du Guide de Chester (pixel art) dans textures/. Aucune dépendance : encodeur PNG intégré.

  chester_guide.png             32x32  icône du guide (bouton d'inventaire) : livre de cuir violet, dorures, visage de
                                       Chester en emblème, signet
  chester_guide_cover.png      144x180 couverture : cuir, cadre doré, « LE GUIDE DE CHESTER », Chester en buste dans
                                       un médaillon lauré, « CONSEILLER DE LA REINE »
  chester_guide_cover_en.png   144x180 la même en anglais (« CHESTER'S GUIDE », « ADVISOR TO THE QUEEN »)
  chester_guide_bg.png         128x128 cadre de la fenêtre (9-slice, bordure 24 px) : cuir, filet d'or, parchemin
  chester_guide_page.png        64x64  page de parchemin (9-slice, bordure 10 px)
  chester_guide_tab.png         48x16  onglet (9-slice, bordure 4 px) : cuir et liseré d'or
  chester_guide_tab_active.png  48x16  onglet actif : or

Le visage et le buste de Chester sont lus dans son skin (textures/chester_npc.png, format 64x32).
Déterministe (graines fixes) : relancer le script redonne exactement les mêmes fichiers.
Usage : python3 tools/make_textures.py [--preview DOSSIER]   (--preview : copies agrandies x8 pour les regarder)
"""
import argparse
import math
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


def read_png(path):
    """PNG 8 bits RGB ou RGBA -> Img (décodeur minimal : filtres 0 à 4, sans entrelacement)."""
    data = open(path, "rb").read()
    assert data[:8] == b"\x89PNG\r\n\x1a\n", path
    pos, idat, w, h, bpp = 8, b"", 0, 0, 4
    while pos < len(data):
        n, kind = struct.unpack(">I4s", data[pos:pos + 8])
        body = data[pos + 8:pos + 8 + n]
        if kind == b"IHDR":
            w, h, depth, ctype, _, _, interlace = struct.unpack(">IIBBBBB", body)
            assert depth == 8 and ctype in (2, 6) and interlace == 0, (path, depth, ctype, interlace)
            bpp = 4 if ctype == 6 else 3
        elif kind == b"IDAT":
            idat += body
        pos += 12 + n
    raw, stride, im = zlib.decompress(idat), w * bpp, Img(w, h)
    prev = bytearray(stride)
    for y in range(h):
        start = y * (stride + 1)
        f, line = raw[start], bytearray(raw[start + 1:start + 1 + stride])
        for i in range(stride):
            a = line[i - bpp] if i >= bpp else 0
            b = prev[i]
            c = prev[i - bpp] if i >= bpp else 0
            if f == 1:
                line[i] = (line[i] + a) & 255
            elif f == 2:
                line[i] = (line[i] + b) & 255
            elif f == 3:
                line[i] = (line[i] + (a + b) // 2) & 255
            elif f == 4:
                p = a + b - c
                pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                line[i] = (line[i] + (a if pa <= pb and pa <= pc else b if pb <= pc else c)) & 255
        for x in range(w):
            px = tuple(line[x * bpp:x * bpp + bpp])
            im.set(x, y, px if bpp == 4 else px + (255,))
        prev = line
    return im


def over(dst, src):
    """Composition « source par-dessus » de deux couleurs RGBA."""
    a = src[3] / 255
    if a >= 1 or dst[3] == 0:
        return src if a > 0 else dst
    return tuple(round(src[i] * a + dst[i] * (1 - a)) for i in range(3)) + (255,)


def shade(pal, level):
    return pal[max(0, min(len(pal) - 1, level))]


def lerp_level(base, dx, dy, w, h, strength=1.5):
    """Éclairage venant d'en haut à gauche : +strength en haut à gauche, -strength en bas à droite."""
    t = (dx / max(1, w - 1) + dy / max(1, h - 1)) / 2   # 0 en haut à gauche, 1 en bas à droite
    return base + round(strength * (0.5 - t) * 2)


# --- icône : livre ------------------------------------------------------------------------------------------------
def make_icon(rng, face):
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
    # emblème : le visage de Chester (8x8, tel quel) dans un cadre doré
    fx, fy = 12, 9
    for x in range(fx - 1, fx + 9):
        im.set(x, fy - 1, shade(GOLD, 5 if x < fx + 4 else 4))
        im.set(x, fy + 8, shade(GOLD, 2))
    for y in range(fy - 1, fy + 9):
        im.set(fx - 1, y, shade(GOLD, 4 if y < fy + 4 else 3))
        im.set(fx + 8, y, shade(GOLD, 2))
    for y in range(8):
        for x in range(8):
            im.set(fx + x, fy + y, face.get(x, y))
    for (x, y) in ((fx + 3, fy - 2), (fx + 4, fy - 2), (fx + 3, fy + 9), (fx + 4, fy + 9)):  # fleurons du cadre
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


# --- Chester : visage et buste lus dans son skin (format 64x32) ----------------------------------------------------
def chester_face(skin):
    """Visage 8x8 : face avant de la tête, couche « chapeau » (cheveux, monocle) composée par-dessus."""
    face = Img(8, 8)
    for y in range(8):
        for x in range(8):
            face.set(x, y, over(skin.get(8 + x, 8 + y), skin.get(40 + x, 8 + y)))
    return face


def chester_bust(skin, rows=8):
    """Buste 16 x (8 + rows) : la tête au-dessus des épaules (bras droit, torse, bras gauche = bras droit en miroir)."""
    face, im = chester_face(skin), Img(16, 8 + rows)
    for y in range(8):
        for x in range(8):
            im.set(4 + x, y, face.get(x, y))
    for y in range(rows):
        for x in range(4):
            im.set(x, 8 + y, skin.get(44 + x, 20 + y))         # bras droit : à gauche pour qui le regarde
            im.set(12 + x, 8 + y, skin.get(47 - x, 20 + y))
        for x in range(8):
            im.set(4 + x, 8 + y, skin.get(20 + x, 20 + y))     # torse : costume, chemise, cravate
    return im


# --- polices pixel (titres 5x7, devise 3x5) ---------------------------------------------------------------------------
BIG = {
    "A": (".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"),
    "C": (".###.", "#...#", "#....", "#....", "#....", "#...#", ".###."),
    "D": ("####.", "#...#", "#...#", "#...#", "#...#", "#...#", "####."),
    "E": ("#####", "#....", "#....", "####.", "#....", "#....", "#####"),
    "G": (".###.", "#...#", "#....", "#.###", "#...#", "#...#", ".###."),
    "H": ("#...#", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"),
    "I": ("###", ".#.", ".#.", ".#.", ".#.", ".#.", "###"),
    "L": ("#....", "#....", "#....", "#....", "#....", "#....", "#####"),
    "R": ("####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#"),
    "S": (".###.", "#...#", "#....", ".###.", "....#", "#...#", ".###."),
    "T": ("#####", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.."),
    "U": ("#...#", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."),
    "'": ("#", "#", ".", ".", ".", ".", "."),
    " ": ("...", "...", "...", "...", "...", "...", "..."),
}
SMALL = {
    "A": (".#.", "#.#", "###", "#.#", "#.#"), "C": (".##", "#..", "#..", "#..", ".##"),
    "D": ("##.", "#.#", "#.#", "#.#", "##."), "E": ("###", "#..", "##.", "#..", "###"),
    "H": ("#.#", "#.#", "###", "#.#", "#.#"), "I": ("###", ".#.", ".#.", ".#.", "###"),
    "L": ("#..", "#..", "#..", "#..", "###"), "N": ("#..#", "##.#", "#.##", "#..#", "#..#"),
    "O": (".#.", "#.#", "#.#", "#.#", ".#."), "Q": (".#.", "#.#", "#.#", "#.#", ".##"),
    "R": ("##.", "#.#", "##.", "#.#", "#.#"), "S": (".##", "#..", ".#.", "..#", "##."),
    "T": ("###", ".#.", ".#.", ".#.", ".#."), "U": ("#.#", "#.#", "#.#", "#.#", "###"),
    "V": ("#.#", "#.#", "#.#", "#.#", ".#."), " ": ("..", "..", "..", "..", ".."),
}


def text_width(text, font, gap=1):
    return sum(len(font[c][0]) for c in text) + gap * (len(text) - 1)


def draw_text(im, text, cx, y, font, scale=1, gap=1):
    """Texte doré, centré sur cx : reflet en haut des lettres, ombre portée d'un pixel en bas à droite."""
    x, h = round(cx - text_width(text, font, gap) * scale / 2), len(font["A"]) * scale
    pixels = set()
    for c in text:
        glyph = font[c]
        for gy, row in enumerate(glyph):
            for gx, ch in enumerate(row):
                if ch == "#":
                    for sy in range(scale):
                        for sx in range(scale):
                            pixels.add((x + gx * scale + sx, y + gy * scale + sy))
        x += (len(glyph[0]) + gap) * scale
    for (px, py) in pixels:
        if (px + 1, py + 1) not in pixels:
            im.set(px + 1, py + 1, OUTLINE)
    for (px, py) in pixels:
        t = (py - y) / max(1, h - 1)
        im.set(px, py, shade(GOLD, 5 if t < 0.25 else (4 if t < 0.7 else 3)))


# --- couverture ---------------------------------------------------------------------------------------------------------
SKY = [hexc(c) for c in ("314a7a", "40609a", "557cb6", "7399cc", "98b8df", "bcd3ee")]   # fond du portrait


def ellipse(x, y, cx, cy, rx, ry):
    """< 1 à l'intérieur : (centre du pixel - centre)² normalisé."""
    return ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2


def cover_base(rng, W, H, spine):
    im = Img(W, H)
    for y in range(H):
        for x in range(W):
            r = rng.random()
            noise = -1 if r < 0.10 else (1 if r > 0.95 else 0)
            if x <= spine:                                  # dos : plus sombre, arrondi (reflet puis ombre)
                lv = 2 + (1 if 3 <= x <= 5 else 0) - (1 if x >= spine - 1 else 0) + noise
            else:                                           # reflet en diagonale, tramé (pas de limite nette)
                t = ((x - spine) / (W - spine - 1) + y / (H - 1)) / 2
                lv = int(3 + 2.6 * (0.5 - t) + rng.random()) + noise
                if min(x - spine - 1, y, W - 1 - x, H - 1 - y) < 3:
                    lv -= 1                                 # bords usés, plus sombres
            im.set(x, y, shade(LEATHER, lv))
    for y in range(H):                                      # charnière entre le dos et la couverture
        im.set(spine + 1, y, LEATHER[0])
        im.set(spine + 2, y, LEATHER[4])
    for band in (18, 52, H - 56, H - 22):                   # nervures dorées du dos
        for x in range(1, spine + 1):
            im.set(x, band - 1, LEATHER[0])
            im.set(x, band, shade(GOLD, 5 if 3 <= x <= 5 else 4))
            im.set(x, band + 1, shade(GOLD, 3))
            im.set(x, band + 2, shade(GOLD, 1))
            im.set(x, band + 3, LEATHER[0])
    for x in range(W):
        im.set(x, 0, OUTLINE)
        im.set(x, H - 1, OUTLINE)
    for y in range(H):
        im.set(0, y, OUTLINE)
        im.set(W - 1, y, OUTLINE)
    for (x, y, ix, iy) in ((0, 0, 1, 1), (W - 1, 0, -1, 1), (0, H - 1, 1, -1), (W - 1, H - 1, -1, -1)):
        im.set(x, y, CLEAR)                                 # coins arrondis
        im.set(x + ix, y + iy, OUTLINE)
    return im


def gold_frame(im, x0, y0, x1, y1):
    """Filet doré : clair en haut et à gauche, sombre en bas et à droite, avec une ombre à l'intérieur."""
    for x in range(x0, x1 + 1):
        im.set(x, y0, shade(GOLD, 4))
        im.set(x, y1, shade(GOLD, 2))
        if x0 < x < x1:
            im.set(x, y0 + 1, LEATHER[1])
    for y in range(y0, y1 + 1):
        im.set(x0, y, shade(GOLD, 4))
        im.set(x1, y, shade(GOLD, 2))
        if y0 < y < y1:
            im.set(x0 + 1, y, LEATHER[1])


def corner_ornaments(im, x0, y0, x1, y1):
    """Fleurons dorés et rivet violet dans les coins du cadre intérieur."""
    for (cx, cy, sx, sy) in ((x0, y0, 1, 1), (x1, y0, -1, 1), (x0, y1, 1, -1), (x1, y1, -1, -1)):
        for i in range(8):
            for j in range(8 - i):
                if i + j == 7:
                    lv = 2                                  # hypoténuse dans l'ombre
                elif i == 0 or j == 0:
                    lv = 5 if i + j < 4 else 4
                else:
                    lv = 3 if (i + j) % 2 == 0 else 4
                im.set(cx + sx * j, cy + sy * i, shade(GOLD, lv))
        for (dx, dy, lv) in ((2, 2, 3), (3, 2, 2), (2, 3, 2), (3, 3, 1)):
            im.set(cx + sx * dx, cy + sy * dy, GEM[lv])


def leaf(im, lcx, lcy, dx, dy, length=3.3, width=1.6):
    """Feuille dorée en amande, orientée selon (dx, dy) : nervure claire, côté éclairé en haut à gauche."""
    for y in range(int(lcy) - 5, int(lcy) + 6):
        for x in range(int(lcx) - 5, int(lcx) + 6):
            ux, uy = x + 0.5 - lcx, y + 0.5 - lcy
            a, b = ux * dx + uy * dy, -ux * dy + uy * dx
            if (a / length) ** 2 + (b / width) ** 2 <= 1:
                lit = (ux + uy) < 0
                im.set(x, y, shade(GOLD, (5 if lit else 4) if abs(b) < 0.5 else (4 if lit else 2)))


def bow(im, cx, by):
    """Nœud de ruban rouge : deux boucles, le nœud, deux pans fourchus ; contour sombre."""
    ribbon = {}
    for y in range(by - 3, by + 4):
        for x in range(cx - 8, cx + 9):
            for side in (-1, 1):                            # boucles
                if ((x + 0.5 - (cx + 0.5 + side * 4)) / 3.4) ** 2 + ((y + 0.5 - by - 0.5) / 2.3) ** 2 <= 1:
                    ribbon[(x, y)] = 3 if y < by else (2 if y == by else 1)
    for k in range(6):                                      # pans
        for side in (-1, 1):
            x = cx + side * (1 + k // 2) - (1 if side < 0 else 0)
            for w in range(2):
                ribbon[(x + side * w, by + 2 + k)] = 2 if w == 0 else 1
    for side in (-1, 1):                                    # fourche au bout des pans
        ribbon.pop((cx + side * 4 - (1 if side < 0 else 0), by + 7), None)
    for x in range(cx - 1, cx + 2):                         # nœud
        for y in range(by - 1, by + 2):
            ribbon[(x, y)] = 3 if y == by - 1 else 2
    for (x, y) in ribbon:
        for (nx, ny) in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if (nx, ny) not in ribbon:
                im.set(nx, ny, OUTLINE)
    for (x, y), lv in ribbon.items():
        im.set(x, y, shade(RED, lv))


def laurel(im, cx, cy, rx, ry):
    """Deux branches de laurier doré le long du médaillon, nouées en bas par un ruban rouge."""
    for side in (-1, 1):
        for k in range(121):                                # tige
            th = math.radians(10 + 135 * k / 120)
            im.set(int(cx + side * rx * math.sin(th)), int(cy + ry * math.cos(th)), shade(GOLD, 2))
        for n, deg in enumerate(range(18, 146, 11)):       # feuilles, alternativement dehors et dedans
            th = math.radians(deg)
            px, py = cx + side * rx * math.sin(th), cy + ry * math.cos(th)
            tx, ty = side * rx * math.cos(th), -ry * math.sin(th)   # tangente, vers le bout de la branche
            norm = math.hypot(tx, ty)
            tx, ty = tx / norm, ty / norm
            out = 1 if n % 2 == 0 else -1
            nx, ny = side * math.sin(th) * out, math.cos(th) * out   # normale : dehors (out = 1) ou dedans
            dx, dy = (tx + nx) / math.sqrt(2), (ty + ny) / math.sqrt(2)   # la feuille part en biais
            leaf(im, px + dx * 2.8, py + dy * 2.8, dx, dy)
        th = math.radians(147)                              # feuille au bout de la branche
        tx, ty = side * rx * math.cos(th), -ry * math.sin(th)
        norm = math.hypot(tx, ty)
        leaf(im, cx + side * rx * math.sin(th) + 2.5 * tx / norm, cy + ry * math.cos(th) + 2.5 * ty / norm,
             tx / norm, ty / norm, 3.0, 1.4)
    bow(im, cx, int(cy + ry) + 1)


def medallion(im, rng, bust, cx, cy, rx, ry, ring=3, scale=4):
    """Portrait ovale : ciel, buste de Chester agrandi (pixels nets) détouré, anneau doré biseauté."""
    bw, bh = bust.w * scale, bust.h * scale
    bx, by = round(cx - bw / 2), round(cy - ry + 7)
    inside = set()
    for y in range(int(cy - ry - ring - 2), int(cy + ry + ring + 3)):
        for x in range(int(cx - rx - ring - 2), int(cx + rx + ring + 3)):
            e_in, e_out = ellipse(x, y, cx, cy, rx, ry), ellipse(x, y, cx, cy, rx + ring, ry + ring)
            if e_in < 1:
                inside.add((x, y))
                t = e_in ** 0.5
                lv = 5 if t < 0.45 else 4 if t < 0.7 else 3 if t < 0.9 else 2
                if (y + 0.5 - cy) > 0.35 * ry:
                    lv -= 1                                 # le ciel s'assombrit vers le bas
                if rng.random() < 0.05:
                    lv -= 1
                im.set(x, y, shade(SKY, lv))
            elif e_out < 1:
                n = (x + 0.5 - cx) / rx + (y + 0.5 - cy) / ry
                lv = 5 if n < -0.9 else 4 if n < -0.2 else 3 if n < 0.5 else 2
                if ellipse(x, y, cx, cy, rx + 1, ry + 1) < 1:
                    lv = 1                                  # biseau intérieur
                im.set(x, y, shade(GOLD, lv))
            elif ellipse(x, y, cx, cy, rx + ring + 1.2, ry + ring + 1.2) < 1:
                im.set(x, y, OUTLINE)
    for (bead, deg) in enumerate(range(0, 360, 30)):        # perles sur l'anneau
        th = math.radians(deg)
        im.set(int(cx + (rx + ring / 2) * math.cos(th)), int(cy + (ry + ring / 2) * math.sin(th)),
               GOLD[5] if bead % 2 == 0 else GOLD[4])
    body = set()
    for y in range(bh):
        for x in range(bw):
            px = bust.get(x // scale, y // scale)
            if px[3] and (bx + x, by + y) in inside:
                im.set(bx + x, by + y, px)
                body.add((bx + x, by + y))
    for (x, y) in body:                                     # détourage sombre du buste sur le ciel
        for (nx, ny) in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if (nx, ny) in inside and (nx, ny) not in body:
                im.set(nx, ny, hexc("1f2440"))


def sparkle(im, x, y):
    for (dx, dy, lv) in ((0, 0, 5), (1, 0, 3), (-1, 0, 3), (0, 1, 3), (0, -1, 3), (2, 0, 2), (-2, 0, 2),
                         (0, 2, 2), (0, -2, 2)):
        im.set(x + dx, y + dy, shade(GOLD, lv))


def make_cover(seed, bust, top, middle, bottom, motto, W=144, H=180, spine=12):
    rng = random.Random(seed)
    im = cover_base(rng, W, H, spine)
    cx = (spine + 3 + W) // 2                               # centre de la couverture (hors dos)
    gold_frame(im, spine + 8, 6, W - 7, H - 7)
    gold_frame(im, spine + 11, 9, W - 10, H - 10)
    corner_ornaments(im, spine + 11, 9, W - 10, H - 10)
    draw_text(im, top, cx, 17, BIG, scale=2)
    if middle:
        draw_text(im, middle, cx, 34, BIG)
        half = text_width(middle, BIG) // 2 + 5
    else:
        half = 2
    for side in (-1, 1):                                    # filets de part et d'autre du mot du milieu
        for k in range(half, half + 18):
            im.set(cx + side * k - (1 if side < 0 else 0), 37, shade(GOLD, 4 if k < half + 14 else 3))
        im.set(cx + side * (half + 19) - (1 if side < 0 else 0), 37, GOLD[5])
    if not middle:
        for (dx, dy) in ((0, -2), (-1, -1), (0, -1), (1, -1), (-2, 0), (-1, 0), (0, 0), (1, 0), (2, 0),
                         (-1, 1), (0, 1), (1, 1), (0, 2)):
            im.set(cx - 1 + dx if dx <= 0 else cx + dx - 1, 37 + dy, shade(GOLD, 5 if abs(dx) + abs(dy) < 2 else 3))
    mx, my, rx, ry = cx, 94, 27, 33
    laurel(im, mx, my, rx + 8, ry + 7)
    medallion(im, rng, bust, mx, my, rx, ry)
    for (sx, sy) in ((mx - 21, my - 44), (mx + 20, my - 44), (mx - 38, my - 30), (mx + 37, my - 30)):
        sparkle(im, sx, sy)
    draw_text(im, bottom, cx, 144, BIG, scale=2)
    draw_text(im, motto, cx, 162, SMALL)
    return im


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--preview", help="écrit aussi des copies agrandies x8 dans ce dossier")
    a = ap.parse_args()
    rng = random.Random(20261129)
    skin = read_png(os.path.join(OUT, "chester_npc.png"))
    bust = chester_bust(skin)
    images = {
        "chester_guide.png": make_icon(rng, chester_face(skin)),
        "chester_guide_bg.png": make_background(rng),
        "chester_guide_page.png": make_page(rng),
        "chester_guide_tab.png": make_tab(rng, False),
        "chester_guide_tab_active.png": make_tab(rng, True),
        # graine à part : les textures ci-dessus ne changent pas quand on retouche la couverture
        "chester_guide_cover.png": make_cover(20261205, bust, "LE GUIDE", "DE", "CHESTER", "CONSEILLER DE LA REINE"),
        "chester_guide_cover_en.png": make_cover(20261205, bust, "CHESTER'S", "", "GUIDE", "ADVISOR TO THE QUEEN"),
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
