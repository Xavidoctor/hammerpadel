/**
 * Modelos 3D del resto del catálogo (pelotas, paleteros, accesorios), a escala real en metros.
 * Misma idea que modelos3d.js: orientativos, sin logotipos, textos ni diseños de marca.
 * El textil (calcetines, toalla, muñequeras, cinta, gorra) se queda con foto: en 3D
 * generado queda peor que el render y no aporta al girarlo.
 */
import * as THREE from "three";
import { RoundedBoxGeometry } from "three/addons/geometries/RoundedBoxGeometry.js";
import { mergeGeometries } from "three/addons/utils/BufferGeometryUtils.js";
import { barrido, empunadura, lerp, lienzo, malla, mapaNormales, mat, perfilRedondeado, ruidoPeriodico, texturaCinta } from "./modelos3d.js";

const rnd = (() => { let s = 23; return () => ((s = (s * 16807) % 2147483647) / 2147483647); })();
const B = "#f1f2ee", N = "#16181c";
const BOLA_PADEL = "#d8ef2b", BOLA_TENIS = "#d4ec2a";

// ----------------------------------------------------------------- pelota (fieltro con costura)
let normalFieltro = null;
const fieltro = () => {
  if (normalFieltro) return normalFieltro;
  const n1 = ruidoPeriodico(96, 4), n2 = ruidoPeriodico(24, 8);
  normalFieltro = mapaNormales(256, (u, v) => 0.7 * n1(u, v) + 0.3 * n2(u, v), 2.4);
  normalFieltro.repeat.set(6, 3);
  return normalFieltro;
};
const texPelota = new Map();
function texturaPelota(color) {
  if (texPelota.has(color)) return texPelota.get(color);
  const t = lienzo(1024, 512, (g, w, h) => {
    g.fillStyle = color; g.fillRect(0, 0, w, h);
    for (let i = 0; i < 30000; i++) { g.fillStyle = `rgba(${rnd() > 0.5 ? "255,255,255" : "0,0,0"},${0.06 * rnd()})`; g.fillRect(rnd() * w, rnd() * h, 1 + rnd() * 2, 1 + rnd() * 2); }
    // costura de goma: curva clásica de la pelota de tenis proyectada en la esfera
    const a = 0.7, b = 0.3, c2 = 2 * Math.sqrt(a * b);
    const curva = [];
    for (let i = 0; i <= 2000; i++) {
      const t = (i / 2000) * Math.PI * 2;
      let x = a * Math.cos(t) + b * Math.cos(3 * t), y = a * Math.sin(t) - b * Math.sin(3 * t), z = c2 * Math.sin(2 * t);
      const L = Math.hypot(x, y, z); x /= L; y /= L; z /= L;
      const th = Math.acos(y); let ph = Math.atan2(z, -x); if (ph < 0) ph += Math.PI * 2;
      curva.push([(ph / (Math.PI * 2)) * w, (th / Math.PI) * h]);
    }
    for (const [ancho, c] of [[16, "rgba(0,0,0,0.25)"], [11, "#eef0e6"]]) {
      g.strokeStyle = c; g.lineWidth = ancho; g.lineCap = "round";
      for (let i = 1; i < curva.length; i++) {
        const p = curva[i - 1], q = curva[i];
        if (Math.abs(p[0] - q[0]) > w / 2) continue;
        // más gruesa cerca de los polos, donde la proyección se estira
        g.lineWidth = ancho / Math.max(0.35, Math.sin((q[1] / h) * Math.PI));
        g.beginPath(); g.moveTo(...p); g.lineTo(...q); g.stroke();
      }
    }
  }, { jpeg: true });
  texPelota.set(color, t);
  return t;
}
export function pelota(color = BOLA_PADEL, r = 0.0328) {
  const m = mat("#ffffff", { map: texturaPelota(color), normalMap: fieltro(), normalScale: new THREE.Vector2(0.8, 0.8), roughness: 1, sheen: 1, sheenRoughness: 0.55, sheenColor: new THREE.Color(color) });
  m.name = "fieltro";
  const p = malla(new THREE.SphereGeometry(r, 64, 40), m, "pelota");
  p.rotation.set(rnd() * 6, rnd() * 6, rnd() * 6);
  return p;
}

