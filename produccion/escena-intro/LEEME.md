# Intro de portada (escena 1, propuesta 29-12-2026)

Orden pedido por Xavi: sin textos, luces apagadas, la máquina en la misma posición que la foto anterior,
se encienden los focos, la máquina gira hacia la cámara, lanza una bola a la pantalla y, en el impacto,
entra el titular (el texto es HTML, no va en el vídeo).

- Escena: `escena.js` (Three.js, mismo modelo de máquina que la escena 2; logo solo «HAMMER», como la real).
- Momentos clave en `T` (segundos). Si cambia `T.IMPACTO`, cambia también `IMPACTO` en `src/components/IntroInicio.tsx`.
- Render (raíz del repo servida con `python3 -m http.server 4700`):

```
ESCENA=escena-intro node produccion/escena-2/secuencia.mjs 1920 1080 render/intro-d 150
ESCENA=escena-intro node produccion/escena-2/secuencia.mjs 720 1280 render/intro-m 150
```

- Codificación (vídeo normal, se reproduce por tiempo):

```
ffmpeg -framerate 30 -i render/intro-d/f%04d.png -c:v libx264 -preset slow -crf 25 -pix_fmt yuv420p -movflags +faststart -an public/medios/intro/intro.mp4
ffmpeg -framerate 30 -i render/intro-m/f%04d.png -c:v libx264 -preset slow -crf 24 -pix_fmt yuv420p -movflags +faststart -an public/medios/intro/intro-m.mp4
```

  `inicio(-m).webp` = fotograma 0 (póster mientras carga) y `final(-m).webp` = último fotograma
  (lo que ven buscadores, movimiento reducido y visitas repetidas).
- Vista previa: `?intro=siempre` repite la intro aunque ya se haya visto en la sesión; `?intro=sin-menu` la muestra con el logo y el menú ocultos hasta el impacto.
