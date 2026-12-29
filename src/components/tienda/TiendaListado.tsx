"use client";

import { useEffect, useMemo, useState } from "react";
import { articulos, tienda } from "@/content/tienda";
import { TarjetaArticulo } from "./TarjetaArticulo";

type Orden = "destacados" | "precio-asc" | "precio-desc" | "nombre";

/** Listado con filtros por deporte, categoría y marca. Sin JS se ve todo el catálogo. */
export function TiendaListado() {
  const [deporte, setDeporte] = useState("todos");
  const [categoria, setCategoria] = useState("todas");
  const [marca, setMarca] = useState("todas");
  const [orden, setOrden] = useState<Orden>("destacados");
  // ?categoria=palas (enlace desde la ficha de un artículo)
  useEffect(() => {
    const c = new URLSearchParams(location.search).get("categoria");
    // eslint-disable-next-line react-hooks/set-state-in-effect -- se lee la URL una vez al montar
    if (c && tienda.categorias.some((x) => x.id === c)) setCategoria(c);
  }, []);
  const marcas = useMemo(() => [...new Set(articulos.map((a) => a.marca))].sort((a, b) => a.localeCompare(b, "es")), []);

  const lista = useMemo(() => {
    const l = articulos.filter(
      (a) =>
        (deporte === "todos" || a.deportes.includes(deporte)) &&
        (categoria === "todas" || a.categoria === categoria) &&
        (marca === "todas" || a.marca === marca),
    );
    if (orden === "precio-asc") return [...l].sort((a, b) => a.precioCentimos - b.precioCentimos);
    if (orden === "precio-desc") return [...l].sort((a, b) => b.precioCentimos - a.precioCentimos);
    if (orden === "nombre") return [...l].sort((a, b) => a.nombre.localeCompare(b.nombre, "es"));
    return [...l].sort((a, b) => Number(b.destacado) - Number(a.destacado));
  }, [deporte, categoria, marca, orden]);

  return (
    <div className="tienda">
      <div className="tienda__filtros" role="group" aria-label="Filtrar artículos">
        <div className="chips" role="radiogroup" aria-label="Deporte">
          {[{ id: "todos", nombre: "Todo" }, ...tienda.deportes].map((d) => (
            <button key={d.id} type="button" role="radio" aria-checked={deporte === d.id} className="chip" onClick={() => setDeporte(d.id)}>
              {d.nombre}
            </button>
          ))}
        </div>
        <div className="chips chips--desliza" role="radiogroup" aria-label="Categoría">
          {[{ id: "todas", nombre: "Todo el catálogo" }, ...tienda.categorias].map((c) => (
            <button key={c.id} type="button" role="radio" aria-checked={categoria === c.id} className="chip chip--sm" onClick={() => setCategoria(c.id)}>
              {c.nombre}
            </button>
          ))}
        </div>
        <div className="tienda__selects">
          <label className="sel">
            <span>Marca</span>
            <select value={marca} onChange={(e) => setMarca(e.target.value)}>
              <option value="todas">Todas</option>
              {marcas.map((m) => <option key={m} value={m}>{m}</option>)}
            </select>
          </label>
          <label className="sel">
            <span>Ordenar</span>
            <select value={orden} onChange={(e) => setOrden(e.target.value as Orden)}>
              <option value="destacados">Destacados</option>
              <option value="precio-asc">Precio: de menor a mayor</option>
              <option value="precio-desc">Precio: de mayor a menor</option>
              <option value="nombre">Nombre</option>
            </select>
          </label>
        </div>
      </div>
      <p className="tienda__cuenta" aria-live="polite">{lista.length} {lista.length === 1 ? "artículo" : "artículos"}</p>
      {lista.length ? (
        <div className="tienda__rejilla">
          {lista.map((a, i) => <TarjetaArticulo key={a.id} a={a} prioridad={i < 4} />)}
        </div>
      ) : (
        <p className="hint">No hay artículos con esos filtros.</p>
      )}
    </div>
  );
}
