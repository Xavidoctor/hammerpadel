/**
 * Renders de estudio de los artículos de la tienda (Three.js).
 * Se abre en Chromium con scripts/tienda/render.mjs, que pide cada producto y
 * guarda el PNG con fondo transparente. No se usa en la web: solo genera imágenes.
 *
 * Son imágenes ORIENTATIVAS de artículos de otras marcas: sin logotipos, textos
 * ni fotos de terceros (no tenemos derechos sobre ellas). Se sustituyen por las
 * fotos oficiales que ceda el proveedor de dropshipping.
 */
import * as THREE from "three";
import { RoomEnvironment } from "three/addons/environments/RoomEnvironment.js";
import { RoundedBoxGeometry } from "three/addons/geometries/RoundedBoxGeometry.js";

const TAM = 1000;
/** Imágenes orientativas de artículos de otras marcas: sin logotipos ni textos. */
const SIN_TEXTO = true;
const C = {
  negro: "#121418", grafito: "#23272e", gris: "#5b6270", blanco: "#f1f2ee", amarillo: "#d7ff1e",
  azul: "#1d4fbf", azulOsc: "#0f2a66", rojo: "#e8432f", naranja: "#ff7a1a", turquesa: "#16c2b5",
  rosa: "#ff5c8a", lila: "#8a6cff", verde: "#2fbf71", arena: "#d9cdb4", marino: "#182447",
};

// ----------------------------------------------------------------- escena
const renderer = new THREE.WebGLRenderer({ antialias: true, alpha: true, preserveDrawingBuffer: true });
renderer.setPixelRatio(1);
renderer.setSize(TAM, TAM);
renderer.outputColorSpace = THREE.SRGBColorSpace;
renderer.toneMapping = THREE.ACESFilmicToneMapping;
renderer.toneMappingExposure = 1.05;
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = THREE.PCFSoftShadowMap;
document.body.appendChild(renderer.domElement);

const scene = new THREE.Scene();
const pmrem = new THREE.PMREMGenerator(renderer);
scene.environment = pmrem.fromScene(new RoomEnvironment(), 0.04).texture;
scene.environmentIntensity = 0.75;

const key = new THREE.DirectionalLight("#ffffff", 2.4);
key.castShadow = true;
key.shadow.mapSize.set(2048, 2048);
key.shadow.radius = 6;
key.shadow.bias = -0.0005;
scene.add(key, key.target);
const rim = new THREE.DirectionalLight("#7f9dff", 1.6);
scene.add(rim);
const fill = new THREE.DirectionalLight("#fff4e0", 0.5);
scene.add(fill);

const suelo = new THREE.Mesh(new THREE.PlaneGeometry(200, 200), new THREE.ShadowMaterial({ opacity: 0.38 }));
suelo.rotation.x = -Math.PI / 2;
suelo.receiveShadow = true;
scene.add(suelo);

const camera = new THREE.PerspectiveCamera(26, 1, 0.1, 400);

// ----------------------------------------------------------------- utilidades
const rnd = (() => { let s = 7; return () => ((s = (s * 16807) % 2147483647) / 2147483647); })();

function lienzo(w, h, pintar) {
  const c = document.createElement("canvas");
  c.width = w; c.height = h;
  const g = c.getContext("2d");
  pintar(g, w, h);
  const t = new THREE.CanvasTexture(c);
  t.colorSpace = THREE.SRGBColorSpace;
  t.anisotropy = 8;
  return t;
}
function fuente(px, peso = 800, ancho = "condensed") { return `${ancho} ${peso} ${px}px Archivo, Arial, sans-serif`; }
function texto(g, s, x, y, px, color, { peso = 800, ancho = "condensed", alin = "center", base = "middle", esp = 0 } = {}) {
  if (SIN_TEXTO) return;
  g.save();
  g.font = fuente(px, peso, ancho);
  g.fillStyle = color; g.textAlign = alin; g.textBaseline = base;
  if ("letterSpacing" in g) g.letterSpacing = `${esp}px`;
  g.fillText(s, x, y);
  g.restore();
}
/** Marca: martillo estilizado + HAMMER. */
function marca(g, x, y, px, color, conIcono = true) {
  if (SIN_TEXTO) return;
  g.save();
  if (conIcono) {
    const s = px * 0.9;
    g.fillStyle = color;
    g.fillRect(x - px * 2.55 - s * 0.5, y - s * 0.42, s, s * 0.34);
    g.fillRect(x - px * 2.55 - s * 0.1, y - s * 0.1, s * 0.2, s * 0.6);
  }
  texto(g, "HAMMER", x + (conIcono ? px * 0.35 : 0), y + px * 0.04, px, color, { esp: px * 0.06 });
  g.restore();
}
function ruido(g, w, h, n, alfa, claro = true) {
  for (let i = 0; i < n; i++) {
    g.fillStyle = claro ? `rgba(255,255,255,${alfa * rnd()})` : `rgba(0,0,0,${alfa * rnd()})`;
    g.fillRect(rnd() * w, rnd() * h, 1 + rnd() * 2, 1 + rnd() * 2);
  }
}
function mat(color, o = {}) { return new THREE.MeshPhysicalMaterial({ color, roughness: 0.55, ...o }); }
function sombras(obj) { obj.traverse((m) => { if (m.isMesh) { m.castShadow = true; m.receiveShadow = true; } }); return obj; }

// ----------------------------------------------------------------- pelota
const texPelota = new Map();
function texturaPelota(color, costura = "#f4f6ef") {
  const k = color + costura;
  if (texPelota.has(k)) return texPelota.get(k);
  const t = lienzo(1024, 512, (g, w, h) => {
    g.fillStyle = color; g.fillRect(0, 0, w, h);
    ruido(g, w, h, 26000, 0.18); ruido(g, w, h, 18000, 0.12, false);
    g.strokeStyle = costura; g.lineWidth = 11; g.lineCap = "round";
    const a = 0.7, b = 0.3, c2 = 2 * Math.sqrt(a * b);
    let prev = null;
    for (let i = 0; i <= 1600; i++) {
      const t = (i / 1600) * Math.PI * 2;
      let x = a * Math.cos(t) + b * Math.cos(3 * t), y = a * Math.sin(t) - b * Math.sin(3 * t), z = c2 * Math.sin(2 * t);
      const L = Math.hypot(x, y, z); x /= L; y /= L; z /= L;
      const th = Math.acos(y); let ph = Math.atan2(z, -x); if (ph < 0) ph += Math.PI * 2;
      const p = [(ph / (Math.PI * 2)) * w, (th / Math.PI) * h];
      if (prev && Math.abs(prev[0] - p[0]) < w / 2) { g.beginPath(); g.moveTo(...prev); g.lineTo(...p); g.stroke(); }
      prev = p;
    }
  });
  texPelota.set(k, t);
  return t;
}
function pelota(r = 0.33, color = "#d8ef2b") {
  const m = new THREE.Mesh(new THREE.SphereGeometry(r, 64, 32), mat("#ffffff", { map: texturaPelota(color), roughness: 0.95, sheen: 1, sheenRoughness: 0.6, sheenColor: new THREE.Color(color) }));
  m.rotation.set(rnd() * 6, rnd() * 6, rnd() * 6);
  return sombras(m);
}

