/**
 * Modelos 3D de la tienda (pala de pádel y raqueta de tenis), a escala real en metros.
 * Los exporta a GLB scripts/tienda/exportar3d.mjs; la web solo carga los .glb.
 *
 * Son modelos ORIENTATIVOS de artículos de otras marcas: forma y colores genéricos,
 * sin logotipos, textos ni diseños copiados. Se sustituyen por los modelos oficiales
 * si el proveedor los cede (basta con cambiar "modelo3d" en el catálogo).
 *
 * Ejes: Y a lo largo del artículo (mango abajo, en y < 0), cara de golpeo hacia +Z.
 */
import * as THREE from "three";
import { mergeGeometries } from "three/addons/utils/BufferGeometryUtils.js";

// ----------------------------------------------------------------- utilidades
const rnd = (() => { let s = 11; return () => ((s = (s * 16807) % 2147483647) / 2147483647); })();
export const lerp = (a, b, t) => a + (b - a) * t;
export const suave = (a, b, x) => { const t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t); };

export function lienzo(w, h, pintar, { jpeg = false, srgb = true } = {}) {
  const c = document.createElement("canvas");
  c.width = w; c.height = h;
  pintar(c.getContext("2d"), w, h);
  const t = new THREE.CanvasTexture(c);
  if (srgb) t.colorSpace = THREE.SRGBColorSpace;
  t.anisotropy = 8;
  if (jpeg) t.userData.mimeType = "image/jpeg";
  return t;
}

/** Mapa de normales a partir de una función de altura (0..1) que se repite en mosaico. */
export function mapaNormales(tam, altura, fuerza = 2) {
  const h = new Float32Array(tam * tam);
  for (let y = 0; y < tam; y++) for (let x = 0; x < tam; x++) h[y * tam + x] = altura(x / tam, y / tam);
  const t = lienzo(tam, tam, (g) => {
    const img = g.createImageData(tam, tam);
    const H = (x, y) => h[((y + tam) % tam) * tam + ((x + tam) % tam)];
    for (let y = 0; y < tam; y++) for (let x = 0; x < tam; x++) {
      const dx = (H(x + 1, y) - H(x - 1, y)) * fuerza, dy = (H(x, y + 1) - H(x, y - 1)) * fuerza;
      const l = Math.hypot(dx, dy, 1);
      const i = (y * tam + x) * 4;
      img.data[i] = (-dx / l * 0.5 + 0.5) * 255;
      img.data[i + 1] = (dy / l * 0.5 + 0.5) * 255;
      img.data[i + 2] = (1 / l * 0.5 + 0.5) * 255;
      img.data[i + 3] = 255;
    }
    g.putImageData(img, 0, 0);
  }, { srgb: false });
  t.wrapS = t.wrapT = THREE.RepeatWrapping;
  return t;
}

/** Ruido de valor periódico (para arena, granulado, tela). */
export function ruidoPeriodico(celdas, semilla = 1) {
  const r = (() => { let s = semilla * 9973 + 7; return () => ((s = (s * 16807) % 2147483647) / 2147483647); })();
  const v = Array.from({ length: celdas * celdas }, () => r());
  const V = (x, y) => v[((y % celdas) + celdas) % celdas * celdas + (((x % celdas) + celdas) % celdas)];
  return (u, w) => {
    const x = u * celdas, y = w * celdas, xi = Math.floor(x), yi = Math.floor(y);
    const fx = x - xi, fy = y - yi, sx = fx * fx * (3 - 2 * fx), sy = fy * fy * (3 - 2 * fy);
    return lerp(lerp(V(xi, yi), V(xi + 1, yi), sx), lerp(V(xi, yi + 1), V(xi + 1, yi + 1), sx), sy);
  };
}

/** Sarga 2x2 de carbono (3K/12K) más granulado de cara rugosa, como altura. */
function alturaCarbono(granulado = 0.35) {
  const n1 = ruidoPeriodico(64, 3), n2 = ruidoPeriodico(16, 5);
  const hilos = 8; // hilos por lado del mosaico
  return (u, v) => {
    const x = u * hilos, y = v * hilos, ix = Math.floor(x), iy = Math.floor(y);
    const fx = x - ix, fy = y - iy;
    const arriba = ((ix + iy) >> 1) % 2 === 0; // sarga: el dibujo avanza en diagonal
    const f = arriba ? fx : fy; // perfil transversal del hilo
    const hilo = Math.sin(Math.PI * f) ** 0.6 * (arriba ? 1 : 0.85);
    const fibra = 0.04 * Math.sin((arriba ? fy : fx) * Math.PI * 22);
    const arena = granulado * (0.6 * n1(u, v) + 0.4 * n2(u, v));
    return 0.55 * hilo + fibra + arena;
  };
}

/** Rectángulo redondeado (perfil de barrido) en sentido antihorario, empezando en el lado exterior. */
export function perfilRedondeado(ancho, alto, r, seg = 4) {
  const pts = [];
  const a = ancho / 2 - r, b = alto / 2 - r;
  const esquinas = [[a, b, 0], [-a, b, Math.PI / 2], [-a, -b, Math.PI], [a, -b, 1.5 * Math.PI]];
  pts.push([ancho / 2, 0]);
  for (const [cx, cy, ang] of esquinas) for (let i = 0; i <= seg; i++) {
    const t = ang + (i / seg) * (Math.PI / 2);
    pts.push([cx + Math.cos(t) * r, cy + Math.sin(t) * r]);
  }
  return pts;
}

