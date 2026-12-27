"use client";

import { useSyncExternalStore } from "react";

/**
 * Cesta de la tienda guardada en el navegador (localStorage). Sin servidor:
 * mientras la tienda sea de muestra no se envía ningún pedido.
 */
export type LineaCesta = { id: string; talla?: string; cantidad: number };

const CLAVE = "hp-cesta-v1";
const MAX = 20;
const oyentes = new Set<() => void>();
let cache: LineaCesta[] | null = null;
const VACIA: LineaCesta[] = [];

function leer(): LineaCesta[] {
  if (cache) return cache;
  try {
    const v = JSON.parse(localStorage.getItem(CLAVE) ?? "[]");
    cache = Array.isArray(v) ? v.filter((l) => typeof l?.id === "string" && Number.isInteger(l?.cantidad) && l.cantidad > 0) : [];
  } catch {
    cache = [];
  }
  return cache!;
}
function guardar(lineas: LineaCesta[]) {
  cache = lineas;
  try { localStorage.setItem(CLAVE, JSON.stringify(lineas)); } catch { /* modo privado: queda en memoria */ }
  oyentes.forEach((f) => f());
}
function suscribir(f: () => void) {
  oyentes.add(f);
  const onStorage = (e: StorageEvent) => { if (e.key === CLAVE) { cache = null; f(); } };
  addEventListener("storage", onStorage);
  return () => { oyentes.delete(f); removeEventListener("storage", onStorage); };
}

export function useCesta() {
  return useSyncExternalStore(suscribir, leer, () => VACIA);
}
export const mismaLinea = (a: LineaCesta, id: string, talla?: string) => a.id === id && (a.talla ?? "") === (talla ?? "");

export function anadir(id: string, cantidad = 1, talla?: string) {
  const ls = leer();
  const i = ls.findIndex((l) => mismaLinea(l, id, talla));
  if (i >= 0) guardar(ls.map((l, j) => (j === i ? { ...l, cantidad: Math.min(MAX, l.cantidad + cantidad) } : l)));
  else guardar([...ls, { id, talla, cantidad: Math.min(MAX, cantidad) }]);
}
export function cambiarCantidad(id: string, talla: string | undefined, cantidad: number) {
  const ls = leer();
  guardar(cantidad <= 0 ? ls.filter((l) => !mismaLinea(l, id, talla)) : ls.map((l) => (mismaLinea(l, id, talla) ? { ...l, cantidad: Math.min(MAX, cantidad) } : l)));
}
export function vaciar() { guardar([]); }
export const unidades = (ls: LineaCesta[]) => ls.reduce((s, l) => s + l.cantidad, 0);