// ----------------------------------------------------------------- pala de pádel
const FORMAS = {
  redonda: { yp: 1.85, k: 2.3, q: 0.62, W: 1.3 },
  lagrima: { yp: 2.05, k: 2.0, q: 0.75, W: 1.3 },
  diamante: { yp: 2.3, k: 1.55, q: 0.95, W: 1.3 },
};
function anchoPala(y, f, L) {
  if (y <= f.yp) return 0.2 + (f.W - 0.2) * Math.pow(Math.sin((y / f.yp) * Math.PI / 2), f.q);
  const s = Math.min(1, (y - f.yp) / (L - f.yp));
  return f.W * Math.pow(Math.max(0, 1 - Math.pow(s, f.k)), 1 / f.k);
}
function contornoPala(forma, L = 3.05, n = 140) {
  const f = FORMAS[forma];
  const der = [];
  for (let i = 0; i <= n; i++) { const y = L * Math.sin((i / n) * Math.PI / 2); der.push([anchoPala(y, f, L), y]); }
  const izq = der.slice(0, -1).reverse().map(([x, y]) => [-x, y]);
  return { puntos: [...der, ...izq], ancho: (y) => anchoPala(y, f, L), L, W: f.W };
}
function formaDesdePuntos(pts) {
  const s = new THREE.Shape();
  pts.forEach(([x, y], i) => (i ? s.lineTo(x, y) : s.moveTo(x, y)));
  s.closePath();
  return s;
}
function texturaGrip(color, raya = "rgba(0,0,0,0.25)") {
  const t = lienzo(256, 256, (g, w, h) => {
    g.fillStyle = color; g.fillRect(0, 0, w, h);
    ruido(g, w, h, 3000, 0.12, false);
    g.strokeStyle = raya; g.lineWidth = 7;
    for (let i = -4; i < 8; i++) { g.beginPath(); g.moveTo(i * 48, h); g.lineTo(i * 48 + 120, 0); g.stroke(); }
  });
  t.wrapS = t.wrapT = THREE.RepeatWrapping; t.repeat.set(2, 3);
  return t;
}
function mango(colorGrip, colorTapa, largo = 1.3, r = 0.165) {
  const grupo = new THREE.Group();
  const g = new THREE.Mesh(new THREE.CylinderGeometry(r, r * 0.96, largo, 32), mat("#ffffff", { map: texturaGrip(colorGrip), roughness: 0.85 }));
  g.position.y = -largo / 2;
  const tapa = new THREE.Mesh(new THREE.CylinderGeometry(r * 1.22, r * 1.15, 0.14, 32), mat(colorTapa, { roughness: 0.4, clearcoat: 0.5 }));
  tapa.position.y = -largo;
  grupo.add(g, tapa);
  return grupo;
}
function pala({ forma = "lagrima", base = C.negro, acento = C.amarillo, segundo = C.blanco, marco = C.negro, grip = C.blanco, carbono = false, modelo = "STRIKE", estilo = "diagonal" }) {
  const c = contornoPala(forma);
  const s = formaDesdePuntos(c.puntos);
  // corazón (hueco del puente)
  const h = new THREE.Path();
  h.moveTo(0, 0.4);
  h.quadraticCurveTo(0.2, 0.6, 0.42, 0.98);
  h.quadraticCurveTo(0, 1.08, -0.42, 0.98);
  h.quadraticCurveTo(-0.2, 0.6, 0, 0.4);
  s.holes.push(h);
  // agujeros
  const paso = 0.205;
  for (let fila = 0, y = 1.3; y < c.L - 0.3; fila++, y += paso * 0.87) {
    const lim = Math.min(c.ancho(y - 0.06), c.ancho(y + 0.06)) - 0.27;
    for (let x = (fila % 2) * paso / 2; x <= lim; x += paso) {
      for (const sx of x === 0 ? [0] : [x, -x]) {
        const p = new THREE.Path(); p.absarc(sx, y, 0.052, 0, Math.PI * 2, true); s.holes.push(p);
      }
    }
  }
  const prof = 0.36;
  const geo = new THREE.ExtrudeGeometry(s, { depth: prof, bevelEnabled: true, bevelThickness: 0.05, bevelSize: 0.05, bevelSegments: 3, curveSegments: 8 });
  geo.translate(0, 0, -prof / 2);
  const cara = lienzo(1024, 1200, (g, w, hh) => {
    g.fillStyle = base; g.fillRect(0, 0, w, hh);
    if (carbono) {
      for (let y = 0; y < hh; y += 12) for (let x = 0; x < w; x += 12) {
        g.fillStyle = ((x + y) / 12) % 2 ? "rgba(255,255,255,0.05)" : "rgba(0,0,0,0.18)"; g.fillRect(x, y, 12, 12);
      }
    }
    g.save();
    if (estilo === "diagonal") {
      g.fillStyle = acento;
      g.beginPath(); g.moveTo(0, hh * 0.78); g.lineTo(w, hh * 0.42); g.lineTo(w, hh * 0.52); g.lineTo(0, hh * 0.88); g.fill();
      g.fillStyle = segundo;
      g.beginPath(); g.moveTo(0, hh * 0.9); g.lineTo(w, hh * 0.54); g.lineTo(w, hh * 0.565); g.lineTo(0, hh * 0.925); g.fill();
    } else if (estilo === "marco") {
      g.strokeStyle = acento; g.lineWidth = 60; g.strokeRect(-10, 40, w + 20, hh * 0.7);
      g.fillStyle = segundo; g.fillRect(0, hh * 0.86, w, 26);
    } else if (estilo === "degradado") {
      const gr = g.createLinearGradient(0, 0, w, hh);
      gr.addColorStop(0, acento); gr.addColorStop(0.55, base); gr.addColorStop(1, segundo);
      g.fillStyle = gr; g.globalAlpha = 0.9; g.fillRect(0, 0, w, hh);
    } else if (estilo === "ondas") {
      g.strokeStyle = acento; g.lineWidth = 26;
      for (let k = 0; k < 5; k++) { g.beginPath(); for (let x = 0; x <= w; x += 8) g.lineTo(x, hh * (0.3 + k * 0.1) + Math.sin(x / 90 + k) * 30); g.stroke(); }
      g.strokeStyle = segundo; g.lineWidth = 10;
      g.beginPath(); for (let x = 0; x <= w; x += 8) g.lineTo(x, hh * 0.82 + Math.sin(x / 90) * 30); g.stroke();
    }
    g.restore();
    marca(g, w / 2 + 30, hh * 0.08, 92, estilo === "degradado" ? C.blanco : acento);
    texto(g, modelo, w / 2, hh * 0.5, 110, segundo, { esp: 8 });
  });
  cara.repeat.set(1 / (2 * c.W), 1 / (c.L + 0.05));
  cara.offset.set(0.5, 0);
  const malla = new THREE.Mesh(geo, [
    mat("#ffffff", { map: cara, roughness: carbono ? 0.32 : 0.42, clearcoat: 0.8, clearcoatRoughness: 0.25 }),
    mat(marco, { roughness: 0.35, clearcoat: 0.6, metalness: 0.15 }),
  ]);
  const grupo = new THREE.Group();
  grupo.add(malla, mango(grip, marco));
  grupo.position.y = 0;
  return sombras(grupo);
}

// ----------------------------------------------------------------- raqueta de tenis
function raqueta({ marco = C.negro, acento = C.amarillo, cuerdas = "#e9eadf", grip = C.negro, escala = 1 }) {
  const a = 1.22, b = 1.6, yc = 2.55, e = 0.12;
  const grupo = new THREE.Group();
  const anillo = new THREE.Shape(); anillo.absellipse(0, yc, a, b, 0, Math.PI * 2);
  const hueco = new THREE.Path(); hueco.absellipse(0, yc, a - e, b - e, 0, Math.PI * 2, true); anillo.holes.push(hueco);
  // garganta abierta
  const xs = 0.86, ys = yc - b * Math.sqrt(1 - (xs / a) ** 2);
  const g = new THREE.Shape();
  g.moveTo(-0.17, 0); g.lineTo(0.17, 0); g.lineTo(0.17, 0.42); g.lineTo(xs, ys);
  for (let i = 1; i <= 24; i++) { const x = xs - (2 * xs * i) / 24; g.lineTo(x, yc - b * Math.sqrt(1 - (x / a) ** 2)); }
  g.lineTo(-0.17, 0.42); g.closePath();
  const gh = new THREE.Path(); gh.moveTo(0, 0.56); gh.lineTo(0.3, 0.88); gh.lineTo(-0.3, 0.88); gh.closePath(); g.holes.push(gh);
  const deco = lienzo(512, 1024, (c, w, h) => {
    c.fillStyle = marco; c.fillRect(0, 0, w, h);
    c.fillStyle = acento; c.fillRect(0, h * 0.42, w, h * 0.12);
    c.fillRect(0, h * 0.1, w, h * 0.03);
    c.fillStyle = "rgba(255,255,255,0.08)"; c.fillRect(0, h * 0.6, w, h * 0.1);
  });
  deco.repeat.set(1 / (2 * a), 1 / (yc + b)); deco.offset.set(0.5, 0);
  const mats = [mat("#ffffff", { map: deco, roughness: 0.3, clearcoat: 0.9, clearcoatRoughness: 0.2 }), mat(marco, { roughness: 0.3, clearcoat: 0.8 })];
  const opt = { depth: 0.22, bevelEnabled: true, bevelThickness: 0.035, bevelSize: 0.03, bevelSegments: 3, curveSegments: 64 };
  const ga = new THREE.ExtrudeGeometry(anillo, opt); ga.translate(0, 0, -0.11);
  const gg = new THREE.ExtrudeGeometry(g, opt); gg.translate(0, 0, -0.11);
  grupo.add(new THREE.Mesh(ga, mats), new THREE.Mesh(gg, mats));
  const tc = lienzo(1024, 1024, (c, w, h) => {
    c.clearRect(0, 0, w, h);
    c.save(); c.beginPath(); c.ellipse(w / 2, h / 2, w / 2, h / 2, 0, 0, Math.PI * 2); c.clip();
    c.strokeStyle = cuerdas; c.lineWidth = 6;
    for (let i = 1; i < 17; i++) { const x = (i / 17) * w; c.beginPath(); c.moveTo(x, 0); c.lineTo(x, h); c.stroke(); }
    for (let i = 1; i < 20; i++) { const y = (i / 20) * h; c.beginPath(); c.moveTo(0, y); c.lineTo(w, y); c.stroke(); }
    c.restore();
    // logotipo pintado en las cuerdas
    if (!SIN_TEXTO) { c.save(); c.globalAlpha = 0.85; c.translate(w / 2, h / 2); c.rotate(-0.0);
    c.fillStyle = acento; c.font = fuente(260, 900); c.textAlign = "center"; c.textBaseline = "middle"; c.fillText("H", 0, 10); c.restore(); }
  });
  const pl = new THREE.Mesh(new THREE.PlaneGeometry(2 * (a - e) + 0.02, 2 * (b - e) + 0.02), new THREE.MeshStandardMaterial({ map: tc, transparent: true, alphaTest: 0.3, side: THREE.DoubleSide, roughness: 0.6 }));
  pl.position.y = yc;
  pl.castShadow = true;
  grupo.add(pl);
  const eje = new THREE.Mesh(new THREE.CylinderGeometry(0.15, 0.165, 0.45, 8), mats[1]);
  eje.position.y = -0.2;
  const m = mango(grip, marco, 1.25, 0.17);
  m.position.y = -0.42;
  m.children[0].geometry = new THREE.CylinderGeometry(0.17, 0.175, 1.25, 8);
  grupo.add(eje, m);
  grupo.scale.setScalar(escala);
  return sombras(grupo);
}