/**
 * Barre un perfil 2D (a = desplazamiento en el plano hacia la izquierda del camino,
 * b = profundidad en Z) a lo largo de un camino en el plano XY.
 * perfil(s) recibe la posición relativa 0..1 a lo largo del camino. UV: u = s, v = vuelta del perfil.
 */
export function barrido(camino, cerrado, perfil, { tapas = true } = {}) {
  const n = camino.length;
  const largo = [0];
  for (let i = 1; i < n; i++) largo.push(largo[i - 1] + Math.hypot(camino[i][0] - camino[i - 1][0], camino[i][1] - camino[i - 1][1]));
  const total = cerrado ? largo[n - 1] + Math.hypot(camino[0][0] - camino[n - 1][0], camino[0][1] - camino[n - 1][1]) : largo[n - 1];
  const filas = cerrado ? n + 1 : n;
  const pos = [], uv = [], idx = [];
  let m = 0;
  for (let i = 0; i < filas; i++) {
    const k = i % n;
    const p = camino[k];
    const ant = camino[cerrado ? (k - 1 + n) % n : Math.max(0, k - 1)];
    const sig = camino[cerrado ? (k + 1) % n : Math.min(n - 1, k + 1)];
    let tx = sig[0] - ant[0], ty = sig[1] - ant[1];
    const l = Math.hypot(tx, ty) || 1; tx /= l; ty /= l;
    const nx = -ty, ny = tx;
    const s = (i === n ? total : largo[k]) / total;
    const pr = perfil(s);
    m = pr.length;
    for (let j = 0; j <= m; j++) {
      const [a, b] = pr[j % m];
      pos.push(p[0] + nx * a, p[1] + ny * a, b);
      uv.push(s, j / m);
    }
  }
  const fila = m + 1;
  for (let i = 0; i < filas - 1; i++) for (let j = 0; j < m; j++) {
    const a = i * fila + j, b = a + fila;
    idx.push(a, a + 1, b, b, a + 1, b + 1);
  }
  if (!cerrado && tapas) {
    for (const [i, signo] of [[0, -1], [filas - 1, 1]]) {
      let cx = 0, cy = 0, cz = 0;
      for (let j = 0; j < m; j++) { const q = (i * fila + j) * 3; cx += pos[q]; cy += pos[q + 1]; cz += pos[q + 2]; }
      const c = pos.length / 3;
      pos.push(cx / m, cy / m, cz / m); uv.push(i ? 1 : 0, 0.5);
      // copia del anillo para que la tapa tenga normales planas
      const base = pos.length / 3;
      for (let j = 0; j < m; j++) { const q = (i * fila + j) * 3; pos.push(pos[q], pos[q + 1], pos[q + 2]); uv.push(i ? 1 : 0, j / m); }
      for (let j = 0; j < m; j++) {
        const a = base + j, b = base + ((j + 1) % m);
        if (signo > 0) idx.push(c, b, a); else idx.push(c, a, b);
      }
    }
  }
  const geo = new THREE.BufferGeometry();
  geo.setAttribute("position", new THREE.Float32BufferAttribute(pos, 3));
  geo.setAttribute("uv", new THREE.Float32BufferAttribute(uv, 2));
  geo.setIndex(idx);
  geo.computeVertexNormals();
  return geo;
}

/**
 * Empuñadura con cinta enrollada en espiral (overgrip o grip de raqueta).
 * seccion(θ) devuelve [x, z] del contorno del mango; la cinta añade un relieve en espiral.
 */
export function empunadura(seccion, yArriba, yAbajo, { paso = 0.019, grosor = 0.0011, nTheta = 72, nY = 260 } = {}) {
  const pos = [], uv = [], idx = [];
  for (let i = 0; i <= nY; i++) {
    const y = lerp(yArriba, yAbajo, i / nY);
    for (let j = 0; j <= nTheta; j++) {
      const th = (j / nTheta) * Math.PI * 2;
      const [x, z] = seccion(th);
      const r = Math.hypot(x, z) || 1;
      // fase de la espiral: el borde de cada vuelta monta sobre la anterior
      const f = (((yArriba - y) / paso + th / (Math.PI * 2)) % 1 + 1) % 1;
      const relieve = f < 0.08 ? suave(0, 0.08, f) : 1 - 0.55 * suave(0.08, 1, f);
      const extra = grosor * (0.4 + 0.6 * relieve);
      pos.push(x + (x / r) * extra, y, z + (z / r) * extra);
      uv.push(j / nTheta, (yArriba - y) / paso);
    }
  }
  const fila = nTheta + 1;
  for (let i = 0; i < nY; i++) for (let j = 0; j < nTheta; j++) {
    const a = i * fila + j, b = a + fila;
    idx.push(a, a + 1, b, b, a + 1, b + 1);
  }
  const geo = new THREE.BufferGeometry();
  geo.setAttribute("position", new THREE.Float32BufferAttribute(pos, 3));
  geo.setAttribute("uv", new THREE.Float32BufferAttribute(uv, 2));
  geo.setIndex(idx);
  geo.computeVertexNormals();
  return geo;
}