// ----------------------------------------------------------------- bote presurizado
/** Etiqueta del bote: franjas y una gran onda, sin textos. */
function etiquetaBote(color, acento, claro) {
  return lienzo(1024, 512, (g, w, h) => {
    const gr = g.createLinearGradient(0, 0, 0, h);
    gr.addColorStop(0, color); gr.addColorStop(1, claro ? "#c9ccd0" : "#050608");
    g.fillStyle = gr; g.fillRect(0, 0, w, h);
    // cepillado del aluminio
    for (let y = 0; y < h; y += 2) { g.fillStyle = `rgba(255,255,255,${0.03 * rnd()})`; g.fillRect(0, y, w, 1); }
    g.fillStyle = acento; g.fillRect(0, h * 0.05, w, h * 0.035); g.fillRect(0, h * 0.91, w, h * 0.035);
    for (const cx of [0.25, 0.75]) {
      g.save(); g.translate(w * cx, h * 0.5);
      g.fillStyle = acento;
      g.beginPath(); g.moveTo(-w * 0.2, h * 0.28); g.bezierCurveTo(-w * 0.05, h * 0.1, w * 0.02, -h * 0.25, w * 0.2, -h * 0.3);
      g.lineTo(w * 0.2, -h * 0.18); g.bezierCurveTo(w * 0.04, -h * 0.12, -w * 0.04, h * 0.18, -w * 0.2, h * 0.38); g.fill();
      g.strokeStyle = claro ? "rgba(0,0,0,0.35)" : "rgba(255,255,255,0.55)"; g.lineWidth = 4;
      g.beginPath(); g.moveTo(-w * 0.2, h * 0.2); g.bezierCurveTo(-w * 0.05, h * 0.02, w * 0.02, -h * 0.32, w * 0.2, -h * 0.38); g.stroke();
      g.restore();
    }
  }, { jpeg: true });
}
export function bote({ n = 3, color = "#d7d9dc", acento = "#e8432f", bola = BOLA_PADEL } = {}) {
  const grupo = new THREE.Group(); grupo.name = "bote";
  const R = 0.0372, H = n * 0.0662 + 0.014;
  const claro = new THREE.Color(color).getHSL({ h: 0, s: 0, l: 0 }).l > 0.6;
  const mLata = mat("#ffffff", { map: etiquetaBote(color, acento, claro), metalness: 0.55, roughness: 0.32, clearcoat: 1, clearcoatRoughness: 0.1 }); mLata.name = "lata";
  const lata = malla(new THREE.CylinderGeometry(R, R, H, 96, 1, true), mLata, "lata");
  lata.position.y = H / 2 + 0.004;
  const mMetal = mat("#c3c7cd", { metalness: 1, roughness: 0.22 }); mMetal.name = "aluminio";
  const fondo = malla(new THREE.LatheGeometry([[0, 0.004], [R * 0.82, 0.006], [R * 0.9, 0.0], [R * 0.98, 0.0], [R, 0.004]].map(([x, y]) => new THREE.Vector2(x, y)), 72), mMetal, "fondo");
  const reborde = malla(new THREE.TorusGeometry(R + 0.0006, 0.0022, 16, 96), mMetal, "reborde");
  reborde.rotation.x = Math.PI / 2; reborde.position.y = H + 0.004;
  const mTapa = mat("#ffffff", { transparent: true, opacity: 0.3, roughness: 0.08, clearcoat: 1, metalness: 0 }); mTapa.name = "tapa";
  const perfilTapa = [[0, 0.03], [R * 0.7, 0.0295], [R + 0.0025, 0.026], [R + 0.004, 0.02], [R + 0.004, 0.0], [R + 0.0025, 0.0]];
  const tapa = malla(new THREE.LatheGeometry(perfilTapa.map(([x, y]) => new THREE.Vector2(x, y)), 72), mTapa, "tapa");
  tapa.position.y = H - 0.004;
  const lengueta = malla(new RoundedBoxGeometry(0.012, 0.003, 0.016, 2, 0.001), mTapa, "lengueta");
  lengueta.position.set(0, H + 0.012, R + 0.01);
  grupo.add(lata, fondo, reborde, tapa, lengueta);
  const arriba = pelota(bola); arriba.position.y = H - 0.026; grupo.add(arriba);
  return grupo;
}
const conPelota = (obj, bola, x = 0.075, z = 0.03) => { const g = new THREE.Group(); g.add(obj); const p = pelota(bola); p.position.set(x, 0.0328, z); g.add(p); return g; };