// ----------------------------------------------------------------- bote de pelotas
function bote({ n = 3, r = 0.33, color = C.negro, acento = C.amarillo, titulo = "PADEL PRO", sub = "3 PELOTAS", bola = "#d8ef2b" }) {
  const R = r + 0.04, H = n * 2 * r + 0.16;
  const grupo = new THREE.Group();
  const et = lienzo(2048, 1024, (g, w, h) => {
    const gr = g.createLinearGradient(0, 0, 0, h); gr.addColorStop(0, color); gr.addColorStop(1, "#000");
    g.fillStyle = gr; g.fillRect(0, 0, w, h);
    g.fillStyle = acento; g.fillRect(0, h * 0.06, w, 22); g.fillRect(0, h * 0.92, w, 22);
    for (const cx of [w * 0.5, w * 0.0, w * 1.0]) {
      g.save(); g.translate(cx, h / 2); g.rotate(-Math.PI / 2);
      marca(g, 0, -150, 150, acento);
      texto(g, titulo, 0, 40, 120, C.blanco, { esp: 10 });
      texto(g, sub, 0, 175, 70, acento, { peso: 600, esp: 12 });
      g.restore();
    }
    g.fillStyle = acento; g.globalAlpha = 0.9;
    for (const cx of [w * 0.25, w * 0.75]) { g.beginPath(); g.moveTo(cx - 160, h * 0.75); g.lineTo(cx + 160, h * 0.3); g.lineTo(cx + 160, h * 0.4); g.lineTo(cx - 160, h * 0.85); g.fill(); }
    g.globalAlpha = 1;
  });
  const lata = new THREE.Mesh(new THREE.CylinderGeometry(R, R, H, 64, 1, true), mat("#ffffff", { map: et, metalness: 0.55, roughness: 0.3, clearcoat: 1, side: THREE.DoubleSide }));
  lata.position.y = H / 2;
  const fondo = new THREE.Mesh(new THREE.CylinderGeometry(R, R * 0.97, 0.05, 64), mat("#b9bdc4", { metalness: 1, roughness: 0.25 }));
  fondo.position.y = 0.025;
  const aro = new THREE.Mesh(new THREE.TorusGeometry(R, 0.03, 16, 64), mat("#c9ccd2", { metalness: 1, roughness: 0.2 }));
  aro.rotation.x = Math.PI / 2; aro.position.y = H;
  const tapa = new THREE.Mesh(new THREE.CylinderGeometry(R + 0.035, R + 0.035, 0.13, 64), mat("#ffffff", { transmission: 0.9, roughness: 0.08, thickness: 0.2, ior: 1.45, transparent: true, opacity: 0.6 }));
  tapa.position.y = H + 0.05;
  grupo.add(lata, fondo, aro, tapa);
  const p = pelota(r, bola); p.position.set(0, H - r + 0.02, 0); grupo.add(p);
  return sombras(grupo);
}

// ----------------------------------------------------------------- cajas
function caja(w, h, d, caras, color = "#c9a46b") {
  const geo = new THREE.BoxGeometry(w, h, d);
  const m = (t) => (t ? mat("#ffffff", { map: t, roughness: 0.75 }) : mat(color, { roughness: 0.8 }));
  const box = new THREE.Mesh(geo, [m(caras.lado), m(caras.lado), m(caras.arriba), m(null), m(caras.frente), m(caras.lado)]);
  box.position.y = h / 2;
  return sombras(box);
}
function etiquetaCaja({ fondo = C.negro, acento = C.amarillo, titulo, sub, bola = "#d8ef2b", proporcion = 1.4 }) {
  return lienzo(1400, Math.round(1400 / proporcion), (g, w, h) => {
    g.fillStyle = fondo; g.fillRect(0, 0, w, h);
    g.fillStyle = acento; g.beginPath(); g.moveTo(0, h * 0.72); g.lineTo(w, h * 0.45); g.lineTo(w, h * 0.55); g.lineTo(0, h * 0.82); g.fill();
    marca(g, w * 0.5, h * 0.18, 110, acento);
    texto(g, titulo, w * 0.5, h * 0.42, 150, C.blanco, { esp: 6 });
    texto(g, sub, w * 0.5, h * 0.92, 60, C.blanco, { peso: 600, esp: 10 });
    if (bola) {
      g.fillStyle = bola; g.beginPath(); g.arc(w * 0.86, h * 0.2, h * 0.09, 0, Math.PI * 2); g.fill();
      g.strokeStyle = "#fff"; g.lineWidth = 8; g.beginPath(); g.arc(w * 0.86 - h * 0.12, h * 0.2, h * 0.09, -0.8, 0.8); g.stroke();
    }
  });
}

// ----------------------------------------------------------------- rollos (overgrip, grip, protector)
function rollo({ rOut = 0.45, rIn = 0.2, alto = 0.34, color = C.blanco, rayas = "rgba(0,0,0,0.12)", transparente = false, perforado = false }) {
  const s = new THREE.Shape(); s.absarc(0, 0, rOut, 0, Math.PI * 2);
  const h = new THREE.Path(); h.absarc(0, 0, rIn, 0, Math.PI * 2, true); s.holes.push(h);
  const geo = new THREE.ExtrudeGeometry(s, { depth: alto, bevelEnabled: true, bevelThickness: 0.025, bevelSize: 0.02, bevelSegments: 3, curveSegments: 64 });
  geo.translate(0, 0, -alto / 2);
  const t = lienzo(512, 512, (g, w, hh) => {
    g.fillStyle = color; g.fillRect(0, 0, w, hh);
    g.strokeStyle = rayas; g.lineWidth = 2;
    for (let r = (rIn / rOut) * w / 2; r < w / 2; r += 5) { g.beginPath(); g.arc(w / 2, hh / 2, r, 0, Math.PI * 2); g.stroke(); }
    if (perforado) { g.fillStyle = "rgba(0,0,0,0.35)"; for (let i = 0; i < 600; i++) { const a = rnd() * 6.28, r = (rIn / rOut + rnd() * (1 - rIn / rOut)) * w / 2; g.fillRect(w / 2 + Math.cos(a) * r, hh / 2 + Math.sin(a) * r, 3, 3); } }
  });
  t.repeat.set(1 / (2 * rOut), 1 / (2 * rOut)); t.offset.set(0.5, 0.5);
  const m = transparente
    ? [mat("#ffffff", { transmission: 0.85, roughness: 0.15, thickness: 0.5, transparent: true, opacity: 0.85 }), mat("#ffffff", { transmission: 0.8, roughness: 0.2, thickness: 0.5 })]
    : [mat("#ffffff", { map: t, roughness: 0.75 }), mat(color, { roughness: 0.8, map: texturaGrip(color, rayas) })];
  const malla = new THREE.Mesh(geo, m);
  const g = new THREE.Group(); g.add(malla);
  if (transparente) {
    const nucleo = new THREE.Mesh(new THREE.CylinderGeometry(rIn + 0.04, rIn + 0.04, alto, 48, 1, true), mat("#b48a55", { roughness: 0.9, side: THREE.DoubleSide }));
    nucleo.rotation.x = Math.PI / 2; g.add(nucleo);
  }
  return sombras(g);
}