/** Sólido de revolución/extrusión a lo largo de Y con sección variable (tapones, collares). */
export function loft(seccion, ys, escala, nTheta = 72) {
  const pos = [], idx = [];
  for (let i = 0; i < ys.length; i++) for (let j = 0; j <= nTheta; j++) {
    const [x, z] = seccion((j / nTheta) * Math.PI * 2);
    const s = escala[i];
    pos.push(x * s[0], ys[i], z * (s[1] ?? s[0]));
  }
  const fila = nTheta + 1;
  for (let i = 0; i < ys.length - 1; i++) for (let j = 0; j < nTheta; j++) {
    const a = i * fila + j, b = a + fila;
    idx.push(a, a + 1, b, b, a + 1, b + 1);
  }
  // tapa inferior
  const c = pos.length / 3; const yl = ys[ys.length - 1];
  pos.push(0, yl, 0);
  const base = (ys.length - 1) * fila;
  for (let j = 0; j < nTheta; j++) idx.push(c, base + j + 1, base + j);
  const geo = new THREE.BufferGeometry();
  geo.setAttribute("position", new THREE.Float32BufferAttribute(pos, 3));
  geo.setIndex(idx);
  geo.computeVertexNormals();
  return geo;
}

export const mat = (color, o = {}) => new THREE.MeshPhysicalMaterial({ color, roughness: 0.5, ...o });
export const malla = (geo, m, nombre) => { const x = new THREE.Mesh(geo, m); x.name = nombre; return x; };

/** Textura del grip/overgrip: perforado fino y tacto de tela. */
export function texturaCinta(color, perforado = true) {
  const n = ruidoPeriodico(32, 9);
  const t = lienzo(256, 256, (g, w, h) => {
    g.fillStyle = color; g.fillRect(0, 0, w, h);
    const img = g.getImageData(0, 0, w, h);
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
      const i = (y * w + x) * 4, k = 1 - 0.08 * n(x / w, y / h);
      img.data[i] *= k; img.data[i + 1] *= k; img.data[i + 2] *= k;
    }
    g.putImageData(img, 0, 0);
    if (perforado) {
      g.fillStyle = "rgba(0,0,0,0.22)";
      for (let y = 6; y < h; y += 14) for (let x = (y / 14) % 2 ? 7 : 0; x < w; x += 14) { g.beginPath(); g.arc(x, y, 2.2, 0, Math.PI * 2); g.fill(); }
    }
  });
  t.wrapS = t.wrapT = THREE.RepeatWrapping;
  t.repeat.set(3, 1);
  return t;
}

// ----------------------------------------------------------------- pala de pádel
const FORMAS = {
  redonda: { yp: 0.165, k: 2.3, q: 0.62 },
  lagrima: { yp: 0.19, k: 2.0, q: 0.72 },
  diamante: { yp: 0.215, k: 1.55, q: 0.92 },
};
const PALA = { L: 0.305, W: 0.13, cuello: 0.019, grosor: 0.036, mango: 0.15 };

function contornoPala(forma, n = 160) {
  const f = FORMAS[forma], { L, W, cuello } = PALA;
  const ancho = (y) => {
    if (y <= f.yp) return cuello + (W - cuello) * Math.pow(Math.sin((y / f.yp) * Math.PI / 2), f.q);
    const s = Math.min(1, (y - f.yp) / (L - f.yp));
    return W * Math.pow(Math.max(0, 1 - Math.pow(s, f.k)), 1 / f.k);
  };
  const der = [];
  for (let i = 0; i <= n; i++) { const y = L * Math.sin((i / n) * Math.PI / 2); der.push([ancho(y), y]); }
  const izq = der.slice(0, -1).reverse().map(([x, y]) => [-x, y]);
  return { puntos: [...der, ...izq], ancho };
}

/** Polígono con esquinas redondeadas (antihorario). */
function poligonoRedondeado(esquinas, radio, seg = 12) {
  const pts = [];
  const n = esquinas.length;
  for (let i = 0; i < n; i++) {
    const p = esquinas[i], a = esquinas[(i - 1 + n) % n], b = esquinas[(i + 1) % n];
    const u = [a[0] - p[0], a[1] - p[1]], v = [b[0] - p[0], b[1] - p[1]];
    const lu = Math.hypot(...u), lv = Math.hypot(...v);
    u[0] /= lu; u[1] /= lu; v[0] /= lv; v[1] /= lv;
    const ang = Math.acos(u[0] * v[0] + u[1] * v[1]);
    const r = Array.isArray(radio) ? radio[i] : radio;
    const d = r / Math.tan(ang / 2);
    const bis = [u[0] + v[0], u[1] + v[1]], lb = Math.hypot(...bis);
    const c = [p[0] + (bis[0] / lb) * (r / Math.sin(ang / 2)), p[1] + (bis[1] / lb) * (r / Math.sin(ang / 2))];
    const p1 = [p[0] + u[0] * d, p[1] + u[1] * d], p2 = [p[0] + v[0] * d, p[1] + v[1] * d];
    let a1 = Math.atan2(p1[1] - c[1], p1[0] - c[0]), a2 = Math.atan2(p2[1] - c[1], p2[0] - c[0]);
    while (a2 - a1 > Math.PI) a2 -= Math.PI * 2;
    while (a1 - a2 > Math.PI) a2 += Math.PI * 2;
    for (let k = 0; k <= seg; k++) { const t = lerp(a1, a2, k / seg); pts.push([c[0] + r * Math.cos(t), c[1] + r * Math.sin(t)]); }
  }
  return pts;
}

/** Corazón del puente: triángulo redondeado, ancho arriba. */
const corazon = () => poligonoRedondeado([[0, 0.034], [0.041, 0.106], [-0.041, 0.106]], [0.011, 0.014, 0.014]);

