import { existsSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { describe, expect, it } from "vitest";
import { articulos } from "./tienda";

const publico = (ruta: string) => join(process.cwd(), "public", ruta);

describe("modelos 3D de la tienda", () => {
  const con3d = articulos.filter((a) => a.modelo3d);
  it("hay modelo 3D en palas, raquetas, pelotas, bolsas y accesorios", () => {
    expect(con3d.some((a) => a.categoria === "palas")).toBe(true);
    for (const c of ["raquetas", "pelotas", "bolsas", "accesorios"]) expect(con3d.some((a) => a.categoria === c)).toBe(true);
  });
  it.each(con3d.map((a) => [a.id, a.modelo3d!] as const))("%s: GLB válido, ligero y con texto alternativo", (_id, m) => {
    expect(m.src).toMatch(/^\/tienda\/3d\/[a-z0-9-]+\.glb$/);
    expect(m.alt.length).toBeGreaterThan(20);
    expect(existsSync(publico(m.src))).toBe(true);
    const glb = readFileSync(publico(m.src));
    expect(glb.subarray(0, 4).toString("ascii")).toBe("glTF");
    expect(glb.length).toBeLessThan(1.2 * 1024 * 1024); // móvil primero
  });
});