/** Caja de cartón con botes: caras impresas sin textos. */
function cajaBotes({ color, acento }) {
  const w = 0.31, h = 0.235, d = 0.235;
  const cara = (vertical) => lienzo(512, 512, (g, W, Hh) => {
    g.fillStyle = color; g.fillRect(0, 0, W, Hh);
    g.fillStyle = acento; g.beginPath(); g.moveTo(0, Hh * 0.72); g.lineTo(W, Hh * 0.45); g.lineTo(W, Hh * 0.56); g.lineTo(0, Hh * 0.83); g.fill();
    if (!vertical) {
      g.fillStyle = BOLA_PADEL;
      for (let i = 0; i < 3; i++) { g.beginPath(); g.arc(W * (0.25 + i * 0.25), Hh * 0.3, Hh * 0.08, 0, Math.PI * 2); g.fill(); }
    }
    g.strokeStyle = "rgba(0,0,0,0.12)"; g.lineWidth = 6; g.strokeRect(3, 3, W - 6, Hh - 6);
  }, { jpeg: true });
  const carton = mat("#c9a46b", { roughness: 0.85 });
  const frente = mat("#ffffff", { map: cara(false), roughness: 0.7 }), lado = mat("#ffffff", { map: cara(true), roughness: 0.7 });
  const caja = malla(new RoundedBoxGeometry(w, h, d, 3, 0.004), [lado, lado, carton, carton, frente, frente], "caja");
  caja.position.y = h / 2;
  const cinta = malla(new THREE.BoxGeometry(w + 0.002, 0.0006, 0.05), mat("#d8c49a", { roughness: 0.4, clearcoat: 0.6 }), "precinto");
  cinta.position.y = h + 0.0003;
  const g = new THREE.Group(); g.add(caja, cinta);
  const b = bote({ color, acento }); b.position.set(w / 2 + 0.06, 0, d / 2 - 0.02); g.add(b);
  return g;
}

// ----------------------------------------------------------------- paleteros y mochila
let normalRipstop = null;
const ripstop = () => {
  if (normalRipstop) return normalRipstop;
  const n = ruidoPeriodico(64, 2);
  normalRipstop = mapaNormales(256, (u, v) => {
    const fx = (u * 16) % 1, fy = (v * 16) % 1;
    const rejilla = Math.max(Math.exp(-((fx - 0.5) ** 2) * 900), Math.exp(-((fy - 0.5) ** 2) * 900));
    const trama = 0.25 * Math.sin(u * Math.PI * 2 * 64) * Math.sin(v * Math.PI * 2 * 64);
    return 0.5 * rejilla + trama * 0.3 + 0.2 * n(u, v);
  }, 2);
  normalRipstop.repeat.set(8, 8);
  return normalRipstop;
};
const tela = (color, o = {}) => mat(color, { normalMap: ripstop(), normalScale: new THREE.Vector2(0.25, 0.25), roughness: 0.9, specularIntensity: 0.35, sheen: 0.2, sheenRoughness: 0.6, sheenColor: new THREE.Color(color).lerp(new THREE.Color("#ffffff"), 0.12), ...o });

