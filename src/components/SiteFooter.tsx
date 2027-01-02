import Link from "next/link";
import { alquiler, localidades, navegacion } from "@/content/catalogo";
import { rutaLocalidad } from "@/content/localidades";
import { documentosLegales } from "@/content/legal";
import { Logo } from "./Logo";

/**
 * Pie con logo gigante desenfocado ("blurred logo footer"): enlaces arriba y,
 * debajo, el logotipo Hammer a todo el ancho, cortado por el borde inferior y
 * con un desenfoque progresivo que lo funde con el fondo. El logo es decorativo
 * (aria-hidden); la marca accesible está en el bloque superior.
 */
export function SiteFooter() {
  const anio = new Date().getFullYear();
  return (
    <footer className="foot">
      <div className="foot__glow" aria-hidden="true" />
      <div className="foot__inner">
        <div className="foot__brand">
          <p className="foot__mark">
            <Logo className="foot__logo" />
            <span className="sr-only">Hammer Tech Sports</span>
          </p>
          <p className="foot__lema">Tu entrenamiento. Tu ritmo. Tu pista.</p>
          <p className="foot__soft">
            Alquiler en{" "}
            {localidades.map((l, i) => (
              <span key={l.id}>
                {i > 0 ? (i === localidades.length - 1 ? " y " : ", ") : null}
                <Link href={rutaLocalidad(l.id)}>{l.nombre}</Link>
              </span>
            ))}{" "}
            ({alquiler.comarca}).
          </p>
          <Link className="foot__cta" href="/alquiler">
            Alquilar una máquina
          </Link>
        </div>
        <nav className="foot__col" aria-label="Pie de página">
          <p className="foot__title">Web</p>
          <ul className="foot__links">
            {navegacion.map((n) => (
              <li key={n.href}><Link href={n.href}>{n.texto}</Link></li>
            ))}
          </ul>
        </nav>
        <nav className="foot__col foot__legal" aria-label="Textos legales">
          <p className="foot__title">Legal</p>
          <ul>
            {documentosLegales.map((d) => (
              <li key={d.href}><Link href={d.href}>{d.titulo}</Link></li>
            ))}
          </ul>
        </nav>
      </div>
      <div className="foot__base">
        <p>© {anio} Hammer Tech Sports</p>
        <p className="foot__proto">
          Prototipo local. Sin pagos, sin reservas reales y sin especificaciones técnicas hasta
          disponer de documentación verificada.
        </p>
      </div>
      <div className="foot__giant" aria-hidden="true">
        <Logo className="foot__giant-logo" />
        <div className="foot__blur foot__blur--1" />
        <div className="foot__blur foot__blur--2" />
        <div className="foot__blur foot__blur--3" />
        <div className="foot__fade" />
      </div>
    </footer>
  );
}
