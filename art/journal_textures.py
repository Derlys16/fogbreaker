"""Textures du style « carnet de voyage » de Fogbreaker (fenêtre principale).

Génère des TGA 32 bits (taille en puissance de 2) dans Fogbreaker/Media/journal/ :
  page.tga     page de carnet vieillie, sombre (le texte clair et doré y reste lisible)
  divider.tga  filet d'encre dorée avec un losange central (sous les titres de section)
  seal.tga     pastille ronde cerclée d'or (numéros d'étape)
  tick.tga     coche à l'encre (sous-zones explorées)
  tab.tga      onglet de cuir cousu (onglet inactif)
  tab_on.tga   onglet de cuir éclairé, liseré doré (onglet actif)
  corner.tga   ornement d'angle en filigrane doré
  compass.tga  rose des vents en filigrane (décor de fond, très discret)

Usage : python3 art/journal_textures.py
"""
import math
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parent.parent / "Fogbreaker" / "Media" / "journal"
GOLD = (214, 172, 96)
INK = (60, 38, 20)
SS = 4  # suréchantillonnage pour des traits lisses

rng = np.random.default_rng(7)
random.seed(7)


def save(img, name):
    OUT.mkdir(parents=True, exist_ok=True)
    img.save(OUT / name)


def value_noise(size, cells):
    small = rng.random((cells, cells)).astype(np.float32)
    img = Image.fromarray((small * 255).astype(np.uint8)).resize((size, size), Image.BICUBIC)
    return np.asarray(img, dtype=np.float32) / 255.0


def page():
    n = 512
    y, x = np.mgrid[0:n, 0:n].astype(np.float32)
    # vignette : centre plus clair, bords brûlés
    d = np.sqrt(((x - n / 2) / (n / 2)) ** 2 + ((y - n / 2) / (n / 2)) ** 2)
    v = np.clip(1 - d * 0.62, 0, 1) ** 1.4
    noise = (value_noise(n, 6) * 0.45 + value_noise(n, 18) * 0.35 + value_noise(n, 64) * 0.2) - 0.5
    grain = rng.normal(0, 0.035, (n, n)).astype(np.float32)
    lo = np.array([30, 21, 13], np.float32)
    hi = np.array([86, 63, 39], np.float32)
    t = np.clip(v + noise * 0.35 + grain, 0, 1)[..., None]
    rgb = lo + (hi - lo) * t
    img = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), "RGB")
    # fibres et taches
    over = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    dr = ImageDraw.Draw(over)
    for _ in range(900):
        x0, y0 = random.uniform(0, n), random.uniform(0, n)
        a = random.uniform(-0.4, 0.4)
        ln = random.uniform(4, 18)
        c = random.choice([(120, 92, 58, 22), (18, 12, 6, 26)])
        dr.line([(x0, y0), (x0 + math.cos(a) * ln, y0 + math.sin(a) * ln)], fill=c, width=1)
    for _ in range(7):
        cx, cy, r = random.uniform(0, n), random.uniform(0, n), random.uniform(25, 70)
        dr.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(14, 9, 4, 28))
    over = over.filter(ImageFilter.GaussianBlur(1.2))
    img = Image.alpha_composite(img.convert("RGBA"), over)
    save(img, "page.tga")


def stroke_img(w, h):
    return Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))


def down(img, w, h):
    return img.resize((w, h), Image.LANCZOS)


def divider():
    w, h = 256, 16
    img = stroke_img(w, h)
    dr = ImageDraw.Draw(img)
    cy = h * SS / 2
    mid = w * SS / 2
    # filet qui s'affine vers les bords
    for i in range(w * SS):
        dist = abs(i - mid) / mid
        thick = max(0.0, (1 - dist) ** 0.8) * 2.2 * SS
        a = int(255 * max(0.0, 1 - dist ** 2.2))
        if thick > 0.3:
            dr.line([(i, cy - thick / 2), (i, cy + thick / 2)], fill=GOLD + (a,))
    r = 4.5 * SS
    dr.polygon([(mid, cy - r), (mid + r, cy), (mid, cy + r), (mid - r, cy)], fill=GOLD + (255,))
    r2 = 2 * SS
    for off in (-10 * SS, 10 * SS):
        dr.ellipse([mid + off - r2, cy - r2, mid + off + r2, cy + r2], fill=GOLD + (230,))
    save(down(img, w, h), "divider.tga")


