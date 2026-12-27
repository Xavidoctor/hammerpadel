import { tienda } from "@/content/tienda";

/** Aviso de catálogo de muestra. Desaparece al poner "muestra": false en el catálogo. */
export function AvisoMuestra() {
  if (!tienda.muestra) return null;
  return <p className="tienda__aviso" role="note">{tienda.avisoMuestra}</p>;
}
