"""Busca en un volcado de uiautomator un texto o descripción y escribe el centro 'x y'."""
import re
import sys
import xml.etree.ElementTree as ET

archivo, buscado = sys.argv[1], sys.argv[2]
for nodo in ET.parse(archivo).iter("node"):
    if buscado in (nodo.get("text", ""), nodo.get("content-desc", "")):
        x1, y1, x2, y2 = map(int, re.findall(r"\d+", nodo.get("bounds", "")))
        print((x1 + x2) // 2, (y1 + y2) // 2)
        sys.exit(0)
sys.exit(1)
