"use client";

import Link from "next/link";
import { unidades, useCesta } from "./cesta";

export function CestaEnlace() {
  const n = unidades(useCesta());
  return (
    <Link href="/tienda/cesta" className="bar__cesta" aria-label={n ? `Cesta, ${n} ${n === 1 ? "artículo" : "artículos"}` : "Cesta"}>
      <svg viewBox="0 0 24 24" width="22" height="22" aria-hidden="true" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round">
        <path d="M5 8h14l-1.2 11.2a1 1 0 0 1-1 .8H7.2a1 1 0 0 1-1-.8L5 8Z" />
        <path d="M9 8V6.5a3 3 0 0 1 6 0V8" />
      </svg>
      {n ? <span className="bar__cesta-n">{n}</span> : null}
    </Link>
  );
}
