/**
 * Tienda de pádel y tenis (artículos de otras marcas, vía dropshipping).
 *
 * La fuente única es public/tienda/catalogo.json: la web lo importa aquí y la app
 * 2train Hammer puede leer el mismo archivo publicado en /tienda/catalogo.json.
 *
 * [MUESTRA] 27/12/2026: aún no hay proveedor ni pasarela de pago. Los artículos
 * son reales con precios de mercado orientativos y las imágenes son renders
 * orientativos sin logotipos (scripts/tienda). Se sustituyen por el catálogo y
 * las fotos del proveedor cuando Xavi lo elija. No se aceptan pedidos.
 */
import datos from "../../public/tienda/catalogo.json";

export type FotoTienda = { src: string; miniatura: string; ancho: number; alto: number; alt: string; orientativa?: boolean };
export type ArticuloTienda = {
  id: string;
  marca: string;
  nombre: string;
  categoria: string;
  deportes: string[];
  precioCentimos: number;
  precioTexto: string;
  resumen: string;
  descripcion: string[];
  caracteristicas: { nombre: string; valor: string }[];
  tallas?: string[];
  etiquetas: string[];
  destacado: boolean;
  fotos: FotoTienda[];
  /** Opcional: modelo 3D girable en la ficha (GLB). La app puede ignorarlo. */
  modelo3d?: { src: string; alt: string; orientativo?: boolean };
};
export type Opcion = { id: string; nombre: string };

export const tienda = datos as unknown as {
  version: number;
  moneda: "EUR";
  ivaIncluido: boolean;
  muestra: boolean;
  avisoMuestra: string;
  envio: { costeCentimos: number; gratisDesdeCentimos: number; texto: string; propuesta: boolean };
  categorias: Opcion[];
  deportes: Opcion[];
  propios: { id: string; nombre: string; resumen: string; precioTexto: string; ruta: string; foto: { src: string; ancho: number; alto: number; alt: string } }[];
  productos: ArticuloTienda[];
};

export const articulos = tienda.productos;
export const articulo = (id: string) => articulos.find((a) => a.id === id);
export const rutaArticulo = (id: string) => `/tienda/${id}`;
export const nombreCategoria = (id: string) => tienda.categorias.find((c) => c.id === id)?.nombre ?? id;
export const nombreDeporte = (id: string) => tienda.deportes.find((d) => d.id === id)?.nombre ?? id;

export const euros = (centimos: number) =>
  new Intl.NumberFormat("es-ES", { style: "currency", currency: "EUR", minimumFractionDigits: centimos % 100 ? 2 : 0 }).format(centimos / 100);

/** Gastos de envío de un pedido según su subtotal (propuesta, sin aprobar). */
export const gastosEnvio = (subtotal: number) =>
  subtotal === 0 || subtotal >= tienda.envio.gratisDesdeCentimos ? 0 : tienda.envio.costeCentimos;

export function relacionados(a: ArticuloTienda, n = 4) {
  return articulos.filter((b) => b.id !== a.id && b.categoria === a.categoria).slice(0, n);
}
