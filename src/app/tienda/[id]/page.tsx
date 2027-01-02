import type { Metadata } from "next";
import Link from "next/link";
import { notFound } from "next/navigation";
import { Price } from "@/components/Price";
import { ProductGallery } from "@/components/ProductGallery";
import { AvisoMuestra } from "@/components/tienda/AvisoMuestra";
import { BotonAnadir } from "@/components/tienda/BotonAnadir";
import { TarjetaArticulo } from "@/components/tienda/TarjetaArticulo";
import { articulo, articulos, nombreCategoria, nombreDeporte, relacionados, tienda } from "@/content/tienda";

export const dynamicParams = false;
export function generateStaticParams() {
  return articulos.map((a) => ({ id: a.id }));
}

export async function generateMetadata({ params }: { params: Promise<{ id: string }> }): Promise<Metadata> {
  const a = articulo((await params).id);
  if (!a) return {};
  return { title: a.nombre, description: `${a.resumen} ${a.precioTexto}.`, alternates: { canonical: `/tienda/${a.id}` } };
}

export default async function Articulo({ params }: { params: Promise<{ id: string }> }) {
  const a = articulo((await params).id);
  if (!a) notFound();
  const otros = relacionados(a);
  return (
    <div className="page">
      <nav aria-label="Migas de pan" className="migas">
        <Link href="/tienda">Tienda</Link> <span aria-hidden="true">/</span>{" "}
        <Link href={`/tienda?categoria=${a.categoria}`}>{nombreCategoria(a.categoria)}</Link>
      </nav>
      <div className="product-page">
        <ProductGallery
          className="product-page__fotos galeria--tienda"
          etiqueta="Otras vistas del artículo"
          pie={a.fotos[0].orientativa ? "Imagen orientativa" : undefined}
          modelo3d={a.modelo3d}
          nombre={a.nombre}
          fotos={a.fotos.map((f, i) => ({ src: f.src, alt: f.alt, ancho: f.ancho, alto: f.alto, nombre: i === 0 ? "Vista principal" : "Otra vista" }))}
        />
        <div className="stack">
          <p className="kicker">{a.marca} · {a.deportes.map(nombreDeporte).join(" y ")}</p>
          <h1 className="display display--md">{a.nombre}</h1>
          <p className="lede">{a.resumen}</p>
          <Price texto={a.precioTexto} envio={tienda.envio.texto} />
          <BotonAnadir id={a.id} tallas={a.tallas} nombre={a.nombre} precioTexto={a.precioTexto} />
          <AvisoMuestra />
          <div className="prose">
            <h2>Descripción</h2>
            {a.descripcion.map((p) => <p key={p}>{p}</p>)}
            <h2>Características</h2>
            <dl className="spec">
              <div><dt>Marca</dt><dd>{a.marca}</dd></div>
              {a.caracteristicas.map((c) => (
                <div key={c.nombre}><dt>{c.nombre}</dt><dd>{c.valor}</dd></div>
              ))}
            </dl>
          </div>
        </div>
      </div>
      {otros.length ? (
        <section className="page__body relacionados" aria-labelledby="t-rel">
          <h2 id="t-rel" className="section-title section-title--sm">También te puede interesar</h2>
          <div className="tienda__rejilla">
            {otros.map((o) => <TarjetaArticulo key={o.id} a={o} />)}
          </div>
        </section>
      ) : null}
    </div>
  );
}