// ----------------------------------------------------------------- bolsas
function texturaTela(base, acento, { logo = true, titulo = "", franja = true, claro = false } = {}, w = 1400, h = 700) {
  return lienzo(w, h, (g) => {
    g.fillStyle = base; g.fillRect(0, 0, w, h);
    ruido(g, w, h, 30000, 0.08); ruido(g, w, h, 30000, 0.1, false);
    if (franja) {
      g.fillStyle = acento; g.beginPath(); g.moveTo(w * 0.55, h); g.lineTo(w * 0.78, 0); g.lineTo(w * 0.9, 0); g.lineTo(w * 0.67, h); g.fill();
    }
    if (logo) marca(g, w * 0.32, h * 0.46, h * 0.16, claro ? C.negro : acento === base ? C.blanco : acento);
    if (titulo) texto(g, titulo, w * 0.32, h * 0.66, h * 0.07, claro ? C.grafito : C.blanco, { peso: 600, esp: 8 });
  });
}
function asa(radio = 0.35, grosor = 0.05, color = C.negro) {
  const m = new THREE.Mesh(new THREE.TorusGeometry(radio, grosor, 16, 48, Math.PI), mat(color, { roughness: 0.7 }));
  return sombras(m);
}
function bolsa({ w, h, d, r, base, acento, titulo, asas = 2, correa = true, claro = false }) {
  const grupo = new THREE.Group();
  const tf = texturaTela(base, acento, { titulo, claro });
  const tl = texturaTela(base, acento, { logo: false, franja: false });
  const geo = new RoundedBoxGeometry(w, h, d, 8, r);
  const lado = mat("#ffffff", { map: tl, roughness: 0.85, sheen: 0.4 });
  const frente = mat("#ffffff", { map: tf, roughness: 0.8, sheen: 0.4 });
  const cuerpo = new THREE.Mesh(geo, [lado, lado, lado, lado, frente, frente]);
  cuerpo.position.y = h / 2;
  grupo.add(cuerpo);
  // cremallera
  const cr = new THREE.Mesh(new THREE.BoxGeometry(w - r * 1.2, 0.035, 0.07), mat("#0c0c0e", { roughness: 0.5 }));
  cr.position.set(0, h + 0.001, 0); grupo.add(cr);
  const tirador = new THREE.Mesh(new RoundedBoxGeometry(0.1, 0.03, 0.22, 2, 0.012), mat(acento === base ? C.amarillo : acento, { metalness: 0.4, roughness: 0.3 }));
  tirador.position.set(w * 0.3, h + 0.03, 0.12); grupo.add(tirador);
  if (asas) {
    for (const z of asas === 2 ? [-d * 0.22, d * 0.22] : [0]) {
      const a = asa(Math.min(0.42, w * 0.16), 0.045, C.negro);
      a.position.set(0, h - 0.02, z); grupo.add(a);
    }
  }
  if (correa) {
    const curva = new THREE.CatmullRomCurve3([
      new THREE.Vector3(-w / 2 + 0.05, h * 0.75, -d * 0.1), new THREE.Vector3(-w * 0.35, h + 0.42, -d * 0.3),
      new THREE.Vector3(0, h + 0.55, -d * 0.45), new THREE.Vector3(w * 0.35, h + 0.42, -d * 0.3), new THREE.Vector3(w / 2 - 0.05, h * 0.75, -d * 0.1),
    ]);
    const tubo = new THREE.Mesh(new THREE.TubeGeometry(curva, 80, 0.035, 8), mat(C.negro, { roughness: 0.8 }));
    tubo.scale.set(1, 1, 1); grupo.add(tubo);
  }
  return sombras(grupo);
}
function mochila({ base, acento, titulo }) {
  const grupo = new THREE.Group();
  const w = 1.45, h = 2.05, d = 0.8;
  const tl = texturaTela(base, acento, { logo: false, franja: false });
  const lado = mat("#ffffff", { map: tl, roughness: 0.85, sheen: 0.4 });
  const cuerpo = new THREE.Mesh(new RoundedBoxGeometry(w, h, d, 8, 0.32), lado);
  cuerpo.position.y = h / 2; grupo.add(cuerpo);
  const tf = texturaTela(base, acento, { titulo }, 1000, 800);
  const bolsillo = new THREE.Mesh(new RoundedBoxGeometry(1.15, 1.0, 0.3, 6, 0.12), [lado, lado, lado, lado, mat("#ffffff", { map: tf, roughness: 0.8, sheen: 0.4 }), lado]);
  bolsillo.position.set(0, 0.68, d / 2); grupo.add(bolsillo);
  const a = asa(0.22, 0.04); a.position.set(0, h - 0.02, -0.1); grupo.add(a);
  for (const x of [-0.42, 0.42]) {
    const c = new THREE.Mesh(new RoundedBoxGeometry(0.22, 1.7, 0.1, 3, 0.04), mat(C.negro, { roughness: 0.8 }));
    c.position.set(x, 1.05, -d / 2 - 0.08); grupo.add(c);
  }
  // mango de pala asomando del compartimento lateral
  const m = mango(C.blanco, acento === base ? C.amarillo : acento, 0.9, 0.15);
  m.rotation.z = -0.12; m.position.set(0.48, h + 0.68, 0); grupo.add(m);
  return sombras(grupo);
}

// ----------------------------------------------------------------- cesta de pelotas
function cesta() {
  const grupo = new THREE.Group();
  const R = 1.0, H = 1.25, base = 1.15;
  const metal = mat("#d4d6da", { metalness: 1, roughness: 0.25 });
  const negro = mat(C.negro, { metalness: 0.6, roughness: 0.35 });
  for (let i = 0; i < 28; i++) {
    const a = (i / 28) * Math.PI * 2;
    const v = new THREE.Mesh(new THREE.CylinderGeometry(0.012, 0.012, H, 6), negro);
    v.position.set(Math.cos(a) * R, base + H / 2, Math.sin(a) * R); grupo.add(v);
  }
  for (const y of [0, 0.33, 0.66, 1]) {
    const t = new THREE.Mesh(new THREE.TorusGeometry(R, y === 1 || y === 0 ? 0.03 : 0.015, 8, 96), y === 1 ? metal : negro);
    t.rotation.x = Math.PI / 2; t.position.y = base + y * H; grupo.add(t);
  }
  const fondo = new THREE.Mesh(new THREE.CylinderGeometry(R, R, 0.02, 48), negro); fondo.position.y = base; grupo.add(fondo);
  for (const [sx, sz] of [[1, 1], [-1, -1], [1, -1], [-1, 1]]) {
    const ox = sx * 0.7, oz = sz * 0.7;
    const curva = new THREE.LineCurve3(new THREE.Vector3(ox * 0.95, base + 0.05, oz * 0.95), new THREE.Vector3(ox * 1.35, 0.02, oz * 1.35));
    grupo.add(new THREE.Mesh(new THREE.TubeGeometry(curva, 4, 0.035, 10), metal));
    const pie = new THREE.Mesh(new THREE.SphereGeometry(0.06, 16, 8), mat(C.negro)); pie.position.set(ox * 1.35, 0.04, oz * 1.35); grupo.add(pie);
  }
  for (const s of [1, -1]) {
    const a = new THREE.Mesh(new THREE.TorusGeometry(0.32, 0.03, 10, 32, Math.PI), metal);
    a.position.set(s * R, base + H, 0); a.rotation.y = Math.PI / 2; grupo.add(a);
  }
  const r = 0.22;
  for (let capa = 0; capa < 7; capa++) {
    const y = base + r + capa * r * 1.6;
    const lim = capa < 5 ? R - r - 0.02 : R * (0.75 - (capa - 5) * 0.3);
    for (let x = -lim; x <= lim; x += r * 2.05) for (let z = -lim; z <= lim; z += r * 2.05) {
      const xx = x + (capa % 2) * r, zz = z + (capa % 2) * r;
      if (Math.hypot(xx, zz) > lim) continue;
      if (capa < 5 && rnd() < 0.15) continue;
      const p = pelota(r, "#d8ef2b"); p.position.set(xx + (rnd() - 0.5) * 0.05, y + (rnd() - 0.5) * 0.06, zz + (rnd() - 0.5) * 0.05); grupo.add(p);
    }
  }
  return sombras(grupo);
}

function cubo() {
  const grupo = new THREE.Group();
  const prof = [];
  for (let i = 0; i <= 20; i++) { const t = i / 20; prof.push(new THREE.Vector2(0.78 + t * 0.18, t * 1.25)); }
  const cuerpo = new THREE.Mesh(new THREE.LatheGeometry(prof, 64), mat("#3a414d", { roughness: 0.45, clearcoat: 0.4, side: THREE.DoubleSide }));
  grupo.add(cuerpo);
  const fondo = new THREE.Mesh(new THREE.CylinderGeometry(0.78, 0.78, 0.04, 48), mat("#2a2f38")); fondo.position.y = 0.02; grupo.add(fondo);
  const borde = new THREE.Mesh(new THREE.TorusGeometry(0.96, 0.035, 12, 64), mat(C.negro, { roughness: 0.4 })); borde.rotation.x = Math.PI / 2; borde.position.y = 1.25; grupo.add(borde);
  const et = lienzo(1200, 400, (g, w, h) => { g.fillStyle = C.amarillo; g.fillRect(0, 0, w, h); marca(g, w * 0.55, h * 0.38, 110, C.negro); texto(g, "TRAINING · SIN PRESIÓN", w / 2, h * 0.78, 64, C.negro, { peso: 700, esp: 6 }); });
  const lbl = new THREE.Mesh(new THREE.CylinderGeometry(0.885, 0.855, 0.5, 64, 1, true, -0.75, 1.5), mat("#ffffff", { map: et, roughness: 0.5, side: THREE.DoubleSide }));
  lbl.position.y = 0.66; grupo.add(lbl);
  const a = new THREE.Mesh(new THREE.TorusGeometry(0.95, 0.02, 8, 64, Math.PI), mat("#c8cbd1", { metalness: 1, roughness: 0.3 }));
  a.position.y = 1.2; a.rotation.y = 0.3; a.rotation.x = -0.6; grupo.add(a);
  const r = 0.2;
  for (let capa = 0; capa < 7; capa++) {
    const y = 0.06 + r + capa * r * 1.65;
    const lim = capa < 6 ? 0.76 + capa * 0.025 - r : 0.4;
    for (let x = -lim; x <= lim; x += r * 2.05) for (let z = -lim; z <= lim; z += r * 2.05) {
      const xx = x + (capa % 2) * r * 0.9, zz = z + (capa % 2) * r * 0.9;
      if (Math.hypot(xx, zz) > lim) continue;
      const p = pelota(r, "#cfe62a"); p.position.set(xx, y, zz); grupo.add(p);
    }
  }
  return sombras(grupo);
}

