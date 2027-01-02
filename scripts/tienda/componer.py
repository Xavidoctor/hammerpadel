"""Pone los renders sobre el fondo de estudio y guarda WebP en public/tienda/img.

python3 -I scripts/tienda/componer.py [carpeta_png] [carpeta_salida]
Cada render da dos tamaños: <id>-<vista>.webp (1000 px) y <id>-<vista>-600.webp.
"""
import sys
from pathlib import Path
from PIL import Image

ent = Path(sys.argv[1] if len(sys.argv) > 1 else "/tmp/tienda-render")
sal = Path(sys.argv[2] if len(sys.argv) > 2 else "public/tienda/img")
sal.mkdir(parents=True, exist_ok=True)
T = 1000


def fondo():
    # degradado radial grafito, igual que el fondo de las fotos de producto de la web
    peq = Image.new("RGB", (250, 250))
    px = peq.load()
    c0, c1 = (74, 79, 87), (24, 25, 30)
    for y in range(250):
        for x in range(250):
            d = min(1.0, (((x - 125) / 150) ** 2 + ((y - 112) / 150) ** 2) ** 0.5)
            px[x, y] = tuple(round(c0[i] + (c1[i] - c0[i]) * d) for i in range(3))
    return peq.resize((T, T), Image.BICUBIC)


BG = fondo()
for p in sorted(ent.glob("*.png")):
    im = Image.open(p).convert("RGBA")
    out = BG.copy()
    out.paste(im, (0, 0), im)
    out.save(sal / f"{p.stem}.webp", quality=84, method=5)
    out.resize((600, 600), Image.LANCZOS).save(sal / f"{p.stem}-600.webp", quality=80, method=5)
    print(p.stem)
