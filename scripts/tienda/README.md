# Tienda: catálogo e imágenes

- **Catálogo**: `public/tienda/catalogo.json` es la única fuente. La web lo importa en
  `src/content/tienda.ts` y la app puede leerlo publicado en `/tienda/catalogo.json`
  (las rutas de las fotos son relativas a la web).
- **Muestra**: mientras `"muestra": true`, la web enseña un aviso y la cesta no deja
  finalizar el pedido. Los artículos son reales con precios orientativos; envío
  (4,95 €, gratis desde 60 €) es una propuesta sin aprobar.
- **Imágenes**: renders orientativos sin logotipos (no usamos fotos de marcas sin
  derechos). Se cambian por las fotos del proveedor editando `fotos` en el JSON.
  Para regenerarlas: `node scripts/tienda/render.mjs [id…]` y
  `python3 -I scripts/tienda/componer.py /tmp/tienda-render public/tienda/img`.
- **Modelos 3D**: la ficha enseña «Girar en 3D» si el artículo tiene `modelo3d` en el JSON
  (`src` a un `.glb`, `alt`, `orientativo`). La app puede ignorar ese campo. Los de muestra
  (una pala y una raqueta, a escala real, sin logotipos) salen de `scripts/tienda/modelos3d.js`:
  `node scripts/tienda/exportar3d.mjs [id…]` (con `PREVIA=1` guarda capturas en /tmp/tienda-3d).
  Se comprimen con meshopt y WebP para que pesen menos de 1 MB. Si el proveedor cede modelos
  oficiales, basta con dejar su `.glb` en `public/tienda/3d/` y apuntar `modelo3d.src` a él.
  El visor (`src/components/tienda/Visor3D.tsx`) descarga Three.js y el modelo solo al pulsar.