/** Frontal con un panel en diagonal (sin logotipos). */
function frontalBolsa(base, acento, segundo) {
  return lienzo(1024, 512, (g, w, h) => {
    g.fillStyle = base; g.fillRect(0, 0, w, h);
    g.fillStyle = acento; g.beginPath(); g.moveTo(w * 0.58, h); g.lineTo(w * 0.8, 0); g.lineTo(w * 0.95, 0); g.lineTo(w * 0.73, h); g.fill();
    g.strokeStyle = segundo; g.lineWidth = 8; g.beginPath(); g.moveTo(w * 0.52, h); g.lineTo(w * 0.74, 0); g.stroke();
    g.strokeStyle = "rgba(0,0,0,0.25)"; g.lineWidth = 3; g.setLineDash([10, 8]); g.strokeRect(14, 14, w - 28, h - 28);
  }, { jpeg: true });
}
function cremallera(largo, color = "#0b0c0e") {
  const t = lienzo(256, 32, (g, w, h) => {
    g.fillStyle = color; g.fillRect(0, 0, w, h);
    g.fillStyle = "#3a3d44"; for (let x = 0; x < w; x += 8) { g.fillRect(x, h * 0.3, 5, h * 0.18); g.fillRect(x + 4, h * 0.52, 5, h * 0.18); }
  });
  t.wrapS = THREE.RepeatWrapping; t.repeat.set(largo / 0.02, 1);
  return mat("#ffffff", { map: t, roughness: 0.45 });
}
function tirador(acento) {
  const g = new THREE.Group();
  const cuerpo = malla(new RoundedBoxGeometry(0.014, 0.006, 0.022, 2, 0.002), mat("#a9adb4", { metalness: 1, roughness: 0.25 }), "cursor");
  const tira = malla(new RoundedBoxGeometry(0.012, 0.003, 0.05, 2, 0.0012), mat(acento, { roughness: 0.6 }), "tirador");
  tira.position.set(0, -0.001, 0.034);
  g.add(cuerpo, tira);
  return g;
}
function asa(x0, x1, alto, z, color = N) {
  const curva = new THREE.CatmullRomCurve3([[x0, 0, z], [x0 + (x1 - x0) * 0.15, alto * 0.85, z], [(x0 + x1) / 2, alto, z], [x1 - (x1 - x0) * 0.15, alto * 0.85, z], [x1, 0, z]].map((p) => new THREE.Vector3(...p)));
  return malla(new THREE.TubeGeometry(curva, 60, 0.0075, 12), mat(color, { roughness: 0.7, normalMap: ripstop() }), "asa");
}
/** Correa plana barrida a lo largo de una curva en el plano XY (luego se coloca en z). */
function correa(puntos, z, color = N, ancho = 0.038) {
  const curva = new THREE.CatmullRomCurve3(puntos.map(([x, y]) => new THREE.Vector3(x, y, 0)));
  const pts = curva.getSpacedPoints(80).map((v) => [v.x, v.y]);
  const geo = barrido(pts, false, () => perfilRedondeado(0.004, ancho, 0.0015, 2));
  geo.translate(0, 0, z);
  return malla(geo, mat(color, { roughness: 0.75, normalMap: ripstop() }), "correa");
}

