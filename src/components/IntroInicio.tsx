"use client";

import { useEffect, useRef } from "react";
import { varianteVideo } from "./ScrollCraftStage";

/**
 * Intro de portada (propuesta de Xavi, 29-12-2026): sin textos, pista a oscuras,
 * se encienden los focos, la máquina gira hacia la cámara, lanza una bola a la
 * pantalla y, en el impacto, entra el titular. El vídeo sale de
 * produccion/escena-intro y se reproduce una vez por tiempo (no con el scroll).
 *
 * - Completa solo en la primera visita de la sesión; después, directamente el final.
 * - Tocar, hacer clic, pulsar una tecla o bajar la salta al final.
 * - Sin sonido. Con movimiento reducido, sin JS o en modo ligero se ve el final
 *   (foto fija + texto), que es lo que llevan siempre el HTML y los buscadores.
 * - El logo y el menú, discretos durante la intro; con ?intro=sin-menu, ocultos
 *   hasta el impacto (para comparar las dos opciones).
 */
const IMPACTO = 3.25; // segundos; igual que T.IMPACTO en produccion/escena-intro/escena.js
const CLAVE = "hp-intro-vista";

export function IntroInicio({ video, videoMovil, inicio, inicioMovil }: {
  video: string; videoMovil: string; inicio: string; inicioMovil: string;
}) {
  const ref = useRef<HTMLDivElement>(null);
  const vid = useRef<HTMLVideoElement>(null);

  useEffect(() => {
    const raiz = ref.current?.closest<HTMLElement>(".act--intro");
    const v = vid.current;
    if (!raiz || !v) return;
    const html = document.documentElement;
    const reducido = matchMedia("(prefers-reduced-motion: reduce)").matches;
    let vista = false;
    try { vista = sessionStorage.getItem(CLAVE) === "1"; } catch {}
    const ligero = html.classList.contains("hp-static") || localStorage.getItem("hp-sin-animacion") === "1";
    const params = new URLSearchParams(location.search);
    const forzar = params.get("intro"); // vista previa: ?intro=siempre | sin-menu
    // Forma de entrar el titular (vista previa para elegir): ?texto=a | b | c
    const t = params.get("texto");
    if (t && /^[abc]$/.test(t)) raiz.dataset.texto = t;
    const sinMenu = forzar === "sin-menu";

    const final = () => {
      raiz.classList.add("intro--texto", "intro--fin");
      html.classList.remove("hp-intro-en-curso", "hp-intro-sin-menu");
    };
    if (reducido || ligero || (vista && !forzar)) { final(); return; }

    // Intro completa
    const movil = varianteVideo(innerWidth, innerHeight, devicePixelRatio || 1) === "m";
    v.poster = movil ? inicioMovil : inicio;
    v.src = movil ? videoMovil : video;
    raiz.classList.add("intro--activa");
    html.classList.add("hp-intro-en-curso");
    if (sinMenu) html.classList.add("hp-intro-sin-menu");
    try { sessionStorage.setItem(CLAVE, "1"); } catch {}

    let raf = 0, hecho = false;
    const impacto = () => {
      if (hecho) return;
      hecho = true;
      raiz.classList.add("intro--impacto", "intro--texto");
      html.classList.remove("hp-intro-en-curso", "hp-intro-sin-menu");
    };
    const vigilar = () => {
      if (v.currentTime >= IMPACTO) impacto();
      if (!v.ended) raf = requestAnimationFrame(vigilar);
    };
    const saltar = () => {
      if (v.duration) v.currentTime = v.duration;
      v.pause();
      raiz.classList.add("intro--saltada");
      final();
      quitar();
    };
    const alBajar = () => { if (scrollY > 40) saltar(); };
    const tecla = (e: KeyboardEvent) => { if (!e.metaKey && !e.ctrlKey && !e.altKey) saltar(); };
    const opts = { passive: true } as const;
    const quitar = () => {
      removeEventListener("wheel", saltar); removeEventListener("touchstart", saltar);
      removeEventListener("pointerdown", saltar); removeEventListener("keydown", tecla);
      removeEventListener("scroll", alBajar);
    };
    addEventListener("wheel", saltar, opts); addEventListener("touchstart", saltar, opts);
    addEventListener("pointerdown", saltar, opts); addEventListener("keydown", tecla);
    addEventListener("scroll", alBajar, opts);

    v.addEventListener("ended", () => { impacto(); final(); quitar(); });
    // Si el vídeo no puede reproducirse (ahorro de batería, red), se muestra el final.
    v.play().then(() => { raf = requestAnimationFrame(vigilar); }).catch(saltar);
    const seguro = setTimeout(() => { if (v.currentTime < 0.1) saltar(); }, 2500);

    return () => { cancelAnimationFrame(raf); clearTimeout(seguro); quitar(); html.classList.remove("hp-intro-en-curso", "hp-intro-sin-menu"); };
  }, [video, videoMovil, inicio, inicioMovil]);

  return (
    <div ref={ref} className="intro" aria-hidden="true">
      <video ref={vid} className="intro__video" muted playsInline preload="auto" disablePictureInPicture />
      <span className="intro__destello" />
    </div>
  );
}

/**
 * Texto del titular troceado en palabras (y letras) para animarlo. Los lectores de
 * pantalla y los buscadores leen el texto entero (sr-only); los trozos van ocultos.
 */
export function TextoAnimado({ texto, className, letras = false }: { texto: string; className: string; letras?: boolean }) {
  let n = 0;
  const palabras = texto.split(" ");
  return (
    <span className={className}>
      <span className="sr-only">{texto}</span>
      <span aria-hidden="true" className="ta">
        {palabras.map((p, i) => (
          <span key={i}>
            <span className="ta__palabra" style={{ ["--p" as string]: i }}>
              {letras
                ? [...p].map((l, j) => <span key={j} className="ta__letra" style={{ ["--l" as string]: n++ }}>{l}</span>)
                : <span className="ta__in">{p}</span>}
            </span>
            {i < palabras.length - 1 ? " " : null}
          </span>
        ))}
      </span>
    </span>
  );
}
