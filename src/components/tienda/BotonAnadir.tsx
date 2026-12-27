"use client";

import Link from "next/link";
import { useId, useState } from "react";
import { anadir } from "./cesta";

export function BotonAnadir({ id, tallas }: { id: string; tallas?: string[] }) {
  const uid = useId();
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
    <div className="comprar-art">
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
      {hecho && (
        <p className="comprar-art__ok" role="status">
          Añadido a la cesta. <Link href="/tienda/cesta">Ver la cesta</Link>
        </p>
      )}
    </div>
  );
}