export function paletero({ base = "#6b7079", acento = N, segundo = B, trolley = false, ruedas = false } = {}) {
  const g = new THREE.Group(); g.name = "paletero";
  const L = 0.62, H = 0.31, D = 0.3, r = 0.1;
  const mBase = tela(base), mFrente = tela("#ffffff", { map: frontalBolsa(base, acento, segundo), sheenColor: new THREE.Color(base) }), mLado = tela(acento === base ? N : acento);
  const cuerpo = malla(new RoundedBoxGeometry(L, H, D, 8, r), [mLado, mLado, mBase, mBase, mFrente, mFrente], "cuerpo");
  cuerpo.position.y = H / 2 + 0.008;
  g.add(cuerpo);
  // cremallera en U por la parte alta y dos cursores
  const cr = malla(new RoundedBoxGeometry(L - 2 * r + 0.06, 0.004, 0.016, 2, 0.0015), cremallera(L), "cremallera");
  cr.position.set(0, H + 0.008, D * 0.18); g.add(cr);
  for (const x of [-0.08, 0.1]) { const t = tirador(acento === base ? "#d7ff1e" : acento); t.position.set(x, H + 0.012, D * 0.18); t.rotation.x = -0.25; g.add(t); }
  // bolsillo frontal con su cremallera
  const bolsillo = malla(new RoundedBoxGeometry(L * 0.56, H * 0.52, 0.03, 4, 0.012), tela(base), "bolsillo");
  bolsillo.position.set(-L * 0.08, H * 0.48, D / 2 + 0.005); g.add(bolsillo);
  const crB = malla(new THREE.BoxGeometry(L * 0.5, 0.008, 0.003), cremallera(L * 0.5), "cremallera-bolsillo");
  crB.position.set(-L * 0.08, H * 0.69, D / 2 + 0.021); g.add(crB);
  // asas de mano y correa de hombro
  for (const z of [-0.07, 0.07]) { const a = asa(-0.11, 0.11, 0.09, z); a.position.y = H + 0.004; g.add(a); }
  const funda = malla(new RoundedBoxGeometry(0.1, 0.028, 0.18, 3, 0.012), mat(N, { roughness: 0.6 }), "agarre");
  funda.position.set(0, H + 0.094, 0); g.add(funda);
  g.add(correa([[-L / 2 + 0.01, H * 0.6], [-L * 0.36, H + 0.12], [0, H + 0.2], [L * 0.36, H + 0.12], [L / 2 - 0.01, H * 0.6]], -D / 2 + 0.06));
  const hombrera = malla(new RoundedBoxGeometry(0.16, 0.02, 0.06, 3, 0.008), tela(N), "hombrera");
  hombrera.position.set(0, H + 0.2, -D / 2 + 0.06); g.add(hombrera);
  for (const x of [-L / 2, L / 2]) {
    const anilla = malla(new THREE.TorusGeometry(0.014, 0.0025, 10, 32), mat("#a9adb4", { metalness: 1, roughness: 0.25 }), "anilla");
    anilla.position.set(x * 0.985, H * 0.6, -D / 2 + 0.06); anilla.rotation.y = Math.PI / 2; g.add(anilla);
  }
  // pies
  for (const x of [-L * 0.38, L * 0.38]) for (const z of [-D * 0.32, D * 0.32]) {
    const pie = malla(new THREE.CylinderGeometry(0.012, 0.014, 0.008, 20), mat("#0b0c0e", { roughness: 0.5 }), "pie");
    pie.position.set(x, 0.004, z); g.add(pie);
  }
  if (trolley || ruedas) {
    for (const z of [-D * 0.36, D * 0.36]) {
      const rueda = new THREE.Group();
      const goma = malla(new THREE.TorusGeometry(0.026, 0.011, 16, 40), mat("#0b0c0e", { roughness: 0.6 }), "rueda");
      const buje = malla(new THREE.CylinderGeometry(0.02, 0.02, 0.02, 32), mat("#5b6270", { metalness: 0.6, roughness: 0.35 }), "buje");
      buje.rotation.x = Math.PI / 2;
      rueda.add(goma, buje); rueda.position.set(-L / 2 + 0.03, 0.037, z);
      g.add(rueda);
    }
    // asa telescópica en el extremo de las ruedas
    const tubo = mat("#b9bdc4", { metalness: 1, roughness: 0.28 });
    for (const z of [-0.07, 0.07]) {
      const barra = malla(new THREE.CylinderGeometry(0.007, 0.007, 0.22, 16), tubo, "barra");
      barra.position.set(-L / 2 - 0.012, H * 0.5 + 0.11, z); g.add(barra);
    }
    const mango = malla(new RoundedBoxGeometry(0.03, 0.024, 0.17, 3, 0.01), mat(N, { roughness: 0.55 }), "asa-trolley");
    mango.position.set(-L / 2 - 0.012, H * 0.5 + 0.225, 0); g.add(mango);
  }
  return g;
}

export function mochila({ base = N, acento = N, segundo = "#5b6270" } = {}) {
  const g = new THREE.Group(); g.name = "mochila";
  const W = 0.32, H = 0.5, D = 0.2;
  const mBase = tela(base), mFrente = tela("#ffffff", { map: frontalBolsa(base, acento === base ? "#2a2d33" : acento, segundo), sheenColor: new THREE.Color(base) });
  const cuerpo = malla(new RoundedBoxGeometry(W, H, D, 8, 0.07), [mBase, mBase, mBase, mBase, mFrente, mBase], "cuerpo");
  cuerpo.position.y = H / 2 + 0.004; g.add(cuerpo);
  const bolsillo = malla(new RoundedBoxGeometry(W * 0.78, H * 0.42, 0.05, 5, 0.02), tela(base), "bolsillo");
  bolsillo.position.set(0, H * 0.3, D / 2 + 0.01); g.add(bolsillo);
  const crB = malla(new THREE.BoxGeometry(W * 0.66, 0.008, 0.003), cremallera(W), "cremallera-bolsillo");
  crB.position.set(0, H * 0.49, D / 2 + 0.036); g.add(crB);
  const t = tirador("#5b6270"); t.position.set(W * 0.22, H * 0.49, D / 2 + 0.04); t.rotation.set(Math.PI / 2, 0, 0); g.add(t);
  // compartimento lateral para la pala (cremallera en arco)
  const arco = new THREE.CatmullRomCurve3([[-W / 2 - 0.002, H * 0.15, -D * 0.2], [-W / 2 - 0.003, H * 0.85, -D * 0.05], [-W / 2 - 0.002, H * 0.15, D * 0.15]].map((p) => new THREE.Vector3(...p)));
  g.add(malla(new THREE.TubeGeometry(arco, 40, 0.004, 8), cremallera(1), "cremallera-lateral"));
  // asa superior y tirantes
  const a = asa(-0.05, 0.05, 0.05, -D * 0.2); a.position.y = H + 0.002; g.add(a);
  for (const x of [-0.08, 0.08]) {
    const pts = [[H * 0.95, 0], [H * 0.75, -0.035], [H * 0.4, -0.04], [H * 0.12, -0.02], [H * 0.05, 0]];
    const curva = new THREE.CatmullRomCurve3(pts.map(([y, z]) => new THREE.Vector3(0, y, z)));
    const ptsXY = curva.getSpacedPoints(60).map((v) => [v.z, v.y]);
    const geo = barrido(ptsXY, false, () => perfilRedondeado(0.016, 0.06, 0.007, 3));
    geo.rotateY(-Math.PI / 2); geo.translate(x, 0, -D / 2);
    g.add(malla(geo, tela(N), "tirante"));
  }
  return g;
}

