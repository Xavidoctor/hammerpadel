import Link from "next/link";
import { type ArticuloTienda, rutaArticulo } from "@/content/tienda";

export function TarjetaArticulo({ a, prioridad = false }: { a: ArticuloTienda; prioridad?: boolean }) {
  const f = a.fotos[0];
  return (
    <article className="art">
      <Link href={rutaArticulo(a.id)} className="art__enlace">
        <span className="art__foto">
          {/* eslint-disable-next-line @next/next/no-img-element -- export estático, imagen ya optimizada */}
          <img src={f.miniatura} alt={f.alt} width={600} height={600} loading={prioridad ? "eager" : "lazy"} decoding="async" />
          {a.etiquetas[0] ? <span className="art__etiqueta">{a.etiquetas[0]}</span> : null}
          {a.modelo3d ? <span className="art__3d" title="Con modelo 3D girable">3D</span> : null}
        </span>
        <span className="art__marca">{a.marca}</span>
        <h3 className="art__nombre">{a.nombre}</h3>
        <span className="art__precio">{a.precioTexto}</span>
      </Link>
    </article>
  );
}
