import type { Metadata } from "next";
import { PageHead } from "@/components/PageHead";
import { CestaVista } from "@/components/tienda/CestaVista";

export const metadata: Metadata = {
  title: "Cesta",
  robots: { index: false, follow: false },
  alternates: { canonical: "/tienda/cesta" },
};

export default function Cesta() {
  return (
    <div className="page">
      <PageHead kicker="Tienda" titulo="Tu cesta" />
      <div className="page__body">
        <CestaVista />
      </div>
    </div>
  );
}