// ----------------------------------------------------------------- overgrips y grips
function caraRollo(color, perforado) {
  return lienzo(512, 512, (g, w, h) => {
    g.fillStyle = color; g.fillRect(0, 0, w, h);
    const oscuro = new THREE.Color(color).getHSL({ h: 0, s: 0, l: 0 }).l < 0.3;
    g.strokeStyle = oscuro ? "rgba(255,255,255,0.12)" : "rgba(0,0,0,0.14)"; g.lineWidth = 2;
    // vueltas de la cinta en espiral
    g.beginPath();
    for (let a = 0; a < Math.PI * 2 * 26; a += 0.05) { const r = w * 0.14 + (a / (Math.PI * 2)) * (w * 0.355 / 26); g.lineTo(w / 2 + Math.cos(a) * r, h / 2 + Math.sin(a) * r); }
    g.stroke();
    if (perforado) { g.fillStyle = "rgba(0,0,0,0.3)"; for (let i = 0; i < 900; i++) { const a = rnd() * 6.28, r = w * (0.15 + rnd() * 0.34); g.fillRect(w / 2 + Math.cos(a) * r, h / 2 + Math.sin(a) * r, 2, 2); } }
  });
}
export function rollo(color = B, { rOut = 0.021, rIn = 0.0062, ancho = 0.027, perforado = false, film = true } = {}) {
  const g = new THREE.Group(); g.name = "rollo";
  const s = new THREE.Shape(); s.absarc(0, 0, rOut, 0, Math.PI * 2);
  const h = new THREE.Path(); h.absarc(0, 0, rIn, 0, Math.PI * 2, true); s.holes.push(h);
  const geo = new THREE.ExtrudeGeometry(s, { depth: ancho, bevelEnabled: true, bevelThickness: 0.0012, bevelSize: 0.0008, bevelSegments: 3, curveSegments: 72 });
  geo.translate(0, 0, -ancho / 2);
  const cara = caraRollo(color, perforado); cara.repeat.set(1 / (2 * rOut), 1 / (2 * rOut)); cara.offset.set(0.5, 0.5);
  const lado = texturaCinta(color, perforado); lado.repeat.set(8, 1);
  const m = malla(geo, [mat("#ffffff", { map: cara, roughness: 0.85, sheen: 0.4 }), mat("#ffffff", { map: lado, roughness: 0.85, sheen: 0.4 })], "cinta");
  g.add(m);
  const nucleo = malla(new THREE.CylinderGeometry(rIn, rIn, ancho, 32, 1, true), mat("#8a8f98", { roughness: 0.6, side: THREE.DoubleSide }), "nucleo");
  nucleo.rotation.x = Math.PI / 2; g.add(nucleo);
  if (film) {
    const pel = malla(new THREE.CylinderGeometry(rOut + 0.0015, rOut + 0.0015, ancho + 0.002, 72, 1, true), mat("#ffffff", { transparent: true, opacity: 0.22, roughness: 0.06, clearcoat: 1, side: THREE.DoubleSide }), "film");
    pel.rotation.x = Math.PI / 2; g.add(pel);
  }
  return g;
}
function tresRollos(colores, o = {}) {
  const g = new THREE.Group();
  colores.forEach((c, i) => { const r = rollo(c, o); r.position.set((i - 1) * 0.034, 0.0215, (i % 2) * 0.004); r.rotation.y = (i - 1) * 0.08; g.add(r); });
  return g;
}
const secOct = (th) => {
  const k = Math.PI / 4, a = ((th % k) + k) % k - k / 2;
  const r = lerp(Math.cos(Math.PI / 8) / Math.cos(a), 1, 0.25);
  return [0.0137 * r * Math.cos(th), 0.0157 * r * Math.sin(th)];
};
function gripConMango(color) {
  const g = new THREE.Group();
  const mango = new THREE.Group();
  const madera = malla(new THREE.CylinderGeometry(0.0138, 0.0138, 0.2, 8), mat("#3a3d44", { roughness: 0.5 }), "mango");
  madera.position.y = 0.1;
  const grip = malla(empunadura(secOct, 0.2, 0.09, { paso: 0.026, grosor: 0.0018 }), mat("#ffffff", { map: texturaCinta(color, true), roughness: 0.8 }), "grip");
  const tapon = malla(new THREE.CylinderGeometry(0.0165, 0.016, 0.012, 8), mat("#16181c", { roughness: 0.4 }), "tapon");
  tapon.position.y = 0.006;
  mango.add(madera, grip, tapon);
  mango.rotation.z = -Math.PI / 2; mango.position.set(-0.08, 0.017, 0.035);
  const r = rollo(color, { rOut: 0.028, rIn: 0.008, ancho: 0.03, perforado: true });
  r.position.set(0.075, 0.029, -0.02); r.rotation.y = 0.4;
  g.add(mango, r);
  return g;
}
function cajaGrips({ color, acento }) {
  const g = new THREE.Group();
  const w = 0.16, h = 0.075, d = 0.11;
  const cara = lienzo(512, 256, (c, W, H) => {
    c.fillStyle = color; c.fillRect(0, 0, W, H);
    c.fillStyle = acento; c.fillRect(0, H * 0.72, W, H * 0.1);
    c.strokeStyle = "rgba(255,255,255,0.4)"; c.lineWidth = 3;
    for (let i = 0; i < 4; i++) { c.beginPath(); c.arc(W * (0.2 + i * 0.2), H * 0.38, H * 0.16, 0, Math.PI * 2); c.stroke(); }
  }, { jpeg: true });
  const m = mat("#ffffff", { map: cara, roughness: 0.6 }), liso = mat(color, { roughness: 0.6 });
  const caja = malla(new THREE.BoxGeometry(w, h, d), [liso, liso, liso, liso, m, m], "caja");
  caja.position.y = h / 2; g.add(caja);
  // rollos asomando por arriba (caja abierta)
  for (let i = 0; i < 4; i++) { const r = rollo(acento, { film: false }); r.position.set(-w * 0.36 + i * 0.036, h + 0.008, 0); g.add(r); }
  const suelto = rollo(acento); suelto.position.set(w / 2 + 0.03, 0.0215, d * 0.3); suelto.rotation.y = 0.5; g.add(suelto);
  return g;
}

