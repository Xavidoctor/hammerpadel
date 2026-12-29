#!/usr/bin/env python3
"""Comprueba que cada texto tr("...") de la app está en todos los archivos de idioma
y que cada traducción tiene los mismos huecos %@. Uso: python3 herramientas/comprobar-textos.py"""
import glob, json, re, sys, os
raiz = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
claves = set()
for f in glob.glob(os.path.join(raiz, 'App/Sources/*.swift')):
    s = open(f, encoding='utf-8').read()
    for m in re.finditer(r'tr\("((?:[^"\\]|\\.)*)"', s):
        claves.add(m.group(1).replace('\\n', '\n'))
mal = 0
for f in sorted(glob.glob(os.path.join(raiz, 'App/Recursos/textos/textos-*.json'))):
    t = json.load(open(f, encoding='utf-8'))
    for k in sorted(claves - set(t)):
        print(f'{os.path.basename(f)}: falta «{k}»'); mal += 1
    for k, v in t.items():
        if k.count('%@') != v.count('%@'):
            print(f'{os.path.basename(f)}: huecos distintos en «{k}»'); mal += 1
print('Textos: %d claves, %s' % (len(claves), 'todo bien' if not mal else f'{mal} problemas'))
sys.exit(1 if mal else 0)
