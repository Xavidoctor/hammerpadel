/**
 * Exporta los modelos 3D de la tienda a GLB: node scripts/tienda/exportar3d.mjs [id...]
 * Salida: public/tienda/3d/<id>.glb, comprimido con gltf-transform (meshopt + WebP,
 * se descarga con npx la primera vez) y, con PREVIA=1, capturas en /tmp/tienda-3d.
 */
import { execFileSync } from "node:child_process";
import { chromium } from "playwright-core";
import { createServer } from "node:http";
import { readFile, mkdir, writeFile } from "node:fs/promises";
import { extname, join, resolve } from "node:path";

const RAIZ = resolve(import.meta.dirname, "../..");
const SALIDA = join(RAIZ, "public/tienda/3d");
const CRUDO = "/tmp/tienda-3d-crudo";
const TIPOS = { ".html": "text/html", ".js": "text/javascript", ".mjs": "text/javascript", ".glb": "model/gltf-binary" };
const srv = createServer(async (req, res) => {
  try {
    const ruta = join(RAIZ, decodeURIComponent(new URL(req.url, "http://x").pathname));
    if (!ruta.startsWith(RAIZ)) throw new Error("fuera");
    const datos = await readFile(ruta);
    res.writeHead(200, { "content-type": TIPOS[extname(ruta)] ?? "application/octet-stream" });
    res.end(datos);
  } catch { res.writeHead(404); res.end(); }
}).listen(0);
const puerto = srv.address().port;
await mkdir(SALIDA, { recursive: true });
await mkdir(CRUDO, { recursive: true });
const nav = await chromium.launch({ executablePath: process.env.CHROMIUM ?? "/opt/pw-browsers/chromium", args: ["--use-angle=swiftshader", "--enable-unsafe-swiftshader"] });
const pag = await nav.newPage({ viewport: { width: 900, height: 900 } });
pag.on("console", (m) => m.type() === "error" && console.error(m.text()));
pag.on("pageerror", (e) => console.error(e));
await pag.goto(`http://localhost:${puerto}/scripts/tienda/exportar3d.html`);
await pag.waitForFunction(() => window.listo);
const ids = process.argv.slice(2).length ? process.argv.slice(2) : await pag.evaluate(() => window.ids);
for (const id of ids) {
  const b64 = await pag.evaluate((i) => window.exportar(i), id);
  const buf = Buffer.from(b64, "base64");
  await writeFile(join(CRUDO, `${id}.glb`), buf);
  execFileSync("npx", ["--yes", "@gltf-transform/cli@4", "optimize", join(CRUDO, `${id}.glb`), join(SALIDA, `${id}.glb`),
    "--compress", "meshopt", "--texture-compress", "webp", "--texture-size", "1024", "--simplify", "false"], { stdio: "inherit" });
  if (process.env.PREVIA) {
    await mkdir("/tmp/tienda-3d", { recursive: true });
    const vistas = [[-20, 8, 1], [55, 20, 1], [90, 0, 1], [-30, 15, 3.2, "detalle"]];
    for (const [az, el, zoom, det] of vistas) {
      const url = await pag.evaluate(([u, a, e, z, d]) => window.previa(u, a, e, z, d), [`/public/tienda/3d/${id}.glb`, az, el, zoom, det ? null : null]);
      await writeFile(`/tmp/tienda-3d/${id}-${az}-${el}-${zoom}.png`, Buffer.from(url.split(",")[1], "base64"));
    }
  }
}
await nav.close(); srv.close();