// ----------------------------------------------------------------- cuerda (set de 12 m)
function cuerda(color, acento) {
  const g = new THREE.Group();
  const geos = [];
  for (let i = 0; i < 22; i++) {
    const R = 0.082 + (rnd() - 0.5) * 0.006, pts = [];
    const fase = rnd() * 6.28;
    for (let k = 0; k <= 120; k++) {
      const a = (k / 120) * Math.PI * 2;
      pts.push(new THREE.Vector3(Math.cos(a) * (R + 0.002 * Math.sin(3 * a + fase)), 0.0012 + i * 0.0011 + 0.0012 * Math.sin(2 * a + fase), Math.sin(a) * (R + 0.002 * Math.sin(3 * a + fase))));
    }
    geos.push(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts, true), 160, 0.00065, 5, true));
  }
  g.add(malla(mergeGeometries(geos), mat(color, { roughness: 0.32, clearcoat: 0.7, metalness: color === "#b9bdc4" ? 0.6 : 0.05 }), "cuerda"));
  // dos bridas de papel que sujetan el rollo
  for (const a of [0, Math.PI]) {
    const brida = malla(new RoundedBoxGeometry(0.014, 0.034, 0.02, 2, 0.003), mat(acento, { roughness: 0.6 }), "brida");
    brida.position.set(Math.cos(a) * 0.082, 0.013, Math.sin(a) * 0.082);
    g.add(brida);
  }
  return g;
}

