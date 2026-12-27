/**
 * Genera los renders de la tienda: node scripts/tienda/render.mjs [id...]
 * Levanta un servidor estático en la raíz del repo, abre render.html en Chromium
 * y guarda PNG transparentes en /tmp/tienda-render (luego scripts/tienda/componer.py).
 */
import { chromium } from "playwright-core";
import { createServer } from "node:http";
import { readFile, mkdir, writeFile } from "node:fs/promises";
import { extname, join, resolve } from "node:path";

const RAIZ = resolve(import.meta.dirname, "../..");
const SALIDA = process.env.SALIDA ?? "/tmp/tienda-render";
const TIPOS = { ".html": "text/html", ".js": "text/javascript", ".mjs": "text/javascript", ".woff2": "font/woff2" };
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
const nav = await chromium.launch({ executablePath: process.env.CHROMIUM ?? "/opt/pw-browsers/chromium", args: ["--use-angle=swiftshader", "--enable-unsafe-swiftshader"] });
const pag = await nav.newPage({ viewport: { width: 1000, height: 1000 } });
pag.on("console", (m) => m.type() === "error" && console.error(m.text()));
pag.on("pageerror", (e) => console.error(e));
await pag.goto(`http://localhost:${puerto}/scripts/tienda/render.html`);
await pag.waitForFunction(() => window.pintar);
const ids = process.argv.slice(2).length ? process.argv.slice(2) : await pag.evaluate(() => window.ids);
for (const id of ids) for (const v of ["a", "b"]) {
  const t = Date.now();
  const url = await pag.evaluate(([i, vv]) => window.pintar(i, vv), [id, v]);
  await writeFile(join(SALIDA, `${id}-${v}.png`), Buffer.from(url.split(",")[1], "base64"));
  console.log(id, v, Date.now() - t, "ms");
}
await nav.close(); srv.close();