// ----------------------------------------------------------------- funda de pala
function funda({ base, acento }) {
  const c = contornoPala("lagrima", 3.25);
  const pts = c.puntos.map(([x, y]) => [x * 1.06, y - 0.15]);
  pts.splice(0, 0); // forma completa
  const s = formaDesdePuntos(pts);
  const geo = new THREE.ExtrudeGeometry(s, { depth: 0.22, bevelEnabled: true, bevelThickness: 0.16, bevelSize: 0.1, bevelSegments: 8, curveSegments: 12 });
  geo.translate(0, 0, -0.11);
  const t = lienzo(1024, 1200, (g, w, h) => {
    g.fillStyle = base; g.fillRect(0, 0, w, h);
    ruido(g, w, h, 40000, 0.07); ruido(g, w, h, 40000, 0.12, false);
    g.fillStyle = acento; g.beginPath(); g.moveTo(0, h * 0.85); g.lineTo(w, h * 0.55); g.lineTo(w, h * 0.62); g.lineTo(0, h * 0.92); g.fill();
    marca(g, w / 2 + 30, h * 0.32, 110, acento === base ? C.blanco : acento);
    texto(g, "THERMO COVER", w / 2, h * 0.45, 70, C.blanco, { peso: 600, esp: 10 });
  });
  t.repeat.set(1 / (2 * 1.06 * c.W), 1 / 3.2); t.offset.set(0.5, 0.05);
  const m = new THREE.Mesh(geo, [mat("#ffffff", { map: t, roughness: 0.85 }), mat(base, { roughness: 0.9 })]);
  const g = new THREE.Group(); g.add(m);
  const borde = pts.map(([x, y]) => new THREE.Vector3(x * 1.012, y + (y < 0.3 ? -0.01 : 0), 0));
  const zip = new THREE.Mesh(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(borde, true), 400, 0.035, 6, true), mat("#0b0b0c", { roughness: 0.5 }));
  g.add(zip);
  const asaM = new THREE.Mesh(new THREE.TorusGeometry(0.22, 0.04, 10, 32, Math.PI), mat(C.negro));
  asaM.position.set(0, 3.08, 0); g.add(asaM);
  return sombras(g);
}

// ----------------------------------------------------------------- ropa en plano
function espejo(der) { return [...der, ...der.slice(1, -1).reverse().map(([x, y]) => [-x, y])]; }
const PATRONES = {
  camiseta: espejo([[0, 1.82], [0.42, 2.02], [1.0, 1.9], [1.78, 1.38], [1.48, 1.0], [1.04, 1.28], [1.08, -0.22], [0, -0.26]]),
  mujer: espejo([[0, 1.72], [0.4, 2.0], [0.92, 1.9], [1.42, 1.5], [1.2, 1.2], [0.92, 1.36], [0.82, 0.62], [0.98, -0.2], [0, -0.24]]),
  polo: espejo([[0, 1.92], [0.4, 2.02], [1.0, 1.9], [1.78, 1.38], [1.48, 1.0], [1.04, 1.28], [1.08, -0.22], [0, -0.26]]),
  sudadera: espejo([[0, 1.86], [0.44, 2.04], [1.04, 1.92], [1.9, 0.6], [2.12, -0.14], [1.72, -0.24], [1.18, 0.72], [1.1, -0.28], [0, -0.3]]),
  pantalon: [[0, 0.5], [0.12, -0.25], [1.22, -0.18], [1.06, 1.28], [-1.06, 1.28], [-1.22, -0.18], [-0.12, -0.25]],
  falda: [[0, -0.42], [1.45, -0.32], [0.9, 1.25], [-0.9, 1.25], [-1.45, -0.32]],
};
function prenda({ patron, base, acento, detalle = C.blanco, estilo = "panel", logo = "pecho" }) {
  const pts = PATRONES[patron];
  const s = formaDesdePuntos(pts);
  const xs = pts.map((p) => p[0]), ys = pts.map((p) => p[1]);
  const x0 = Math.min(...xs), x1 = Math.max(...xs), y0 = Math.min(...ys), y1 = Math.max(...ys);
  const geo = new THREE.ExtrudeGeometry(s, { depth: 0.02, bevelEnabled: true, bevelThickness: 0.035, bevelSize: 0.05, bevelSegments: 5, curveSegments: 8 });
  const W = 1400, H = Math.round(1400 * (y1 - y0) / (x1 - x0));
  const px = (x) => ((x - x0) / (x1 - x0)) * W, py = (y) => H - ((y - y0) / (y1 - y0)) * H;
  const t = lienzo(W, H, (g) => {
    g.fillStyle = base; g.fillRect(0, 0, W, H);
    for (let y = 0; y < H; y += 4) { g.fillStyle = y % 8 ? "rgba(255,255,255,0.025)" : "rgba(0,0,0,0.04)"; g.fillRect(0, y, W, 2); }
    ruido(g, W, H, 20000, 0.06);
    g.fillStyle = acento;
    if (estilo === "panel") { g.fillRect(px(0.98), py(1.3), W, py(-0.3) - py(1.3)); g.fillRect(0, py(1.3), px(-0.98), py(-0.3) - py(1.3)); }
    if (estilo === "franja") { g.beginPath(); g.moveTo(px(-1.2), py(0.2)); g.lineTo(px(1.2), py(1.1)); g.lineTo(px(1.2), py(0.95)); g.lineTo(px(-1.2), py(0.05)); g.fill(); }
    if (estilo === "hombros") { g.fillRect(0, py(2.1), W, py(1.72) - py(2.1)); }
    if (estilo === "lateral") { g.fillRect(px(0.84), 0, px(1.0) - px(0.84), H); g.fillRect(px(-1.0), 0, px(1.0) - px(0.84), H); }
    if (estilo === "pliegues") { g.strokeStyle = "rgba(0,0,0,0.18)"; g.lineWidth = 6; for (let k = -4; k <= 4; k++) { g.beginPath(); g.moveTo(px(k * 0.2), py(1.1)); g.lineTo(px(k * 0.33), py(-0.38)); g.stroke(); } g.fillRect(0, py(-0.18), W, 30); }
    if (patron === "sudadera") { g.fillStyle = "rgba(0,0,0,0.25)"; g.fillRect(0, py(-0.06), W, H); g.fillRect(px(1.7), 0, W, H); g.fillRect(0, 0, px(-1.7), H); }
    if (patron === "pantalon" || patron === "falda") { g.fillStyle = "rgba(0,0,0,0.28)"; g.fillRect(0, 0, W, py(1.05)); }
    const c = logo === "pecho" ? [px(0.5), py(1.45), 52] : logo === "centro" ? [px(0), py(1.15), 110] : [px(0.62), py(0.15), 44];
    marca(g, c[0] + c[2] * 0.4, c[1], c[2], detalle);
  });
  t.repeat.set(1 / (x1 - x0), 1 / (y1 - y0)); t.offset.set(-x0 / (x1 - x0), -y0 / (y1 - y0));
  const grupo = new THREE.Group();
  grupo.add(new THREE.Mesh(geo, [mat("#ffffff", { map: t, roughness: 0.92 }), mat(base, { roughness: 0.95 })]));
  const cuello = (pts2, r = 0.035, color = detalle) => {
    const m = new THREE.Mesh(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts2.map(([x, y]) => new THREE.Vector3(x, y, 0.13))), 40, r, 8), mat(color, { roughness: 0.85 }));
    grupo.add(m);
  };
  if (patron === "camiseta" || patron === "sudadera") cuello([[-0.42, 2.0], [-0.2, 1.86], [0, 1.82], [0.2, 1.86], [0.42, 2.0]], 0.045, patron === "sudadera" ? base : acento);
  if (patron === "mujer") cuello([[-0.4, 1.98], [-0.15, 1.8], [0, 1.72], [0.15, 1.8], [0.4, 1.98]], 0.035, acento);
  if (patron === "polo") {
    for (const sx of [1, -1]) {
      const col = new THREE.Shape(); col.moveTo(0, 1.95); col.lineTo(sx * 0.46, 2.04); col.lineTo(sx * 0.34, 1.62); col.closePath();
      const gc = new THREE.ExtrudeGeometry(col, { depth: 0.02, bevelEnabled: true, bevelThickness: 0.03, bevelSize: 0.02, bevelSegments: 3 });
      const mc = new THREE.Mesh(gc, mat(base, { roughness: 0.9 })); mc.position.z = 0.12; grupo.add(mc);
    }
    const tapeta = new THREE.Mesh(new RoundedBoxGeometry(0.16, 0.55, 0.03, 2, 0.01), mat(acento, { roughness: 0.85 })); tapeta.position.set(0, 1.62, 0.12); grupo.add(tapeta);
    for (const y of [1.75, 1.5]) { const b = new THREE.Mesh(new THREE.CylinderGeometry(0.035, 0.035, 0.02, 16), mat(C.blanco, { roughness: 0.3 })); b.rotation.x = Math.PI / 2; b.position.set(0, y, 0.15); grupo.add(b); }
  }
  if (patron === "pantalon") for (const x of [-0.08, 0.08]) cuello([[x, 1.12], [x * 1.5, 0.95], [x * 2, 0.78]], 0.018, C.blanco);
  grupo.rotation.x = -Math.PI / 2;
  const cont = new THREE.Group(); cont.add(grupo);
  return sombras(cont);
}
function calcetines(colores) {
  const cont = new THREE.Group();
  colores.forEach(([base, acento], i) => {
    const s = new THREE.Shape();
    s.moveTo(-0.3, 1.6); s.lineTo(0.3, 1.6); s.lineTo(0.3, 0.35); s.quadraticCurveTo(0.33, 0.05, 0.62, -0.05);
    s.lineTo(1.05, -0.08); s.quadraticCurveTo(1.32, -0.12, 1.3, -0.32); s.quadraticCurveTo(1.28, -0.52, 1.0, -0.52);
    s.lineTo(0.0, -0.52); s.quadraticCurveTo(-0.36, -0.5, -0.32, -0.05); s.closePath();
    const geo = new THREE.ExtrudeGeometry(s, { depth: 0.02, bevelEnabled: true, bevelThickness: 0.06, bevelSize: 0.05, bevelSegments: 4, curveSegments: 16 });
    const t = lienzo(600, 800, (g, w, h) => {
      g.fillStyle = base; g.fillRect(0, 0, w, h); ruido(g, w, h, 8000, 0.06);
      g.fillStyle = acento; g.fillRect(0, h * 0.06, w, h * 0.03); g.fillRect(0, h * 0.11, w, h * 0.03);
      g.fillStyle = "rgba(0,0,0,0.15)"; g.fillRect(w * 0.62, h * 0.8, w, h);
      g.save(); g.translate(w * 0.26, h * 0.35); g.rotate(-Math.PI / 2); marca(g, 0, 0, 34, acento, false); g.restore();
    });
    t.repeat.set(1 / 1.7, 1 / 2.15); t.offset.set(0.35 / 1.7, 0.55 / 2.15);
    const m = new THREE.Mesh(geo, [mat("#ffffff", { map: t, roughness: 0.95, sheen: 0.6 }), mat(base, { roughness: 0.95 })]);
    const g = new THREE.Group(); g.add(m);
    g.rotation.x = -Math.PI / 2; g.rotation.z = 0; g.position.set((i - 1) * 0.95, 0.04 + i * 0.03, 0);
    g.rotateOnWorldAxis(new THREE.Vector3(0, 1, 0), (i - 1) * 0.12);
    cont.add(g);
  });
  return sombras(cont);
}