def seal():
    s = 32
    img = stroke_img(s, s)
    dr = ImageDraw.Draw(img)
    m = 2 * SS
    dr.ellipse([m, m, s * SS - m, s * SS - m], fill=(46, 30, 16, 235), outline=GOLD + (255,), width=2 * SS)
    m2 = 5 * SS
    dr.ellipse([m2, m2, s * SS - m2, s * SS - m2], outline=GOLD + (90,), width=SS)
    save(down(img, s, s), "seal.tga")


def tick():
    s = 32
    img = stroke_img(s, s)
    dr = ImageDraw.Draw(img)
    pts = [(6, 17), (13, 25), (27, 7)]
    pts = [(x * SS, y * SS) for x, y in pts]
    dr.line(pts, fill=(150, 196, 104, 255), width=4 * SS, joint="curve")
    save(down(img, s, s), "tick.tga")


def tab(active):
    w, h = 128, 32
    img = stroke_img(w, h)
    dr = ImageDraw.Draw(img)
    base = (104, 70, 40, 255) if active else (58, 38, 22, 245)
    edge = GOLD + (255,) if active else (128, 96, 58, 255)
    r = 8 * SS
    dr.rounded_rectangle([SS, SS, w * SS - SS, h * SS + r], radius=r, fill=base, outline=edge, width=SS * (2 if active else 1))
    # couture
    m = 4 * SS
    y = m
    x = m + 6 * SS
    while x < w * SS - m - 6 * SS:
        dr.line([(x, y), (x + 4 * SS, y)], fill=edge[:3] + (150,), width=SS)
        x += 8 * SS
    img = down(img, w, h)
    # léger dégradé vertical : le haut accroche la lumière
    a = np.asarray(img).astype(np.float32)
    grad = np.linspace(1.18, 0.82, h, dtype=np.float32)[:, None, None]
    a[..., :3] = np.clip(a[..., :3] * grad, 0, 255)
    save(Image.fromarray(a.astype(np.uint8), "RGBA"), "tab_on.tga" if active else "tab.tga")


def corner():
    s = 64
    img = stroke_img(s, s)
    dr = ImageDraw.Draw(img)
    c = GOLD + (235,)
    o = 3 * SS
    L = (s - 6) * SS
    dr.line([(o, o), (L, o)], fill=c, width=2 * SS)
    dr.line([(o, o), (o, L)], fill=c, width=2 * SS)
    o2 = 8 * SS
    L2 = (s - 22) * SS
    dr.line([(o2, o2), (L2, o2)], fill=GOLD + (140,), width=SS)
    dr.line([(o2, o2), (o2, L2)], fill=GOLD + (140,), width=SS)
    # volute
    r = 9 * SS
    dr.arc([o2, o2, o2 + 2 * r, o2 + 2 * r], 180, 270, fill=c, width=2 * SS)
    dr.ellipse([o - 3 * SS, o - 3 * SS, o + 3 * SS, o + 3 * SS], fill=c)
    save(down(img, s, s), "corner.tga")


def compass():
    s = 256
    img = stroke_img(s, s)
    dr = ImageDraw.Draw(img)
    c = s * SS / 2
    col = GOLD + (255,)
    for rad, w in ((118, 2), (108, 1), (70, 1)):
        R = rad * SS
        dr.ellipse([c - R, c - R, c + R, c + R], outline=col, width=w * SS)
    for k in range(32):
        a = k * math.pi / 16
        r1, r2 = 108 * SS, (100 if k % 4 else 92) * SS
        dr.line([(c + math.cos(a) * r1, c + math.sin(a) * r1), (c + math.cos(a) * r2, c + math.sin(a) * r2)], fill=col, width=SS)
    for k in range(8):
        a = k * math.pi / 4 - math.pi / 2
        long_ = 100 if k % 2 == 0 else 62
        tip = (c + math.cos(a) * long_ * SS, c + math.sin(a) * long_ * SS)
        w = 12 * SS if k % 2 == 0 else 8 * SS
        left = (c + math.cos(a - math.pi / 2) * w, c + math.sin(a - math.pi / 2) * w)
        right = (c + math.cos(a + math.pi / 2) * w, c + math.sin(a + math.pi / 2) * w)
        dr.polygon([tip, left, (c, c)], fill=col)
        dr.polygon([tip, right, (c, c)], outline=col, width=SS)
    save(down(img, s, s), "compass.tga")


if __name__ == "__main__":
    page(); divider(); seal(); tick(); tab(False); tab(True); corner(); compass()
    print("textures écrites dans", OUT)
