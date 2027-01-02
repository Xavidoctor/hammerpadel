import type { Metadata } from "next";
import Link from "next/link";
import { BreadcrumbJsonLd } from "@/components/JsonLd";
import { PageHead } from "@/components/PageHead";
import { AvisoMuestra } from "@/components/tienda/AvisoMuestra";
import { TiendaListado } from "@/components/tienda/TiendaListado";
import { tienda } from "@/content/tienda";

export const metadata: Metadata = {
  title: "Tienda de pádel y tenis",
  description: "Palas de pádel, raquetas de tenis, pelotas, paleteros y accesorios de las mejores marcas, además de la máquina lanzapelotas Hammer X MAX.",
  alternates: { canonical: "/tienda" },
};

export default function Tienda() {
  return (
    <div className="page">
      <BreadcrumbJsonLd nombre="Tienda" ruta="/tienda" />
      <PageHead kicker="Tienda" titulo="Pádel y tenis">
        <p className="lede">
          Palas, raquetas, pelotas y accesorios de las marcas que usan los profesionales. {tienda.envio.texto}
        </p>
      </PageHead>
      <div className="page__body stack-lg">
        <AvisoMuestra />
        <section aria-labelledby="t-hammer" className="propios">
          <h2 id="t-hammer" className="section-title section-title--sm">Hammer</h2>
          <div className="propios__rejilla">
            {tienda.propios.map((p) => (
              <Link key={p.id} href={p.ruta} className="propio">
                {/* eslint-disable-next-line @next/next/no-img-element -- export estático, imagen ya optimizada */}
                <img src={p.foto.src} alt={p.foto.alt} width={p.foto.ancho} height={p.foto.alto} loading="eager" decoding="async" />
                <span className="propio__texto">
                  <span className="art__marca">Hammer Tech Sports</span>
                  <span className="propio__nombre">{p.nombre}</span>
                  <span className="hint">{p.resumen}</span>
                  <span className="art__precio">{p.precioTexto}</span>
                </span>
              </Link>
            ))}
          </div>
        </section>
        <section aria-labelledby="t-catalogo">
          <h2 id="t-catalogo" className="sr-only">Catálogo</h2>
          <TiendaListado />
        </section>
      </div>
    </div>
  );
}