// ----------------------------------------------------------------- gorra y visera
function texturaVuelta(base, acento, { u = 0.5, v = 0.5, logo = 70, paneles = 0, w = 2048, h = 1024, rayas = null } = {}) {
  return lienzo(w, h, (g) => {
    g.fillStyle = base; g.fillRect(0, 0, w, h);
    ruido(g, w, h, 30000, 0.05); ruido(g, w, h, 30000, 0.07, false);
    if (rayas) { g.fillStyle = rayas; g.fillRect(0, h * 0.12, w, h * 0.08); g.fillRect(0, h * 0.8, w, h * 0.08); }
    g.strokeStyle = "rgba(0,0,0,0.25)"; g.lineWidth = 3;
    for (let i = 0; i < paneles; i++) { const x = ((i + 0.5) / paneles) * w; g.beginPath(); g.moveTo(x, 0); g.lineTo(x, h); g.stroke(); }
    // el logo se dibuja estirado en u para compensar la vuelta completa
    g.save(); g.translate(u * w, v * h); g.scale(0.55, 1); marca(g, logo * 0.4, 0, logo, acento); g.restore();
  });
}
function gorra({ base, acento, visera = base }) {
  const g = new THREE.Group();
  const t = texturaVuelta(base, acento, { u: 0.25, v: 0.36, logo: 150, paneles: 6 });
  const copa = new THREE.Mesh(new THREE.SphereGeometry(1, 64, 32, 0, Math.PI * 2, 0, Math.PI / 2), mat("#ffffff", { map: t, roughness: 0.9, sheen: 0.5, side: THREE.DoubleSide }));
  copa.scale.set(1, 0.78, 1.1); g.add(copa);
  const ala = new THREE.Shape(); ala.moveTo(-0.92, 0); ala.quadraticCurveTo(-0.95, 1.25, 0, 1.3); ala.quadraticCurveTo(0.95, 1.25, 0.92, 0); ala.quadraticCurveTo(0, 0.65, -0.92, 0);
  const ga = new THREE.ExtrudeGeometry(ala, { depth: 0.03, bevelEnabled: true, bevelThickness: 0.02, bevelSize: 0.02, bevelSegments: 3, curveSegments: 24 });
  const p = ga.attributes.position;
  for (let i = 0; i < p.count; i++) { const x = p.getX(i); p.setZ(i, p.getZ(i) + x * x * 0.22); }
  ga.computeVertexNormals();
  const m = new THREE.Mesh(ga, mat(visera, { roughness: 0.85 }));
  m.rotation.x = Math.PI / 2 - 0.12; m.position.set(0, 0.06, 0.43); g.add(m);
  const boton = new THREE.Mesh(new THREE.SphereGeometry(0.07, 16, 8), mat(acento)); boton.position.y = 0.78; g.add(boton);
  g.position.y = 0.02;
  return sombras(g);
}
function viseraP({ base, acento }) {
  const g = new THREE.Group();
  const t = texturaVuelta(base, acento, { u: 0.25 * 0 + 0.5, v: 0.5, logo: 200, w: 2048, h: 400 });
  const banda = new THREE.Mesh(new THREE.CylinderGeometry(1.0, 1.0, 0.42, 96, 1, true, -Math.PI * 0.75, Math.PI * 1.5), mat("#ffffff", { map: t, roughness: 0.9, side: THREE.DoubleSide }));
  banda.position.y = 0.21;
  t.offset.x = 0; g.add(banda);
  const ala = new THREE.Shape(); ala.moveTo(-0.95, 0); ala.quadraticCurveTo(-0.95, 1.25, 0, 1.3); ala.quadraticCurveTo(0.95, 1.25, 0.95, 0); ala.quadraticCurveTo(0, 0.8, -0.95, 0);
  const ga = new THREE.ExtrudeGeometry(ala, { depth: 0.03, bevelEnabled: true, bevelThickness: 0.02, bevelSize: 0.02, bevelSegments: 3, curveSegments: 24 });
  const p = ga.attributes.position;
  for (let i = 0; i < p.count; i++) { const x = p.getX(i); p.setZ(i, p.getZ(i) + x * x * 0.2); }
  ga.computeVertexNormals();
  const m = new THREE.Mesh(ga, mat(base, { roughness: 0.85 })); m.rotation.x = Math.PI / 2 - 0.1; m.position.set(0, 0.05, 0.3); g.add(m);
  const cierre = new THREE.Mesh(new THREE.TorusGeometry(1.0, 0.03, 8, 48, Math.PI * 0.5), mat(C.negro)); cierre.rotation.x = Math.PI / 2; cierre.rotation.z = Math.PI * 1.25; cierre.position.y = 0.2; g.add(cierre);
  return sombras(g);
}