/** Diseño de la cara (sin logotipos): zonas de color sobre el carbono. */
function caraPala({ base, acento, segundo, estilo }, W, L) {
  const tam = 1024;
  return lienzo(tam, Math.round(tam * (L / (2 * W))), (g, w, h) => {
    // y del lienzo hacia abajo = y de la pala hacia arriba
    g.fillStyle = base; g.fillRect(0, 0, w, h);
    const vel = g.createLinearGradient(0, 0, w, h);
    vel.addColorStop(0, "rgba(255,255,255,0.05)"); vel.addColorStop(0.5, "rgba(255,255,255,0)"); vel.addColorStop(1, "rgba(0,0,0,0.12)");
    g.fillStyle = vel; g.fillRect(0, 0, w, h);
    if (estilo === "facetas") {
      // facetas angulares que suben desde el puente
      const P = (x, y) => [x * w, (1 - y) * h];
      const poli = (pts, c) => { g.fillStyle = c; g.beginPath(); pts.forEach((p, i) => (i ? g.lineTo(...P(...p)) : g.moveTo(...P(...p)))); g.closePath(); g.fill(); };
      poli([[0, 0.38], [0.5, 0.62], [1, 0.38], [1, 0.48], [0.5, 0.72], [0, 0.48]], acento);
      const gr = g.createLinearGradient(0, h * 0.2, 0, h * 0.7);
      gr.addColorStop(0, acento); gr.addColorStop(1, "rgba(0,0,0,0)");
      g.globalAlpha = 0.55; poli([[0.5, 0.74], [1, 0.5], [1, 0.62], [0.5, 0.86], [0, 0.62], [0, 0.5]], acento); g.globalAlpha = 1;
      g.strokeStyle = segundo; g.lineWidth = 5;
      for (const d of [0.0, 0.03]) {
        g.beginPath(); g.moveTo(...P(0, 0.33 - d)); g.lineTo(...P(0.5, 0.57 - d)); g.lineTo(...P(1, 0.33 - d)); g.stroke();
      }
      // trama fina de hexágonos en la zona del puente
      g.strokeStyle = "rgba(255,255,255,0.10)"; g.lineWidth = 2;
      for (let y = h * 0.72; y < h; y += 26) for (let x = 0; x < w; x += 30) {
        const ox = (Math.round(y / 26) % 2) * 15;
        g.beginPath();
        for (let k = 0; k < 6; k++) { const a = Math.PI / 6 + k * Math.PI / 3; g.lineTo(x + ox + 12 * Math.cos(a), y + 12 * Math.sin(a)); }
        g.closePath(); g.stroke();
      }
    }
    const P = (x, y) => [x * w, (1 - y) * h];
    const poli = (pts, c) => { g.fillStyle = c; g.beginPath(); pts.forEach((p, i) => (i ? g.lineTo(...P(...p)) : g.moveTo(...P(...p)))); g.closePath(); g.fill(); };
    const linea = (pts, c, ancho) => { g.strokeStyle = c; g.lineWidth = ancho; g.lineJoin = "round"; g.beginPath(); pts.forEach((p, i) => (i ? g.lineTo(...P(...p)) : g.moveTo(...P(...p)))); g.stroke(); };
    if (estilo === "diagonal") {
      // banda ancha en diagonal y filete paralelo
      poli([[0, 0.5], [1, 0.82], [1, 0.95], [0, 0.63]], acento);
      linea([[0, 0.45], [1, 0.77]], segundo, 7);
      linea([[0, 0.42], [1, 0.74]], segundo, 3);
      g.globalAlpha = 0.35; poli([[0, 0.66], [1, 0.98], [1, 1.02], [0, 0.7]], acento); g.globalAlpha = 1;
    } else if (estilo === "marco") {
      // aro de color que recorre la parte alta de la cara
      g.save(); g.strokeStyle = acento; g.lineWidth = w * 0.07;
      g.beginPath(); g.ellipse(w * 0.5, h * 0.36, w * 0.4, h * 0.3, 0, Math.PI * 0.92, Math.PI * 2.08); g.stroke();
      g.strokeStyle = segundo; g.lineWidth = 6;
      g.beginPath(); g.ellipse(w * 0.5, h * 0.36, w * 0.34, h * 0.245, 0, Math.PI * 0.95, Math.PI * 2.05); g.stroke();
      g.restore();
      poli([[0.3, 0.42], [0.5, 0.38], [0.7, 0.42], [0.5, 0.4]], segundo);
    } else if (estilo === "degradado") {
      // fundido de color desde la punta y líneas de velocidad
      const gr = g.createLinearGradient(0, 0, 0, h * 0.62);
      gr.addColorStop(0, acento); gr.addColorStop(0.4, acento); gr.addColorStop(1, "rgba(0,0,0,0)");
      g.fillStyle = gr; g.fillRect(0, 0, w, h);
      for (let k = 0; k < 7; k++) linea([[0.08 + k * 0.03, 0.5 - k * 0.012], [0.92 - k * 0.03, 0.5 - k * 0.012]], k === 3 ? segundo : "rgba(255,255,255,0.18)", k === 3 ? 6 : 2);
    } else if (estilo === "ondas") {
      // ondas que cruzan la cara
      for (let k = 0; k < 5; k++) {
        const pts = []; for (let x = 0; x <= 1.001; x += 0.02) pts.push([x, 0.5 + k * 0.075 + 0.03 * Math.sin(x * 7 + k * 0.9)]);
        linea(pts, acento, k === 2 ? 22 : 9);
      }
      const pts = []; for (let x = 0; x <= 1.001; x += 0.02) pts.push([x, 0.45 + 0.03 * Math.sin(x * 7 - 0.6)]);
      linea(pts, segundo, 5);
    } else if (estilo === "punta") {
      // punta de color y galones
      poli([[0, 1], [0, 0.86], [0.5, 0.97], [1, 0.86], [1, 1]], acento);
      for (let k = 0; k < 3; k++) linea([[0.12, 0.62 + k * 0.06], [0.5, 0.72 + k * 0.06], [0.88, 0.62 + k * 0.06]], k === 1 ? segundo : acento, k === 1 ? 6 : 14);
    }
    // marco pintado muy fino siguiendo el borde
    g.strokeStyle = "rgba(255,255,255,0.05)"; g.lineWidth = 10; g.strokeRect(0, 0, w, h);
  }, { jpeg: true });
}

