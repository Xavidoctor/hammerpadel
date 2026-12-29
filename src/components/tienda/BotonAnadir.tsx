"use client";

import Link from "next/link";
import { useEffect, useId, useRef, useState } from "react";
import { anadir } from "./cesta";

export function BotonAnadir({ id, tallas, nombre, precioTexto }: { id: string; tallas?: string[]; nombre?: string; precioTexto?: string }) {
  const uid = useId();
  const caja = useRef<HTMLDivElement>(null);
  // barra fija de compra en móvil cuando el botón principal queda fuera de la vista
  const [barra, setBarra] = useState(false);
  useEffect(() => {
    const el = caja.current;
    if (!el || !nombre) return;
    const io = new IntersectionObserver(([e]) => setBarra(!e.isIntersecting && e.boundingClientRect.top < 0));
    io.observe(el);
    return () => io.disconnect();
  }, [nombre]);
  const unica = !tallas || tallas.length <= 1;
  const [talla, setTalla] = useState(unica ? tallas?.[0] : undefined);
  const [cantidad, setCantidad] = useState(1);
  const [aviso, setAviso] = useState("");
  const [hecho, setHecho] = useState(false);

  function enviar() {
    if (!unica && !talla) { setAviso("Elige una talla."); return; }
    anadir(id, cantidad, talla);
    setAviso("");
    setHecho(true);
  }

  return (
    <div className="comprar-art" ref={caja}>
      {!unica && (
        <fieldset className="tallas">
          <legend>Talla</legend>
          <div className="chips">
            {tallas!.map((t) => (
              <label key={t} className="chip chip--talla">
                <input type="radio" name={`${uid}-talla`} value={t} checked={talla === t} onChange={() => { setTalla(t); setAviso(""); }} />
                <span>{t}</span>
              </label>
            ))}
          </div>
        </fieldset>
      )}
      <div className="comprar-art__fila">
        <div className="cantidad" role="group" aria-label="Cantidad">
          <button type="button" onClick={() => setCantidad((c) => Math.max(1, c - 1))} aria-label="Quitar una unidad" disabled={cantidad <= 1}>−</button>
          <output aria-live="polite">{cantidad}</output>
          <button type="button" onClick={() => setCantidad((c) => Math.min(20, c + 1))} aria-label="Añadir una unidad">+</button>
        </div>
        <button type="button" className="btn btn--accent btn--lg" onClick={enviar}>Añadir a la cesta</button>
      </div>
      {aviso && <p className="error" role="alert">{aviso}</p>}
      {nombre && precioTexto ? (
        <div className="barra-compra" data-visible={barra} aria-hidden={!barra}>
          <span className="barra-compra__texto"><span className="barra-compra__nombre">{nombre}</span><b>{precioTexto}</b></span>
          <button
            type="button"
            className="btn btn--accent"
            tabIndex={barra ? 0 : -1}
            onClick={() => (unica ? enviar() : caja.current?.scrollIntoView({ behavior: "smooth", block: "center" }))}
          >
            {hecho ? "Añadir otra" : unica ? "Añadir a la cesta" : "Elegir talla"}
          </button>
        </div>
      ) : null}
      {hecho && (
        <p className="comprar-art__ok" role="status">
          Añadido a la cesta. <Link href="/tienda/cesta">Ver la cesta</Link>
        </p>
      )}
    </div>
  );
}