// ----------------------------------------------------------------- piezas de revolución
function perfil(pts, n = 60) {
  // reparte los puntos a la misma distancia para que la v de la textura sea uniforme
  const curva = new THREE.SplineCurve(pts.map(([x, y]) => new THREE.Vector2(x, y)));
  return curva.getSpacedPoints(n);
}
function munequera({ base, acento, alto = 0.8, rIn = 0.42, rOut = 0.56 }) {
  const pr = perfil([[rIn, alto * 0.05], [rIn + 0.02, 0], [rOut - 0.04, 0], [rOut, alto * 0.08], [rOut + 0.01, alto * 0.5], [rOut, alto * 0.92], [rOut - 0.04, alto], [rIn + 0.02, alto], [rIn, alto * 0.95], [rIn - 0.01, alto * 0.5], [rIn, alto * 0.05]], 120);
  const t = texturaVuelta(base, acento, { u: 0.5, v: 0.5, logo: 120, w: 2048, h: 1024 });
  const m = new THREE.Mesh(new THREE.LatheGeometry(pr, 96, Math.PI), mat("#ffffff", { map: t, roughness: 1, sheen: 1, sheenRoughness: 0.8, sheenColor: new THREE.Color(base) }));
  return sombras(m);
}
function botella({ base, acento }) {
  const pr = perfil([[0, 0], [0.38, 0], [0.42, 0.06], [0.42, 1.7], [0.4, 1.86], [0.3, 2.02], [0.27, 2.12], [0.27, 2.2], [0, 2.2]], 120);
  const t = lienzo(2048, 1024, (g, w, h) => {
    g.fillStyle = base; g.fillRect(0, 0, w, h);
    ruido(g, w, h, 20000, 0.05);
    g.fillStyle = acento; g.fillRect(0, h * 0.18, w, h * 0.025);
    g.save(); g.translate(w * 0.5, h * 0.5); g.rotate(-Math.PI / 2); g.scale(1, 0.75); marca(g, 0, 0, 120, acento); g.restore();
    texto(g, "750 ML · ACERO INOX", w * 0.5 + 170, h * 0.5, 34, "rgba(255,255,255,0.7)", { peso: 600 });
  });
  t.center.set(0.5, 0.5); t.rotation = 0;
  const g = new THREE.Group();
  const cuerpo = new THREE.Mesh(new THREE.LatheGeometry(pr, 96, Math.PI), mat("#ffffff", { map: t, roughness: 0.45, metalness: 0.35, clearcoat: 0.3 }));
  // la textura se pinta en vertical: v recorre el perfil
  g.add(cuerpo);
  const tapon = new THREE.Mesh(new THREE.CylinderGeometry(0.3, 0.3, 0.32, 48), mat(C.negro, { roughness: 0.5 })); tapon.position.y = 2.36; g.add(tapon);
  const lazo = new THREE.Mesh(new THREE.TorusGeometry(0.18, 0.045, 12, 32), mat(C.negro, { roughness: 0.5 })); lazo.position.set(0, 2.6, 0); g.add(lazo);
  const anillo = new THREE.Mesh(new THREE.TorusGeometry(0.29, 0.02, 8, 48), mat(acento)); anillo.rotation.x = Math.PI / 2; anillo.position.y = 2.21; g.add(anillo);
  return sombras(g);
}
function toalla({ base, acento }) {
  const g = new THREE.Group();
  const t = lienzo(1400, 400, (c, w, h) => {
    c.fillStyle = base; c.fillRect(0, 0, w, h); ruido(c, w, h, 40000, 0.1); ruido(c, w, h, 40000, 0.12, false);
    c.fillStyle = acento; c.fillRect(0, h * 0.2, w, h * 0.12);
    marca(c, w * 0.62, h * 0.62, 90, acento);
  });
  const tt = lienzo(1400, 900, (c, w, h) => { c.fillStyle = base; c.fillRect(0, 0, w, h); ruido(c, w, h, 60000, 0.1); ruido(c, w, h, 60000, 0.12, false); c.fillStyle = acento; c.fillRect(w * 0.08, 0, w * 0.05, h); });
  const lado = mat("#ffffff", { map: tt, roughness: 1, sheen: 1, sheenColor: new THREE.Color(base) });
  for (let i = 0; i < 3; i++) {
    const caja2 = new THREE.Mesh(new RoundedBoxGeometry(2.6 - i * 0.02, 0.24, 1.6, 6, 0.1), [lado, lado, lado, lado, i === 2 ? mat("#ffffff", { map: t, roughness: 1, sheen: 1 }) : lado, lado]);
    caja2.position.set(i * 0.02, 0.12 + i * 0.235, i * 0.01); g.add(caja2);
  }
  return sombras(g);
}
function cuerda({ color, acento }) {
  const g = new THREE.Group();
  const m = mat(color, { roughness: 0.3, clearcoat: 0.6 });
  for (let i = 0; i < 14; i++) {
    const t = new THREE.Mesh(new THREE.TorusGeometry(0.95 + (rnd() - 0.5) * 0.08, 0.016, 8, 160), m);
    t.rotation.x = Math.PI / 2 + (rnd() - 0.5) * 0.08; t.rotation.y = (rnd() - 0.5) * 0.08; t.position.set((rnd() - 0.5) * 0.05, 0.03 + i * 0.012, (rnd() - 0.5) * 0.05);
    g.add(t);
  }
  const et = lienzo(800, 400, (c, w, h) => { c.fillStyle = C.negro; c.fillRect(0, 0, w, h); c.fillStyle = acento; c.fillRect(0, 0, w, 30); marca(c, w * 0.55, h * 0.42, 80, acento); texto(c, "TOUR POLY 1,25 · 12 M", w / 2, h * 0.75, 44, C.blanco, { peso: 600, esp: 4 }); });
  const tag = new THREE.Mesh(new RoundedBoxGeometry(1.1, 0.06, 0.55, 2, 0.02), [mat(C.negro), mat(C.negro), mat("#ffffff", { map: et, roughness: 0.5 }), mat(C.negro), mat(C.negro), mat(C.negro)]);
  tag.position.set(0, 0.24, 0.95); tag.rotation.x = 0.0; g.add(tag);
  return sombras(g);
}
function antivibrador(color, acento) {
  const pr = perfil([[0, 0], [0.32, 0], [0.4, 0.06], [0.4, 0.16], [0.3, 0.24], [0, 0.26]], 40);
  const t = lienzo(1024, 256, (c, w, h) => { c.fillStyle = color; c.fillRect(0, 0, w, h); texto(c, "H", w * 0.5, h * 0.3, 160, acento, { peso: 900 }); });
  const g = new THREE.Group();
  const m = new THREE.Mesh(new THREE.LatheGeometry(pr, 64, Math.PI), mat("#ffffff", { map: t, roughness: 0.6, clearcoat: 0.4 }));
  const ranura = new THREE.Mesh(new THREE.BoxGeometry(0.7, 0.06, 0.08), mat("#000")); ranura.position.y = 0.05;
  g.add(m, ranura);
  return sombras(g);
}

