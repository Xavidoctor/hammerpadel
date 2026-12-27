"use client";

import Link from "next/link";
import { articulo, euros, gastosEnvio, rutaArticulo, tienda } from "@/content/tienda";
import { cambiarCantidad, useCesta, vaciar } from "./cesta";

export function CestaVista() {
  const lineas = useCesta()
    .map((l) => ({ ...l, a: articulo(l.id) }))
    .filter((l): l is typeof l & { a: NonNullable<typeof l.a> } => Boolean(l.a));

  if (!lineas.length) {
    return (
      <div className="cesta cesta--vacia">
        <p className="lede">Tu cesta está vacía.</p>
        <Link className="btn btn--accent btn--lg" href="/tienda">Ir a la tienda</Link>
      </div>
    );
  }

  const subtotal = lineas.reduce((s, l) => s + l.a.precioCentimos * l.cantidad, 0);
  const envio = gastosEnvio(subtotal);
  const falta = tienda.envio.gratisDesdeCentimos - subtotal;

  return (
    <div className="cesta">
      <ul className="cesta__lineas">
        {lineas.map((l) => (
          <li key={`${l.id}-${l.talla ?? ""}`} className="cesta__linea">
            {/* eslint-disable-next-line @next/next/no-img-element -- miniatura */}
            <img src={l.a.fotos[0].miniatura} alt="" width={96} height={96} />
            <div className="cesta__info">
              <span className="art__marca">{l.a.marca}</span>
              <Link href={rutaArticulo(l.id)} className="cesta__nombre">{l.a.nombre}</Link>
              {l.talla && l.talla !== "Única" ? <span className="hint">Talla {l.talla}</span> : null}
              <div className="cantidad cantidad--sm" role="group" aria-label={`Cantidad de ${l.a.nombre}`}>
                <button type="button" onClick={() => cambiarCantidad(l.id, l.talla, l.cantidad - 1)} aria-label="Quitar una unidad">−</button>
                <output>{l.cantidad}</output>
                <button type="button" onClick={() => cambiarCantidad(l.id, l.talla, l.cantidad + 1)} aria-label="Añadir una unidad">+</button>
              </div>
            </div>
            <div className="cesta__precio">
              <strong>{euros(l.a.precioCentimos * l.cantidad)}</strong>
              <button type="button" className="cesta__quitar" onClick={() => cambiarCantidad(l.id, l.talla, 0)}>Quitar</button>
            </div>
          </li>
        ))}
      </ul>
      <aside className="cesta__resumen" aria-labelledby="t-resumen">
        <h2 id="t-resumen" className="section-title section-title--sm">Resumen</h2>
        <dl className="cesta__totales">
          <div><dt>Subtotal</dt><dd>{euros(subtotal)}</dd></div>
          <div><dt>Envío</dt><dd>{envio ? euros(envio) : "Gratis"}</dd></div>
          <div className="cesta__total"><dt>Total</dt><dd>{euros(subtotal + envio)}</dd></div>
        </dl>
        <p className="hint">IVA incluido.{falta > 0 ? ` Te faltan ${euros(falta)} para el envío gratis.` : ""}</p>
        {tienda.muestra ? (
          <>
            <button type="button" className="btn btn--accent btn--lg" disabled aria-describedby="aviso-pedido">Finalizar pedido</button>
            <p className="notice" id="aviso-pedido">
              <strong>Muy pronto.</strong> Los pedidos online todavía no están activos. Si te interesa algún
              artículo, <Link href="/contacto?asunto=tienda">escríbenos</Link> y te avisamos.
            </p>
          </>
        ) : null}
        <button type="button" className="cesta__vaciar" onClick={vaciar}>Vaciar la cesta</button>
      </aside>
    </div>
  );
}