/** Textura a lo largo del marco (u = recorrido del borde). */
function textoMarco(colores) {
  return lienzo(1024, 4, (g, w, h) => {
    const gr = g.createLinearGradient(0, 0, w, 0);
    for (const [p, c] of colores) gr.addColorStop(p, c);
    g.fillStyle = gr; g.fillRect(0, 0, w, h);
  });
}

/**
 * Pala parametrizada. Todas las de la tienda salen de aquí: un cambio en esta función
 * (marco, agujeros, mango, materiales…) se aplica a todas a la vez.
 * tejido: tamaño del hilo de carbono (3, 12, 18, 24 K); aluminizado: brillo metálico.
 */
export function pala({ forma = "diamante", base = "#121418", acento = "#e33a2c", segundo = "#f1f2ee", marco = "#121418", grip = "#f1f2ee", estilo = "facetas", tejido = 12, aluminizado = false } = {}) {
  const { L, W, grosor, mango } = PALA;
  const c = contornoPala(forma);
  const grupo = new THREE.Group(); grupo.name = "pala";

  // --- cuerpo (núcleo + caras) con agujeros
  const s = new THREE.Shape();
  c.puntos.forEach(([x, y], i) => (i ? s.lineTo(x, y) : s.moveTo(x, y)));
  s.closePath();
  const cor = corazon();
  const hc = new THREE.Path(); cor.slice().reverse().forEach(([x, y], i) => (i ? hc.lineTo(x, y) : hc.moveTo(x, y))); hc.closePath();
  s.holes.push(hc);
  const r = 0.0064, paso = 0.0245;
  let fila = 0;
  for (let y = 0.135; y < L - 0.04; y += paso * 0.866, fila++) {
    const lim = Math.min(c.ancho(y - r), c.ancho(y + r)) - 0.027;
    for (let x = (fila % 2) * paso / 2; x <= lim; x += paso) {
      for (const sx of x < 1e-6 ? [0] : [x, -x]) {
        const p = new THREE.Path(); p.absarc(sx, y, r, 0, Math.PI * 2, true); s.holes.push(p);
      }
    }
  }
  const prof = grosor - 0.003;
  const geo = new THREE.ExtrudeGeometry(s, { depth: prof, bevelEnabled: true, bevelThickness: 0.0015, bevelSize: 0.0012, bevelSegments: 2, curveSegments: 14 });
  geo.translate(0, 0, -prof / 2);
  const cara = caraPala({ base, acento, segundo, estilo }, W, L);
  cara.repeat.set(1 / (2 * W), 1 / L); cara.offset.set(0.5, 0);
  const normal = mapaNormales(256, alturaCarbono(0.45), 3.2);
  const rep = { 3: 110, 12: 70, 16: 60, 18: 54, 24: 44 }[tejido] ?? 70;
  normal.repeat.set(rep, rep);
  const mCara = mat("#ffffff", {
    map: cara, normalMap: normal, normalScale: new THREE.Vector2(0.55, 0.55),
    roughness: aluminizado ? 0.5 : 0.62, metalness: aluminizado ? 0.22 : 0, clearcoat: 0.55, clearcoatRoughness: 0.42,
  });
  mCara.name = "cara";
  const mNucleo = mat("#e9e6dc", { roughness: 0.9 }); mNucleo.name = "nucleo-eva";
  grupo.add(malla(geo, [mCara, mNucleo], "cuerpo"));

  // --- marco perimetral (sigue el contorno y baja por el cuello)
  const tMarco = textoMarco([[0, marco], [0.3, marco], [0.42, acento], [0.47, marco], [0.53, marco], [0.58, acento], [0.7, marco], [1, marco]]);
  const mMarco = mat("#ffffff", { map: tMarco, roughness: 0.28, clearcoat: 1, clearcoatRoughness: 0.12, metalness: 0.1 }); mMarco.name = "marco";
  const perfilMarco = perfilRedondeado(0.0105, grosor + 0.0012, 0.0045, 5).map(([a, b]) => [a + 0.0012, b]);
  grupo.add(malla(barrido(c.puntos, false, () => perfilMarco), mMarco, "marco"));
  // protector transparente en la parte alta
  const alto = c.puntos.filter(([, y]) => y > L * 0.62);
  const perfilProt = perfilRedondeado(0.0118, grosor + 0.0034, 0.0052, 5).map(([a, b]) => [a + 0.0009, b]);
  const mProt = mat("#ffffff", { transmission: 0.0, transparent: true, opacity: 0.28, roughness: 0.15, clearcoat: 1 }); mProt.name = "protector";
  grupo.add(malla(barrido(alto, false, () => perfilProt), mProt, "protector"));
  // canto del corazón
  const perfilCor = perfilRedondeado(0.006, grosor + 0.0006, 0.0028, 4);
  grupo.add(malla(barrido(cor, true, () => perfilCor), mMarco, "puente"));

  // --- mango: collar, overgrip con espiral, cinta de remate, tapón y cordón
  const secc = (th) => [0.0182 * Math.sign(Math.cos(th)) * Math.abs(Math.cos(th)) ** 0.8, 0.0146 * Math.sign(Math.sin(th)) * Math.abs(Math.sin(th)) ** 0.8];
  const mDuro = mat(marco, { roughness: 0.3, clearcoat: 0.9 }); mDuro.name = "mango";
  grupo.add(malla(loft(secc, [0.02, 0.0, -0.012], [[1.08, 1.3], [1.02, 1.22], [1.0, 1.0]]), mDuro, "collar"));
  const tCinta = texturaCinta(grip);
  const mGrip = mat("#ffffff", { map: tCinta, roughness: 0.88, sheen: 0.5, sheenRoughness: 0.8, sheenColor: new THREE.Color(grip) }); mGrip.name = "overgrip";
  grupo.add(malla(empunadura(secc, -0.006, -mango + 0.012), mGrip, "overgrip"));
  const mCintaRemate = mat("#16181c", { roughness: 0.55 }); mCintaRemate.name = "cinta";
  grupo.add(malla(loft(secc, [-0.002, -0.006, -0.02, -0.024], [[1.07], [1.1], [1.1], [1.07]]), mCintaRemate, "cinta-remate"));
  grupo.add(malla(loft(secc, [-mango + 0.016, -mango + 0.012, -mango + 0.004, -mango], [[1.04], [1.16], [1.2], [1.1]]), mDuro, "tapon"));
  // cordón de muñeca
  const cordon = new THREE.CatmullRomCurve3([
    [0.004, -mango + 0.002, 0.0], [0.012, -mango - 0.03, 0.004], [0.02, -mango - 0.075, 0.01], [0.0, -mango - 0.098, 0.012],
    [-0.02, -mango - 0.075, 0.01], [-0.012, -mango - 0.03, 0.004], [-0.004, -mango + 0.002, 0.0],
  ].map((p) => new THREE.Vector3(...p)));
  const mCordon = mat(marco, { roughness: 0.75, sheen: 0.6 }); mCordon.name = "cordon";
  grupo.add(malla(new THREE.TubeGeometry(cordon, 90, 0.0022, 10), mCordon, "cordon"));
  const tope = new THREE.Mesh(new THREE.CylinderGeometry(0.0045, 0.0055, 0.012, 24), mat(acento, { roughness: 0.35, clearcoat: 1 }));
  tope.position.set(0, -mango - 0.012, 0.0015); tope.name = "tope-cordon";
  grupo.add(tope);
  return grupo;
}