// ----------------------------------------------------------------- modelos por artículo
// Colores aproximados de cada artículo, sin logotipos: son imágenes orientativas
// hasta tener las fotos oficiales del proveedor.
const amarilloBola = "#d8ef2b";
const botePadel = (color, acento) => () => { const g = new THREE.Group(); g.add(bote({ color, acento })); const p = pelota(0.33); p.position.set(0.85, 0.33, 0.35); g.add(p); return g; };
const boteTenis = (color, acento) => () => { const g = new THREE.Group(); g.add(bote({ n: 4, color, acento, bola: "#d4ec2a" })); const p = pelota(0.33, "#d4ec2a"); p.position.set(0.85, 0.33, 0.35); g.add(p); return g; };
const tresRollos = (colores) => () => { const g = new THREE.Group(); colores.forEach((c, i) => { const r = rollo({ color: c, rayas: c === C.negro ? "rgba(255,255,255,0.12)" : "rgba(0,0,0,0.12)" }); r.position.set((i - 1) * 0.95, 0.47, 0); g.add(r); }); return g; };
const neutro = (color) => lienzo(64, 64, (c) => { c.fillStyle = color; c.fillRect(0, 0, 64, 64); });
export const MODELOS = {
  "bullpadel-vertex-05-2027": () => pala({ forma: "diamante", base: "#101216", acento: "#e33a2c", segundo: C.blanco, marco: "#101216", grip: C.blanco, carbono: true }),
  "bullpadel-hack-05-2027": () => pala({ forma: "diamante", base: "#0d0e11", acento: "#ff6a1a", segundo: "#ffd21a", marco: "#0d0e11", grip: C.negro, carbono: true, estilo: "marco" }),
  "bullpadel-neuron-02-2027": () => pala({ forma: "lagrima", base: C.blanco, acento: "#1fb5a8", segundo: C.negro, marco: C.negro, grip: C.blanco, estilo: "diagonal" }),
  "nox-at10-genius-18k-2026": () => pala({ forma: "lagrima", base: "#121316", acento: "#c9a24a", segundo: C.blanco, marco: "#121316", grip: C.negro, carbono: true, estilo: "ondas" }),
  "nox-at10-genius-attack-18k-2026": () => pala({ forma: "diamante", base: "#121316", acento: "#c9a24a", segundo: "#e33a2c", marco: "#121316", grip: C.negro, carbono: true, estilo: "marco" }),
  "adidas-metalbone-hrd-plus-2026": () => pala({ forma: "diamante", base: "#9aa0a8", acento: "#16181c", segundo: "#e8432f", marco: "#16181c", grip: C.negro, carbono: true, estilo: "degradado" }),
  "adidas-metalbone-2026": () => pala({ forma: "diamante", base: "#16181c", acento: "#8e959e", segundo: "#ffd21a", marco: "#16181c", grip: C.negro, carbono: true, estilo: "diagonal" }),
  "kombat-fuji-2026": () => pala({ forma: "lagrima", base: C.blanco, acento: "#e8432f", segundo: "#16181c", marco: "#e8432f", grip: C.blanco, estilo: "ondas" }),
  "starvie-raptor-2026-plus": () => pala({ forma: "redonda", base: "#1a2b55", acento: "#2fbfe0", segundo: C.blanco, marco: "#1a2b55", grip: C.blanco, estilo: "marco" }),
  "starvie-black-titan-2027": () => pala({ forma: "lagrima", base: "#0b0c0e", acento: "#6c727c", segundo: "#c9a24a", marco: "#0b0c0e", grip: C.negro, carbono: true, estilo: "degradado" }),
  "babolat-pure-aero-2026": () => raqueta({ marco: "#6f7680", acento: C.amarillo, grip: C.negro }),
  "babolat-pure-aero-lite-2026": () => raqueta({ marco: C.amarillo, acento: "#16181c", grip: C.negro }),
  "wilson-blade-98-v9": () => raqueta({ marco: "#3d5a3f", acento: "#c7b37a", grip: C.negro }),
  "head-speed-mp-2024": () => raqueta({ marco: C.blanco, acento: "#16181c", grip: C.negro }),
  "babolat-evo-aero": () => raqueta({ marco: "#16181c", acento: "#ff5c8a", grip: C.negro }),
  "head-padel-pro": botePadel("#d7d9dc", "#e8432f"),
  "head-padel-pro-s": botePadel("#d7d9dc", "#1d4fbf"),
  "bullpadel-premium-pro": botePadel("#121316", "#e8432f"),
  "head-padel-pro-caja-24": () => { const g = new THREE.Group(); const et = etiquetaCaja({ fondo: "#d7d9dc", acento: "#e8432f" }); const lado = etiquetaCaja({ fondo: "#d7d9dc", acento: "#e8432f", bola: null, proporcion: 1.2 }); const arr = lienzo(800, 800, (c, w, h) => { c.fillStyle = "#c9a46b"; c.fillRect(0, 0, w, h); ruido(c, w, h, 20000, 0.1, false); c.fillStyle = "#a9864f"; c.fillRect(0, h / 2 - 25, w, 50); }); g.add(caja(2.6, 1.95, 1.9, { frente: et, lado, arriba: arr })); const b = bote({ color: "#d7d9dc", acento: "#e8432f" }); b.position.set(1.85, 0, 0.6); g.add(b); return g; },
  "wilson-us-open-4": boteTenis("#1b2a5c", "#e8432f"),
  "head-tour-4": boteTenis("#121316", C.amarillo),
  "dunlop-fort-all-court-4": boteTenis("#e8e9e6", "#1d4fbf"),
  "nox-at10-team-paletero": () => bolsa({ w: 3.4, h: 1.5, d: 1.25, r: 0.45, base: "#6b7079", acento: "#16181c" }),
  "nox-at10-competition-trolley": () => { const g = bolsa({ w: 3.6, h: 1.65, d: 1.3, r: 0.4, base: "#16181c", acento: "#c9a24a", correa: false }); for (const z of [-0.45, 0.45]) { const rueda = new THREE.Mesh(new THREE.CylinderGeometry(0.16, 0.16, 0.12, 24), mat(C.negro, { roughness: 0.5 })); rueda.rotation.x = Math.PI / 2; rueda.position.set(-1.55, 0.16, z); g.add(rueda); } const barra = new THREE.Mesh(new THREE.BoxGeometry(0.06, 0.06, 0.9), mat("#b9bdc4", { metalness: 1, roughness: 0.3 })); barra.position.set(1.85, 0.9, 0); g.add(barra); return g; },
  "nox-luxury-master-series": () => bolsa({ w: 3.4, h: 1.5, d: 1.25, r: 0.45, base: C.blanco, acento: "#16181c", claro: true }),
  "nox-pro-series-mochila": () => mochila({ base: "#16181c", acento: "#16181c" }),
  "wilson-pro-overgrip-3": tresRollos([C.blanco, C.blanco, C.blanco]),
  "tourna-grip-original-xl-30": () => { const g = new THREE.Group(); const et = etiquetaCaja({ fondo: "#1d4fbf", acento: "#5fa8ff", bola: null }); g.add(caja(2.0, 1.1, 1.3, { frente: et, lado: neutro("#1d4fbf"), arriba: neutro("#1d4fbf") })); [-0.55, 0.2, 0.95].forEach((x, i) => { const r = rollo({ color: "#5fa8ff" }); r.rotation.x = -Math.PI / 2; r.position.set(x - 0.2, 1.3, (i - 1) * 0.15); g.add(r); }); return g; },
  "bullpadel-gb1200-overgrip-3": tresRollos([C.blanco, "#16181c", C.amarillo]),
  "babolat-vs-original-3": tresRollos([C.blanco, C.blanco, C.blanco]),
  "babolat-syntec-pro": () => { const g = new THREE.Group(); const r = rollo({ rOut: 0.6, rIn: 0.24, alto: 0.4, color: "#16181c", rayas: "rgba(255,255,255,0.08)", perforado: true }); r.position.y = 0.62; g.add(r); const m = mango("#16181c", "#16181c", 1.4, 0.17); m.rotation.z = Math.PI / 2; m.position.set(1.3, 0.2, 0.5); g.add(m); return g; },
  "babolat-rpm-blast-12m": () => cuerda({ color: "#16181c", acento: "#16181c" }),
  "luxilon-alu-power-12m": () => cuerda({ color: "#b9bdc4", acento: "#b9bdc4" }),
  "babolat-custom-damp-2": () => { const g = new THREE.Group(); const a = antivibrador(C.amarillo, C.negro); a.position.set(-0.5, 0, 0); a.rotation.y = 0.3; const b = antivibrador(C.negro, C.amarillo); b.position.set(0.5, 0, 0.1); b.rotation.y = -0.2; g.add(a, b); return g; },
  "head-djokovic-dampener": () => { const g = new THREE.Group(); const a = antivibrador("#1d4fbf", C.blanco); a.position.set(-0.5, 0, 0); a.rotation.y = 0.3; const b = antivibrador(C.blanco, "#1d4fbf"); b.position.set(0.5, 0, 0.1); b.rotation.y = -0.2; g.add(a, b); return g; },
  "nike-swoosh-munequeras": () => { const g = new THREE.Group(); const a = munequera({ base: C.blanco, acento: C.negro }); a.position.set(-0.6, 0, 0); g.add(a); const b = munequera({ base: C.blanco, acento: C.negro }); b.rotation.x = Math.PI / 2; b.position.set(0.55, 0.56, 0.2); g.add(b); return g; },
  "nike-swoosh-cinta": () => { const g = new THREE.Group(); const a = munequera({ base: C.negro, acento: C.blanco, alto: 0.42, rIn: 0.98, rOut: 1.04 }); a.scale.set(1, 1, 0.82); g.add(a); return g; },
  "head-pro-player-gorra": () => gorra({ base: "#16181c", acento: C.blanco }),
  "nike-everyday-cushioned-3": () => calcetines([[C.blanco, C.blanco], [C.blanco, C.blanco], [C.blanco, C.blanco]]),
  "babolat-toalla-medium": () => toalla({ base: C.blanco, acento: "#16181c" }),
};
const TIPOS = Object.fromEntries(Object.keys(MODELOS).map((id) => [id,
  /^(bullpadel-(vertex|hack|neuron)|nox-at10-genius|adidas-metalbone|kombat|starvie)/.test(id) ? "pala"
  : /^(babolat-(pure|evo)|wilson-blade|head-speed)/.test(id) ? "raqueta"
  : id === "nike-everyday-cushioned-3" ? "plano"
  : /^(head-padel-pro(-s)?|bullpadel-premium-pro|wilson-us-open-4|head-tour-4|dunlop-fort-all-court-4)$/.test(id) ? "bote" : "objeto"]));

// Vistas: [elevación, acimut] de la cámara (grados) y zoom. La B es una segunda foto.
const VISTAS_PALA = { a: { el: 8, az: -18, rot: [0, 0, 0] }, b: { el: 22, az: 52, rot: [0, 0, 0] } };
const VISTAS = {
  pala: VISTAS_PALA,
  raqueta: { a: { el: 8, az: -16 }, b: { el: 25, az: 55 } },
  plano: { a: { el: 64, az: 0 }, b: { el: 42, az: 24 } },
  objeto: { a: { el: 20, az: -28 }, b: { el: 32, az: 38 } },
  bote: { a: { el: 14, az: -20 }, b: { el: 50, az: 30 } },
};
const TIPO = (id) => TIPOS[id] ?? "objeto";

let actual = null;
window.listo = (async () => { await document.fonts.load("800 100px Archivo"); return true; })();
window.ids = Object.keys(MODELOS);
window.pintar = async (id, vista = "a") => {
  await window.listo;
  if (actual) { scene.remove(actual); }
  const obj = MODELOS[id]();
  const tipo = TIPO(id);
  const v = VISTAS[tipo][vista];
  if (tipo === "pala" || tipo === "raqueta") {
    // en pie, apoyada en la base del mango
    obj.position.y = 0;
  }
  const raiz = new THREE.Group(); raiz.add(obj);
  scene.add(raiz); actual = raiz;
  raiz.updateMatrixWorld(true);
  const box = new THREE.Box3().setFromObject(raiz);
  raiz.position.y -= box.min.y;
  box.setFromObject(raiz);
  const centro = box.getCenter(new THREE.Vector3());
  const esfera = box.getBoundingSphere(new THREE.Sphere());
  const el = THREE.MathUtils.degToRad(v.el), az = THREE.MathUtils.degToRad(v.az);
  const dir = new THREE.Vector3(Math.sin(az) * Math.cos(el), Math.sin(el), Math.cos(az) * Math.cos(el));
  const dist = (esfera.radius / Math.sin(THREE.MathUtils.degToRad(camera.fov / 2))) * 0.92 / (v.zoom ?? 1);
  camera.position.copy(centro).addScaledVector(dir, dist);
  camera.lookAt(centro);
  camera.updateProjectionMatrix();
  const R = esfera.radius * 3;
  key.position.copy(centro).add(new THREE.Vector3(-0.6 * R, 1.4 * R, 0.9 * R).applyAxisAngle(new THREE.Vector3(0, 1, 0), az));
  key.target.position.copy(centro);
  const sc = key.shadow.camera; sc.left = sc.bottom = -esfera.radius * 1.6; sc.right = sc.top = esfera.radius * 1.6; sc.near = 0.1; sc.far = R * 4; sc.updateProjectionMatrix();
  rim.position.copy(centro).add(new THREE.Vector3(0.8 * R, 0.6 * R, -1.2 * R).applyAxisAngle(new THREE.Vector3(0, 1, 0), az));
  fill.position.copy(centro).add(new THREE.Vector3(1.0 * R, 0.3 * R, 0.6 * R).applyAxisAngle(new THREE.Vector3(0, 1, 0), az));
  renderer.render(scene, camera);
  return renderer.domElement.toDataURL("image/png");
};
