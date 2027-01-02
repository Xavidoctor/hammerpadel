"use client";

import { useState } from "react";
import { type Modelo3D, Visor3D } from "@/components/tienda/Visor3D";

export type FotoGaleria = { src: string; alt: string; ancho: number; alto: number; nombre: string };

/**
 * Galería sencilla de fotos de producto: una grande y miniaturas para cambiarla.
 * Sin JS se ve la primera foto y las miniaturas como imágenes normales.
 */
export function ProductGallery({
  fotos,
  className = "",
  etiqueta = "Otras vistas de la máquina",
  pie,
  modelo3d,
  nombre = "",
}: {
  fotos: FotoGaleria[];
  className?: string;
  etiqueta?: string;
  /** Texto bajo la foto grande (p. ej. "Imagen orientativa"). */
  pie?: string;
  /** Modelo 3D girable (se descarga solo al abrirlo). */
  modelo3d?: Modelo3D;
  nombre?: string;
}) {
  const [activa, setActiva] = useState<number | "3d">(0);
  const f = activa === "3d" ? fotos[0] : fotos[activa];
  return (
    <div className={`galeria ${className}`}>
      <figure className="photo photo--recorte">
        {activa === "3d" && modelo3d ? (
          <Visor3D modelo={modelo3d} poster={{ src: fotos[0].src, alt: fotos[0].alt }} nombre={nombre} />
        ) : (
          /* eslint-disable-next-line @next/next/no-img-element -- export estático, imagen ya optimizada */
          <img src={f.src} alt={f.alt} width={f.ancho} height={f.alto} loading="eager" fetchPriority="high" decoding="async" />
        )}
        {activa === "3d" && modelo3d?.orientativo ? <figcaption>Modelo 3D orientativo</figcaption> : pie ? <figcaption>{pie}</figcaption> : null}
      </figure>
      <ul className="galeria__miniaturas" aria-label={etiqueta}>
        {fotos.map((g, i) => (
          <li key={g.src}>
            <button
              type="button"
              className="galeria__mini"
              aria-pressed={i === activa}
              aria-label={`Ver ${g.nombre}`}
              onClick={() => setActiva(i)}
            >
              {/* eslint-disable-next-line @next/next/no-img-element -- miniatura */}
              <img src={g.src} alt="" width={g.ancho} height={g.alto} loading="lazy" decoding="async" />
              <span>{g.nombre}</span>
            </button>
          </li>
        ))}
        {modelo3d ? (
          <li>
            <button
              type="button"
              className="galeria__mini galeria__mini--3d"
              aria-pressed={activa === "3d"}
              aria-label="Ver en 3D y girar el artículo"
              onClick={() => setActiva("3d")}
            >
              <span className="galeria__icono3d" aria-hidden="true">
                <svg viewBox="0 0 48 48" width="44" height="44"><path d="M24 6l15 8.5v19L24 42 9 33.5v-19zM24 23l15-8.5M24 23v19M24 23L9 14.5" fill="none" stroke="currentColor" strokeWidth="2" strokeLinejoin="round" /><path d="M6 27c0 5 8 9 18 9s18-4 18-9" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeDasharray="3 4" /></svg>
                <b>3D</b>
              </span>
              <span>Girar en 3D</span>
            </button>
          </li>
        ) : null}
      </ul>
    </div>
  );
}