// ----------------------------------------------------------------- raqueta de tenis
const RAQ = { A: 0.1245, B: 0.1655, yc: 0.509, n: 2.35, ancho: 0.0125, mango: 0.19 };

function cabeza(t, k = 1) {
  const { yc, n } = RAQ;
  const A = RAQ.A * k, B = RAQ.B * k;
  const c = Math.cos(t), s = Math.sin(t);
  const x = A * Math.sign(c) * Math.abs(c) ** (2 / n) * (1 + 0.035 * s);
  const y = yc + B * Math.sign(s) * Math.abs(s) ** (2 / n);
  return [x, y];
}

/**
 * Raqueta parametrizada (base común de todas). tamiz en pulgadas², haz = grosor del
 * perfil [arriba, laterales] en metros, bandas = colores a lo largo del aro.
 */
export function raqueta({ marco = "#6f7680", acento = "#d7ff1e", oscuro = "#16181c", cuerdas = "#dcded6", grip = "#16181c", tamiz = 100, haz = [0.0225, 0.025], bandas = null, mate = false } = {}) {
  const { ancho, mango } = RAQ;
  const k = Math.sqrt(tamiz / 100);
  const grupo = new THREE.Group(); grupo.name = "raqueta";
  const N = 360;
  const cab = Array.from({ length: N }, (_, i) => cabeza((i / N) * Math.PI * 2, k));
  // pintura a lo largo del aro: t=0 a las 3, arriba en u=0.25, abajo (puente) en u=0.75
  const tCab = textoMarco(bandas ?? [
    [0, marco], [0.05, marco], [0.07, acento], [0.15, acento], [0.17, oscuro], [0.33, oscuro], [0.35, acento], [0.43, acento], [0.45, marco],
    [0.68, marco], [0.72, acento], [0.78, acento], [0.82, marco], [1, marco],
  ]);
  const pint = mate
    ? { roughness: 0.48, clearcoat: 0.35, clearcoatRoughness: 0.5, metalness: 0.1 }
    : { roughness: 0.22, clearcoat: 1, clearcoatRoughness: 0.08, metalness: 0.25 };
  const mCab = mat("#ffffff", { map: tCab, ...pint }); mCab.name = "aro";
  // haz más ancho en los laterales (perfil aerodinámico) y más fino arriba
  const perfilCab = (s) => {
    const lateral = Math.abs(Math.cos(s * Math.PI * 2));
    return perfilRedondeado(ancho, haz[0] + (haz[1] - haz[0]) * lateral, 0.0042, 5);
  };
  grupo.add(malla(barrido(cab, true, perfilCab), mCab, "aro"));

  // brazos de la garganta abierta
  const tBrazo = textoMarco([[0, acento], [0.25, marco], [1, marco]]);
  const mBrazo = mat("#ffffff", { map: tBrazo, ...pint }); mBrazo.name = "garganta";
  for (const lado of [-1, 1]) {
    const t0 = 1.5 * Math.PI + lado * 0.62;
    const p0 = cabeza(t0, k);
    const tan = [cabeza(t0 + 0.01, k)[0] - p0[0], cabeza(t0 + 0.01, k)[1] - p0[1]];
    const lt = Math.hypot(...tan);
    const dir = lado > 0 ? [-tan[0] / lt, -tan[1] / lt] : [tan[0] / lt, tan[1] / lt];
    const curva = new THREE.CubicBezierCurve(
      new THREE.Vector2(...p0),
      new THREE.Vector2(p0[0] + dir[0] * 0.03, p0[1] + dir[1] * 0.03),
      new THREE.Vector2(lado * 0.014, 0.29),
      new THREE.Vector2(lado * 0.0052, 0.2),
    );
    const pts = curva.getSpacedPoints(80).map((v) => [v.x, v.y]);
    const perfil = (s) => perfilRedondeado(lerp(ancho, 0.0108, s), lerp(0.0245, 0.0222, s), 0.0042, 5);
    grupo.add(malla(barrido(pts, false, perfil, { tapas: true }), mBrazo, "garganta"));
  }
  // eje (une los brazos con el mango)
  const secOct = (th) => {
    // octógono de esquinas suaves (8 biseles), ancho x 0.0275, fondo z 0.0315
    const k = Math.PI / 4, a = ((th % k) + k) % k - k / 2;
    const r = Math.cos(Math.PI / 8) / Math.cos(a);
    const rr = lerp(r, 1, 0.25);
    return [0.0137 * rr * Math.cos(th), 0.0157 * rr * Math.sin(th)];
  };
  const mEje = mat(marco, pint); mEje.name = "eje";
  grupo.add(malla(loft(secOct, [0.214, 0.208, 0.196, mango], [[0.72, 0.68], [0.86, 0.75], [0.97, 0.8], [1.0, 0.82]]), mEje, "eje"));

  // tira de ojales / protector en la parte alta del aro
  const arriba = cab.filter((_, i) => i > N * 0.1 && i < N * 0.4);
  const perfilTira = perfilRedondeado(0.0032, 0.0115, 0.0014, 3).map(([a, b]) => [a - ancho / 2 - 0.0008, b]);
  const mTira = mat(oscuro, { roughness: 0.55 }); mTira.name = "protector";
  grupo.add(malla(barrido(arriba, false, () => perfilTira), mTira, "protector"));

  // cordaje 16x19 trenzado
  const interior = cab.map((p, i) => {
    const q = cab[(i + 1) % N], o = cab[(i - 1 + N) % N];
    let tx = q[0] - o[0], ty = q[1] - o[1]; const l = Math.hypot(tx, ty); tx /= l; ty /= l;
    return [p[0] - ty * ancho / 2, p[1] + tx * ancho / 2];
  });
  const corte = (vertical, c) => {
    const hits = [];
    for (let i = 0; i < N; i++) {
      const a = interior[i], b = interior[(i + 1) % N];
      const [pa, pb] = vertical ? [a[0], b[0]] : [a[1], b[1]];
      if ((pa - c) * (pb - c) <= 0 && pa !== pb) {
        const t = (c - pa) / (pb - pa);
        hits.push(vertical ? lerp(a[1], b[1], t) : lerp(a[0], b[0], t));
      }
    }
    return [Math.min(...hits), Math.max(...hits)];
  };
  const MAINS = 16, CROSSES = 19, pm = 0.0122 * k, pc = 0.0142 * k, rc = 0.00062, amp = 0.0007;
  const xs = Array.from({ length: MAINS }, (_, i) => (i - (MAINS - 1) / 2) * pm);
  const ys = Array.from({ length: CROSSES }, (_, i) => RAQ.yc + 0.008 + (i - (CROSSES - 1) / 2) * pc);
  const geos = [];
  const tubo = (pts) => new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts), pts.length * 2, rc, 5);
  xs.forEach((x, i) => {
    const [y0, y1] = corte(true, x);
    const pts = [];
    const pasos = 64;
    for (let k = 0; k <= pasos; k++) {
      const y = lerp(y0 - 0.002, y1 + 0.002, k / pasos);
      const fase = (y - ys[0]) / pc;
      pts.push(new THREE.Vector3(x, y, amp * Math.cos(Math.PI * fase + i * Math.PI)));
    }
    geos.push(tubo(pts));
  });
  ys.forEach((y, j) => {
    const [x0, x1] = corte(false, y);
    const pts = [];
    const pasos = 52;
    for (let k = 0; k <= pasos; k++) {
      const x = lerp(x0 - 0.002, x1 + 0.002, k / pasos);
      const fase = (x - xs[0]) / pm;
      pts.push(new THREE.Vector3(x, y, -amp * Math.cos(Math.PI * fase + j * Math.PI)));
    }
    geos.push(tubo(pts));
  });
  const mCuerda = mat(cuerdas, { roughness: 0.38, clearcoat: 0.4 }); mCuerda.name = "cuerdas";
  grupo.add(malla(mergeGeometries(geos), mCuerda, "cuerdas"));

  // empuñadura octogonal con grip en espiral, cinta y tapón
  const mHueso = mat(oscuro, { roughness: 0.4, clearcoat: 0.6 }); mHueso.name = "mango";
  const tCinta = texturaCinta(grip);
  const mGrip = mat("#ffffff", { map: tCinta, roughness: 0.82, sheen: 0.4, sheenRoughness: 0.8, sheenColor: new THREE.Color("#3a3d44") }); mGrip.name = "grip";
  grupo.add(malla(empunadura(secOct, mango - 0.004, 0.014, { paso: 0.024, grosor: 0.0012 }), mGrip, "grip"));
  grupo.add(malla(loft(secOct, [mango + 0.004, mango, mango - 0.014, mango - 0.018], [[1.06], [1.09], [1.09], [1.06]]), mHueso, "cinta-remate"));
  const tTapon = mat(marco, pint);
  grupo.add(malla(loft(secOct, [0.018, 0.014, 0.004, 0.0], [[1.03], [1.12], [1.16], [1.08]]), tTapon, "tapon"));
  return grupo;
}

