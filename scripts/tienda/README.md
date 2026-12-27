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