// ----------------------------------------------------------------- antivibrador
function antivibrador(color, acento) {
  const g = new THREE.Group();
  const perfil = [[0, 0], [0.0095, 0], [0.0115, 0.0015], [0.0115, 0.0042], [0.0095, 0.006], [0.0045, 0.0068], [0, 0.0068]];
  const cuerpo = malla(new THREE.LatheGeometry(perfil.map(([x, y]) => new THREE.Vector2(x, y)), 64), mat(color, { roughness: 0.55, clearcoat: 0.4, sheen: 0.3 }), "silicona");
  g.add(cuerpo);
  // ranura por debajo donde entran las cuerdas
  const ranura = malla(new THREE.BoxGeometry(0.019, 0.0012, 0.0024), mat("#050506", { roughness: 0.8 }), "ranura");
  ranura.position.y = 0.0004; g.add(ranura);
  const anillo = malla(new THREE.TorusGeometry(0.0072, 0.0009, 10, 48), mat(acento, { roughness: 0.5 }), "detalle");
  anillo.rotation.x = Math.PI / 2; anillo.position.y = 0.0066; g.add(anillo);
  return g;
}
const par = (a, b) => { const g = new THREE.Group(); a.position.x = -0.016; b.position.set(0.016, b.position.y, 0.004); b.rotation.y = 0.6; g.add(a, b); return g; };

export const MODELOS_3D_ACCESORIOS = {
  "head-padel-pro": () => conPelota(bote({ color: "#d7d9dc", acento: "#e8432f" }), BOLA_PADEL),
  "head-padel-pro-s": () => conPelota(bote({ color: "#d7d9dc", acento: "#1d4fbf" }), BOLA_PADEL),
  "bullpadel-premium-pro": () => conPelota(bote({ color: "#17191d", acento: "#e8432f" }), BOLA_PADEL),
  "head-padel-pro-caja-24": () => cajaBotes({ color: "#e8e9e6", acento: "#e8432f" }),
  "wilson-us-open-4": () => conPelota(bote({ n: 4, color: "#1b2a5c", acento: "#e8432f", bola: BOLA_TENIS }), BOLA_TENIS),
  "head-tour-4": () => conPelota(bote({ n: 4, color: "#17191d", acento: "#d7ff1e", bola: BOLA_TENIS }), BOLA_TENIS),
  "dunlop-fort-all-court-4": () => conPelota(bote({ n: 4, color: "#e8e9e6", acento: "#1d4fbf", bola: BOLA_TENIS }), BOLA_TENIS),
  "nox-at10-team-paletero": () => paletero({ base: "#6b7079", acento: N, segundo: B }),
  "nox-at10-competition-trolley": () => paletero({ base: N, acento: "#c9a24a", segundo: "#c9a24a", trolley: true }),
  "nox-luxury-master-series": () => paletero({ base: "#eceeea", acento: N, segundo: "#8e959e" }),
  "nox-pro-series-mochila": () => mochila({ base: N, acento: N, segundo: "#5b6270" }),
  "wilson-pro-overgrip-3": () => tresRollos([B, B, B]),
  "tourna-grip-original-xl-30": () => cajaGrips({ color: "#1d4fbf", acento: "#5fa8ff" }),
  "bullpadel-gb1200-overgrip-3": () => tresRollos([B, N, "#d7ff1e"]),
  "babolat-vs-original-3": () => tresRollos([B, B, B], { perforado: false }),
  "babolat-syntec-pro": () => gripConMango(N),
  "babolat-rpm-blast-12m": () => cuerda("#26292e", "#16181c"),
  "luxilon-alu-power-12m": () => cuerda("#b9bdc4", "#8e959e"),
  "babolat-custom-damp-2": () => par(antivibrador("#d7ff1e", N), antivibrador(N, "#d7ff1e")),
  "head-djokovic-dampener": () => par(antivibrador("#1d4fbf", B), antivibrador(B, "#1d4fbf")),
};