// Colores y diseños propios (orientativos): sin logotipos ni dibujos de las marcas.
const B = "#f1f2ee";
export const MODELOS_3D = {
  "bullpadel-vertex-05-2027": () => pala({ forma: "diamante", base: "#111317", acento: "#e33a2c", segundo: B, marco: "#111317", grip: B, estilo: "facetas", tejido: 12 }),
  "bullpadel-hack-05-2027": () => pala({ forma: "diamante", base: "#0d0e11", acento: "#ff6a1a", segundo: "#ffd21a", marco: "#0d0e11", grip: "#16181c", estilo: "marco", tejido: 18 }),
  "bullpadel-neuron-02-2027": () => pala({ forma: "lagrima", base: "#eceeea", acento: "#1fb5a8", segundo: "#16181c", marco: "#16181c", grip: B, estilo: "diagonal", tejido: 3 }),
  "nox-at10-genius-18k-2026": () => pala({ forma: "lagrima", base: "#141518", acento: "#c9a24a", segundo: B, marco: "#141518", grip: "#16181c", estilo: "ondas", tejido: 18, aluminizado: true }),
  "nox-at10-genius-attack-18k-2026": () => pala({ forma: "diamante", base: "#141518", acento: "#c9a24a", segundo: "#e33a2c", marco: "#141518", grip: "#16181c", estilo: "punta", tejido: 18, aluminizado: true }),
  "adidas-metalbone-hrd-plus-2026": () => pala({ forma: "diamante", base: "#9aa0a8", acento: "#1a1c20", segundo: "#e8432f", marco: "#1a1c20", grip: "#16181c", estilo: "degradado", tejido: 16, aluminizado: true }),
  "adidas-metalbone-2026": () => pala({ forma: "diamante", base: "#17191d", acento: "#8e959e", segundo: "#ffd21a", marco: "#17191d", grip: "#16181c", estilo: "diagonal", tejido: 16, aluminizado: true }),
  "kombat-fuji-2026": () => pala({ forma: "lagrima", base: "#eceeea", acento: "#e8432f", segundo: "#16181c", marco: "#e8432f", grip: B, estilo: "ondas", tejido: 18, aluminizado: true }),
  "starvie-raptor-2026-plus": () => pala({ forma: "redonda", base: "#1a2b55", acento: "#2fbfe0", segundo: B, marco: "#1a2b55", grip: B, estilo: "marco", tejido: 12 }),
  "starvie-black-titan-2027": () => pala({ forma: "lagrima", base: "#0b0c0e", acento: "#6c727c", segundo: "#c9a24a", marco: "#0b0c0e", grip: "#16181c", estilo: "degradado", tejido: 24 }),
  "babolat-pure-aero-2026": () => raqueta({ marco: "#6f7680", acento: "#d7ff1e", oscuro: "#16181c", grip: "#16181c" }),
  "babolat-pure-aero-lite-2026": () => raqueta({
    marco: "#d7ff1e", acento: "#16181c", oscuro: "#16181c", grip: "#16181c",
    bandas: [[0, "#d7ff1e"], [0.1, "#d7ff1e"], [0.13, "#16181c"], [0.37, "#16181c"], [0.4, "#d7ff1e"], [0.7, "#d7ff1e"], [0.75, "#16181c"], [0.8, "#d7ff1e"], [1, "#d7ff1e"]],
  }),
  "wilson-blade-98-v9": () => raqueta({
    marco: "#3d5a3f", acento: "#c7b37a", oscuro: "#1a1d1b", grip: "#16181c", tamiz: 98, haz: [0.021, 0.021], mate: true,
    bandas: [[0, "#3d5a3f"], [0.2, "#2f4732"], [0.25, "#24372a"], [0.3, "#2f4732"], [0.5, "#3d5a3f"], [0.73, "#3d5a3f"], [0.75, "#c7b37a"], [0.77, "#3d5a3f"], [1, "#3d5a3f"]],
  }),
  "head-speed-mp-2024": () => raqueta({
    marco: "#eef0ec", acento: "#16181c", oscuro: "#16181c", grip: "#16181c", haz: [0.023, 0.023],
    bandas: [[0, "#eef0ec"], [0.08, "#eef0ec"], [0.1, "#16181c"], [0.4, "#16181c"], [0.42, "#eef0ec"], [0.7, "#eef0ec"], [0.75, "#16181c"], [0.8, "#eef0ec"], [1, "#eef0ec"]],
  }),
  "babolat-evo-aero": () => raqueta({
    marco: "#16181c", acento: "#ff5c8a", oscuro: "#16181c", grip: "#16181c", tamiz: 102,
    bandas: [[0, "#16181c"], [0.05, "#16181c"], [0.08, "#ff5c8a"], [0.14, "#ff5c8a"], [0.17, "#16181c"], [0.33, "#16181c"], [0.36, "#ff5c8a"], [0.42, "#ff5c8a"], [0.45, "#16181c"], [1, "#16181c"]],
  }),
};
