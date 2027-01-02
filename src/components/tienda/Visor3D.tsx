"use client";

import { useEffect, useRef, useState } from "react";
import type { Visor } from "./motor3d";

export type Modelo3D = { src: string; alt: string; orientativo?: boolean };

/**
 * Visor 3D girable de la ficha. Three.js y el modelo se descargan al abrirlo,
 * nunca con la página. Mientras carga (o si falla) se ve la foto del artículo.
 * Accesible con teclado (flechas, + y −, 0) y con botones; sin giro automático
 * si el usuario pide menos movimiento.
 */
export function Visor3D({ modelo, poster, nombre }: { modelo: Modelo3D; poster: { src: string; alt: string }; nombre: string }) {
  const lienzo = useRef<HTMLCanvasElement>(null);
  const visor = useRef<Visor | null>(null);
  const [estado, setEstado] = useState<"cargando" | "listo" | "error">("cargando");
  const [auto, setAuto] = useState(false);
  const [ayuda, setAyuda] = useState(true);

  useEffect(() => {
    let vivo = true;
    const menosMovimiento = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
    (async () => {
      try {
        if (!lienzo.current) return;
        const { montarVisor } = await import("./motor3d");
        const v = await montarVisor(lienzo.current, modelo.src, {
          autoGiro: !menosMovimiento,
          alInteractuar: () => { setAuto(false); setAyuda(false); },
        });
        if (!vivo) { v.destruir(); return; }
        visor.current = v;
        setAuto(!menosMovimiento);
        setEstado("listo");
      } catch (e) {
        console.error(e);
        if (vivo) setEstado("error");
      }
    })();
    return () => { vivo = false; visor.current?.destruir(); visor.current = null; };
  }, [modelo.src]);

  const accion = (f: (v: Visor) => void) => {
    const v = visor.current; if (!v) return;
    f(v); setAuto(false); setAyuda(false);
  };
  const teclas = (e: React.KeyboardEvent) => {
    const v = visor.current; if (!v) return;
    const mapa: Record<string, () => void> = {
      ArrowLeft: () => v.girar(-0.3), ArrowRight: () => v.girar(0.3),
      ArrowUp: () => v.girar(0, -0.2), ArrowDown: () => v.girar(0, 0.2),
      "+": () => v.zoom(1.25), "=": () => v.zoom(1.25), "-": () => v.zoom(0.8), "0": () => v.restablecer(),
    };
    const f = mapa[e.key];
    if (f) { e.preventDefault(); f(); v.setAuto(false); setAuto(false); setAyuda(false); }
  };

  return (
    <div className={`visor3d visor3d--${estado}`}>
      {/* eslint-disable-next-line @next/next/no-img-element -- imagen alternativa mientras carga */}
      {estado !== "listo" ? <img className="visor3d__poster" src={poster.src} alt={estado === "error" ? poster.alt : ""} width={1000} height={1000} /> : null}
      <canvas
        ref={lienzo}
        className="visor3d__lienzo"
        tabIndex={estado === "listo" ? 0 : -1}
        role="img"
        aria-roledescription="visor 3D"
        aria-label={`${modelo.alt}. Arrastra o usa las flechas para girarlo, más y menos para acercar.`}
        onKeyDown={teclas}
      />
      {estado === "cargando" ? (
        <p className="visor3d__estado" role="status"><span className="visor3d__spinner" aria-hidden="true" />Cargando modelo 3D…</p>
      ) : null}
      {estado === "error" ? (
        <p className="visor3d__estado" role="alert">No se ha podido abrir el modelo 3D en este dispositivo. Te dejamos la foto.</p>
      ) : null}
      {estado === "listo" && ayuda ? (
        <p className="visor3d__ayuda" aria-hidden="true">
          <svg viewBox="0 0 24 24" width="18" height="18"><path d="M4 12a8 4 0 0 0 16 0M17 9l3 3-3 3M7 15l-3-3 3-3" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" /></svg>
          Arrastra para girar
        </p>
      ) : null}
      {estado === "listo" ? (
        <div className="visor3d__mandos" role="toolbar" aria-label={`Controles del modelo 3D de ${nombre}`}>
          <button type="button" onClick={() => accion((v) => v.girar(-Math.PI / 4))} aria-label="Girar a la izquierda">
            <svg viewBox="0 0 24 24" width="20" height="20" aria-hidden="true"><path d="M4 12a8 8 0 1 0 2.5-5.8M4 4v4h4" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" /></svg>
          </button>
          <button type="button" onClick={() => accion((v) => v.girar(Math.PI / 4))} aria-label="Girar a la derecha">
            <svg viewBox="0 0 24 24" width="20" height="20" aria-hidden="true"><path d="M20 12a8 8 0 1 1-2.5-5.8M20 4v4h-4" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" /></svg>
          </button>
          <button type="button" onClick={() => accion((v) => v.zoom(1.3))} aria-label="Acercar">
            <svg viewBox="0 0 24 24" width="20" height="20" aria-hidden="true"><path d="M12 5v14M5 12h14" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" /></svg>
          </button>
          <button type="button" onClick={() => accion((v) => v.zoom(1 / 1.3))} aria-label="Alejar">
            <svg viewBox="0 0 24 24" width="20" height="20" aria-hidden="true"><path d="M5 12h14" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" /></svg>
          </button>
          <button
            type="button"
            aria-pressed={auto}
            aria-label="Giro automático"
            onClick={() => { const v = visor.current; if (!v) return; v.setAuto(!auto); setAuto(!auto); }}
          >
            <svg viewBox="0 0 24 24" width="20" height="20" aria-hidden="true">{auto
              ? <path d="M9 6v12M15 6v12" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" />
              : <path d="M8 5.5v13l10.5-6.5z" fill="currentColor" />}</svg>
          </button>
          <button type="button" onClick={() => accion((v) => v.restablecer())} aria-label="Volver a la vista inicial">
            <svg viewBox="0 0 24 24" width="20" height="20" aria-hidden="true"><path d="M12 3l8 4.5v9L12 21l-8-4.5v-9zM12 12l8-4.5M12 12v9M12 12L4 7.5" fill="none" stroke="currentColor" strokeWidth="1.6" strokeLinejoin="round" /></svg>
          </button>
        </div>
      ) : null}
    </div>
  );
}
