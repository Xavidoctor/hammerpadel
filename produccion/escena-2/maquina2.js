// Modelo 3D de la Hammer X MAX, versión 2 (29-12-2026): rehecho a partir de las dos
// fotos oficiales (imagenes/hammer-x-max-oficial-{frontal,lateral}.png) para que se
// parezca de verdad a la máquina: tolva que vuela hacia delante, cuello oscuro, cuerpo
// con faldón, boca grande con marco y rueda lanzadora a la vista, paneles en relieve,
// ruedas traseras de radios y asa trasera.
// Medidas de referencia del fabricante: 76,4 cm alto, 53 cm fondo, 37,3 cm ancho.
// Unidades: metros. Eje Y arriba; la boca mira a +Z (delante). Las formas son una
// aproximación visual a las fotos, no planos del fabricante.
import { DecalGeometry } from "three/addons/geometries/DecalGeometry.js";
import { materialPelota } from "./comun.js";

const N = 96;

export function crearMaquina(THREE, { logo } = {}) {
  const g = new THREE.Group();
  g.name = "maquina";

  // ---------- materiales: plástico negro mate texturizado ----------
  // Grano del plástico texturizado: relieve fino calculado en el shader a partir de la
  // posición en el objeto (normal mapping procedural, no "baila" al mover la cámara) y
  // rugosidad que varía con el mismo ruido (PBR).
  const grano = (m, k = 0.14, relieve = 1) => {
    m.onBeforeCompile = (s) => {
      s.vertexShader = s.vertexShader
        .replace("#include <common>", "#include <common>\nvarying vec3 vPO;")
        .replace("#include <begin_vertex>", "#include <begin_vertex>\nvPO = position;");
      s.fragmentShader = s.fragmentShader
        .replace("#include <common>", `#include <common>
          varying vec3 vPO;
          float h3(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
          float vn(vec3 p) {
            vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
            return mix(mix(mix(h3(i), h3(i + vec3(1,0,0)), f.x), mix(h3(i + vec3(0,1,0)), h3(i + vec3(1,1,0)), f.x), f.y),
                       mix(mix(h3(i + vec3(0,0,1)), h3(i + vec3(1,0,1)), f.x), mix(h3(i + vec3(0,1,1)), h3(i + vec3(1,1,1)), f.x), f.y), f.z);
          }
          float grano(vec3 p) { return vn(p * 650.0) * 0.55 + vn(p * 1700.0) * 0.3 + vn(p * 90.0) * 0.15; }`)
        .replace("#include <roughnessmap_fragment>", `#include <roughnessmap_fragment>
          float gr = grano(vPO);
          roughnessFactor = clamp(roughnessFactor + (gr - 0.5) * ${k.toFixed(2)}, 0.0, 1.0);`)
        .replace("#include <normal_fragment_maps>", `#include <normal_fragment_maps>
          {
            vec3 dpx = dFdx(-vViewPosition), dpy = dFdy(-vViewPosition);
            float hg = grano(vPO) * ${(0.0009 * relieve).toFixed(5)};
            float dhx = dFdx(hg), dhy = dFdy(hg);
            vec3 r1 = cross(dpy, normal), r2 = cross(normal, dpx);
            float det = dot(dpx, r1);
            vec3 gradH = sign(det) * (dhx * r1 + dhy * r2);
            normal = normalize(abs(det) * normal - gradH);
          }`);
    };
    return m;
  };
  const plastico = grano(new THREE.MeshPhysicalMaterial({ color: 0x111214, roughness: 0.66, clearcoat: 0.15, clearcoatRoughness: 0.6, envMapIntensity: 1.8 }));
  const cuello = grano(new THREE.MeshPhysicalMaterial({ color: 0x0f1012, roughness: 0.4, clearcoat: 0.4, clearcoatRoughness: 0.3, envMapIntensity: 2.2 }));
  const goma = grano(new THREE.MeshStandardMaterial({ color: 0x0b0b0c, roughness: 0.92 }), 0.1, 1.6);
  const metal = new THREE.MeshStandardMaterial({ color: 0xb7bcc2, roughness: 0.3, metalness: 0.95 });
  const negro = new THREE.MeshBasicMaterial({ color: 0x030304 });
  const interior = new THREE.MeshStandardMaterial({ color: 0x0d0d0f, roughness: 0.9, side: THREE.DoubleSide });

  // ---------- loft de secciones superelípticas: s(y, ancho, delante, detrás, n) ----------
  const s = (y, w, fz, bz, n = 6, ytop = null) => ({ y, w, d: fz - bz, cz: (fz + bz) / 2, n, ytop });
  function seccion({ y, w, d, cz, n, ytop }) {
    const pts = [];
    for (let i = 0; i < N; i++) {
      const a = (i / N) * Math.PI * 2, c = Math.cos(a), sn = Math.sin(a);
      const x = Math.sign(c) * Math.pow(Math.abs(c), 2 / n) * (w / 2);
      const z = Math.sign(sn) * Math.pow(Math.abs(sn), 2 / n) * (d / 2) + cz;
      pts.push(new THREE.Vector3(x, ytop ? ytop(z) : y, z));
    }
    return pts;
  }
  function loft(secs, { tapaAbajo = true, tapaArriba = false } = {}) {
    const pos = [], idx = [];
    secs.forEach((sc) => sc.forEach((p) => pos.push(p.x, p.y, p.z)));
    for (let j = 0; j < secs.length - 1; j++) for (let i = 0; i < N; i++) {
      const a = j * N + i, b = j * N + ((i + 1) % N), c = (j + 1) * N + i, d = (j + 1) * N + ((i + 1) % N);
      idx.push(a, c, b, b, c, d);
    }
    const tapa = (k, arriba) => {
      const sc = secs[k], ci = pos.length / 3;
      pos.push(sc.reduce((t, p) => t + p.x, 0) / N, sc.reduce((t, p) => t + p.y, 0) / N, sc.reduce((t, p) => t + p.z, 0) / N);
      for (let i = 0; i < N; i++) { const a = k * N + i, b = k * N + ((i + 1) % N); if (arriba) idx.push(ci, a, b); else idx.push(ci, b, a); }
    };
    if (tapaAbajo) tapa(0, false);
    if (tapaArriba) tapa(secs.length - 1, true);
    const geo = new THREE.BufferGeometry();
    geo.setAttribute("position", new THREE.Float32BufferAttribute(pos, 3)); geo.setIndex(idx); geo.computeVertexNormals();
    return geo;
  }

  // ---------- cuerpo inferior con faldón ----------
  // La cara delantera está inclinada: abajo sobresale y arriba queda retrasada (≈21°).
  const frente = (y) => 0.195 - (y - 0.08) / 0.31 * 0.14;
  const INCL = Math.atan2(0.14, 0.31);
  const cuerpo = new THREE.Mesh(loft([
    s(0.026, 0.35, 0.205, -0.25, 4.6), s(0.07, 0.35, 0.205, -0.25, 4.6),   // faldón: sobresale delante
    s(0.078, 0.33, frente(0.078), -0.242, 4.4), s(0.2, 0.33, frente(0.2), -0.242, 4.4), s(0.31, 0.328, frente(0.31), -0.242, 4.4),
    s(0.36, 0.318, frente(0.36) - 0.008, -0.24, 4.2), s(0.388, 0.3, frente(0.388) - 0.022, -0.236, 4), s(0.402, 0.286, frente(0.402) - 0.04, -0.232, 3.8),
  ].map(seccion), { tapaArriba: true }), plastico);
  g.add(cuerpo);

  // ---------- cuello oscuro brillante entre cuerpo y tolva ----------
  g.add(new THREE.Mesh(loft([s(0.395, 0.298, 0.075, -0.236, 4.2), s(0.446, 0.298, 0.075, -0.236, 4.2)].map(seccion), { tapaArriba: true }), cuello));

  // ---------- tolva: vuela hacia delante, detrás casi vertical ----------
  const borde = (z) => 0.748 + (0.283 - z) / 0.553 * 0.016; // borde casi horizontal, algo más alto detrás
  // perfil de cuenco: la cara delantera barre en curva desde el cuello hasta el borde
  const tolvaExt = [];
  for (let k = 0; k <= 12; k++) {
    const t = k / 12, y = 0.442 + t * (0.742 - 0.442);
    const fz = 0.065 + 0.218 * (1 - Math.pow(1 - t, 2.3));
    const bz = -0.236 - 0.034 * (1 - Math.pow(1 - t, 3));
    const w = 0.29 + 0.087 * (1 - Math.pow(1 - t, 2.6));
    tolvaExt.push(s(y, w, fz, bz, 4 + t));
  }
  tolvaExt.push(s(0, 0.377, 0.283, -0.27, 5, borde));
  tolvaExt.forEach((x, i) => { tolvaExt[i] = seccion(x); });
  const mTolva = new THREE.Mesh(loft(tolvaExt), plastico);
  g.add(mTolva);
  const tolvaInt = [s(0, 0.353, 0.271, -0.258, 5, (z) => borde(z) - 0.002), s(0.56, 0.3, 0.17, -0.235, 4.5)].map(seccion);
  g.add(new THREE.Mesh(loft(tolvaInt, { tapaAbajo: false, tapaArriba: true }), new THREE.MeshStandardMaterial({ color: 0x141518, roughness: 0.85, side: THREE.BackSide })));
  // labio grueso del borde
  {
    const ext = tolvaExt[tolvaExt.length - 1], int = tolvaInt[0];
    const pts = ext.map((p, i) => new THREE.Vector3((p.x + int[i].x) / 2, p.y + 0.003, (p.z + int[i].z) / 2));
    g.add(new THREE.Mesh(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts, true), 240, 0.0125, 12, true), plastico));
    const lab = [], il = [];
    ext.forEach((p) => lab.push(p.x, p.y, p.z)); int.forEach((p) => lab.push(p.x, p.y, p.z));
    for (let i = 0; i < N; i++) { const a = i, b = (i + 1) % N, c = N + i, d = N + ((i + 1) % N); il.push(a, b, c, b, d, c); }
    const gl = new THREE.BufferGeometry(); gl.setAttribute("position", new THREE.Float32BufferAttribute(lab, 3)); gl.setIndex(il); gl.computeVertexNormals();
    g.add(new THREE.Mesh(gl, plastico));
  }

  // ---------- bolas: montón por encima del borde, como en las fotos ----------
  const fieltro = materialPelota(THREE);
  const RB = 0.0335, bolaGeo = new THREE.SphereGeometry(RB, 24, 16);
  const rnd = mulberry(11);
  const CZ = 0.001, W = 0.351 - 2 * RB, D = 0.518 - 2 * RB;
  const dentro = (x, z, w, d) => Math.pow(Math.abs(x) / (w / 2), 6) + Math.pow(Math.abs(z - CZ) / (d / 2), 6) <= 1;
  const capas = [{ dy: -0.03, f: 1, off: 0 }, { dy: 0.022, f: 0.82, off: 0.5 }, { dy: 0.072, f: 0.5, off: 0 }];
  const sx = 2 * RB * 1.02, sz = sx * 0.866;
  capas.forEach((c, ci) => {
    for (let iz = -9; iz <= 9; iz++) for (let ix = -7; ix <= 7; ix++) {
      const x = (ix + ((iz & 1) ? 0.5 : 0) + c.off) * sx, z = CZ + (iz + c.off) * sz;
      if (!dentro(x, z, W * c.f, D * c.f)) continue;
      if (ci > 0 && rnd() < 0.12) continue;
      const b = new THREE.Mesh(bolaGeo, fieltro);
      b.position.set(x + (rnd() - 0.5) * 0.005, borde(z) + c.dy + (rnd() - 0.5) * 0.008, z + (rnd() - 0.5) * 0.005);
      b.rotation.set(rnd() * 6, rnd() * 6, rnd() * 6); g.add(b);
    }
  });

  // ---------- paneles en relieve (calcomanías conformadas a la superficie) ----------
  // Las piezas reales tienen paneles algo más claros con canto marcado; se pintan en un
  // lienzo (relleno + borde con luz) y se proyectan sobre la tolva y el cuerpo.
  const panelTex = (dibujar, w = 1024, h = 1024) => {
    const c = document.createElement("canvas"); c.width = w; c.height = h;
    const x = c.getContext("2d"); dibujar(x, w, h);
    const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 8; return t;
  };
  const panelMat = (map) => grano(new THREE.MeshPhysicalMaterial({ map, transparent: true, roughness: 0.58, clearcoat: 0.2, clearcoatRoughness: 0.55, envMapIntensity: 1.8, polygonOffset: true, polygonOffsetFactor: -3, depthWrite: false }));
  const trazo = (x, camino, w) => {
    camino(); x.fillStyle = "rgba(30,31,34,0.85)"; x.fill();
    camino(); x.lineWidth = w; x.strokeStyle = "rgba(70,73,80,0.85)"; x.stroke();          // canto con luz
    x.save(); x.translate(w * 0.6, w * 0.8); camino(); x.lineWidth = w * 0.6; x.strokeStyle = "rgba(8,8,10,0.55)"; x.stroke(); x.restore(); // sombra del relieve
  };
  // lateral de la tolva: panel que sigue el contorno con un vértice redondeado abajo delante
  const texTolvaLado = panelTex((x, w, h) => {
    const camino = () => {
      x.beginPath(); x.moveTo(w * 0.06, h * 0.1); x.lineTo(w * 0.94, h * 0.1);
      x.quadraticCurveTo(w * 0.97, h * 0.1, w * 0.95, h * 0.2);
      x.bezierCurveTo(w * 0.9, h * 0.55, w * 0.82, h * 0.86, w * 0.6, h * 0.9);
      x.lineTo(w * 0.1, h * 0.9); x.quadraticCurveTo(w * 0.05, h * 0.9, w * 0.05, h * 0.8); x.lineTo(w * 0.04, h * 0.16);
      x.quadraticCurveTo(w * 0.04, h * 0.1, w * 0.06, h * 0.1); x.closePath();
    };
    trazo(x, camino, 10);
  });
  // lateral del cuerpo: panel grande con el canto superior curvo hacia delante
  const texCuerpoLado = panelTex((x, w, h) => {
    const camino = () => {
      x.beginPath(); x.moveTo(w * 0.08, h * 0.95); x.lineTo(w * 0.08, h * 0.12);
      x.quadraticCurveTo(w * 0.08, h * 0.05, w * 0.18, h * 0.05); x.lineTo(w * 0.66, h * 0.05);
      x.bezierCurveTo(w * 0.86, h * 0.06, w * 0.93, h * 0.3, w * 0.93, h * 0.55);
      x.lineTo(w * 0.93, h * 0.95); x.closePath();
    };
    trazo(x, camino, 9);
  });
  // frente de la tolva: panel con las tres ranuras con bolas a la vista
  const texTolvaFrente = panelTex((x, w, h) => {
    const camino = () => {
      x.beginPath(); x.moveTo(w * 0.1, h * 0.06); x.lineTo(w * 0.9, h * 0.06); x.quadraticCurveTo(w * 0.95, h * 0.06, w * 0.94, h * 0.16);
      x.bezierCurveTo(w * 0.9, h * 0.6, w * 0.78, h * 0.9, w * 0.5, h * 0.93);
      x.bezierCurveTo(w * 0.22, h * 0.9, w * 0.1, h * 0.6, w * 0.06, h * 0.16); x.quadraticCurveTo(w * 0.05, h * 0.06, w * 0.1, h * 0.06); x.closePath();
    };
    trazo(x, camino, 10);
    for (let k = 0; k < 3; k++) {             // ranuras inclinadas, cada una algo más corta
      const y0 = h * (0.24 + k * 0.17), x0 = w * (0.22 + k * 0.03), x1 = w * (0.78 - k * 0.03), r = h * 0.05;
      x.save(); x.beginPath(); x.roundRect(x0, y0, x1 - x0, h * 0.1, r); x.fillStyle = "#050506"; x.fill(); x.clip();
      for (let b = 0; b < 4; b++) {         // bolas detrás de la ranura
        const cx = x0 + (b + 0.5) * (x1 - x0) / 4 + (k % 2) * 12, cy = y0 + h * 0.085, R = h * 0.075;
        const gr = x.createRadialGradient(cx - R * 0.35, cy - R * 0.45, R * 0.1, cx, cy, R);
        gr.addColorStop(0, "#e8ff5a"); gr.addColorStop(0.6, "#b8dc1e"); gr.addColorStop(1, "#3c4a05");
        x.fillStyle = gr; x.beginPath(); x.arc(cx, cy, R, 0, Math.PI * 2); x.fill();
      }
      x.fillStyle = "rgba(0,0,0,0.55)"; x.fillRect(x0, y0, x1 - x0, h * 0.03); // sombra del canto superior
      x.restore();
    }
  });
  mTolva.updateMatrixWorld(true); cuerpo.updateMatrixWorld(true);
  const calco = (malla, pos, rotY, tam, tex, rotX = 0) => {
    const geo = new DecalGeometry(malla, pos, new THREE.Euler(rotX, rotY, 0, "YXZ"), tam);
    g.add(new THREE.Mesh(geo, panelMat(tex)));
  };
  for (const sd of [-1, 1]) {
    calco(mTolva, new THREE.Vector3(sd * 0.185, 0.615, -0.005), sd * Math.PI / 2, new THREE.Vector3(0.5, 0.29, 0.1), texTolvaLado);
    calco(cuerpo, new THREE.Vector3(sd * 0.165, 0.245, -0.03), sd * Math.PI / 2, new THREE.Vector3(0.4, 0.34, 0.06), texCuerpoLado);
  }
  calco(mTolva, new THREE.Vector3(0, 0.635, 0.262), 0, new THREE.Vector3(0.29, 0.22, 0.16), texTolvaFrente, -0.5);

  // ---------- logotipo en los dos laterales de la tolva ----------
  if (logo) {
    const mat = new THREE.MeshStandardMaterial({ map: logo, transparent: true, roughness: 0.5, metalness: 0.1, polygonOffset: true, polygonOffsetFactor: -6, depthWrite: false });
    const ancho = 0.25, alto = ancho * logo.image.height / logo.image.width;
    for (const sd of [-1, 1]) {
      const geo = new DecalGeometry(mTolva, new THREE.Vector3(sd * 0.185, 0.64, 0.01), new THREE.Euler(0, sd * Math.PI / 2, 0, "YXZ"), new THREE.Vector3(ancho, alto, 0.12));
      g.add(new THREE.Mesh(geo, mat));
    }
  }

  // ---------- boca de lanzamiento: hueco profundo en la cara inclinada, con marco ----------
  // El hueco se "abre" en el cuerpo con una máscara de profundidad: primero se pinta el
  // interior (paredes, fondo, rueda lanzadora), luego una máscara invisible con la forma
  // del hueco que tapa el cuerpo, y después el resto de la máquina.
  const bw = 0.2, bh = 0.285, br = 0.055, MARCO = 0.016, FONDO = 0.11;
  const yB = 0.24, zB = frente(yB);
  const boca = new THREE.Group(); boca.name = "boca";
  boca.position.set(0.0, yB, zB); boca.rotation.x = -INCL;
  const forma = new THREE.Shape(); rrect(forma, -bw / 2 - MARCO, -bh / 2 - MARCO, bw + 2 * MARCO, bh + 2 * MARCO, br + MARCO);
  const hueco = new THREE.Path(); rrect(hueco, -bw / 2, -bh / 2, bw, bh, br); forma.holes.push(hueco);
  const marco = new THREE.Mesh(new THREE.ExtrudeGeometry(forma, { depth: 0.006, bevelEnabled: true, bevelThickness: 0.006, bevelSize: 0.006, bevelSegments: 4, curveSegments: 24 }), plastico);
  marco.position.z = -0.002; boca.add(marco);
  const tunel = new THREE.Shape(); rrect(tunel, -bw / 2, -bh / 2, bw, bh, br);
  const paredMat = new THREE.MeshStandardMaterial({ color: 0x1a1b1e, roughness: 0.8, side: THREE.BackSide });
  const paredes = new THREE.Mesh(new THREE.ExtrudeGeometry(tunel, { depth: FONDO, bevelEnabled: false, curveSegments: 24 }), paredMat);
  paredes.position.z = -FONDO + 0.003; paredes.renderOrder = -3; boca.add(paredes);
  const fondo = new THREE.Mesh(new THREE.PlaneGeometry(bw, bh), negro); fondo.position.z = -FONDO + 0.004; fondo.renderOrder = -3; boca.add(fondo);
  const discoMat = new THREE.MeshStandardMaterial({ color: 0x202125, roughness: 0.5 });
  const disco = new THREE.Mesh(new THREE.CylinderGeometry(0.068, 0.068, 0.03, 48), discoMat);
  disco.rotation.x = Math.PI / 2; disco.position.set(0.02, 0.03, -FONDO + 0.03); disco.renderOrder = -3; boca.add(disco);
  const cubo = new THREE.Mesh(new THREE.CylinderGeometry(0.024, 0.024, 0.036, 24), new THREE.MeshStandardMaterial({ color: 0x0e0e10, roughness: 0.4 }));
  cubo.rotation.x = Math.PI / 2; cubo.position.copy(disco.position); cubo.position.z += 0.006; cubo.renderOrder = -3; boca.add(cubo);
  const rampa = new THREE.Mesh(new THREE.BoxGeometry(0.05, 0.06, 0.03), discoMat);
  rampa.position.set(-0.035, -0.08, -FONDO + 0.03); rampa.renderOrder = -3; boca.add(rampa);
  const mascara = new THREE.Mesh(new THREE.ShapeGeometry(tunel, 24), new THREE.MeshBasicMaterial({ colorWrite: false }));
  mascara.position.z = 0.012; mascara.renderOrder = -2; boca.add(mascara);
  g.add(boca);
  boca.updateMatrix();
  g.userData.salida = new THREE.Vector3(0, 0.03, 0.04).applyMatrix4(boca.matrix);
  g.userData.mascaras = [mascara]; // sin sombra: no debe tapar luz

  // ---------- ruedas traseras con radios y tapacubos metálico ----------
  for (const sd of [-1, 1]) {
    const r = new THREE.Group();
    const neum = new THREE.Mesh(new THREE.CylinderGeometry(0.09, 0.09, 0.046, 56), goma); neum.rotation.z = Math.PI / 2; r.add(neum);
    for (let k = 0; k < 30; k++) { // tacos del neumático
      const t = new THREE.Mesh(new THREE.BoxGeometry(0.044, 0.003, 0.008), goma);
      const a = (k / 22) * Math.PI * 2; t.position.set(0, Math.cos(a) * 0.0905, Math.sin(a) * 0.0905); t.rotation.x = -a; r.add(t);
    }
    const llanta = new THREE.Mesh(new THREE.CylinderGeometry(0.064, 0.064, 0.052, 40), new THREE.MeshStandardMaterial({ color: 0x0e0e0f, roughness: 0.5 }));
    llanta.rotation.z = Math.PI / 2; r.add(llanta);
    for (let k = 0; k < 6; k++) { // radios en relieve
      const rad = new THREE.Mesh(new THREE.BoxGeometry(0.006, 0.058, 0.011), new THREE.MeshStandardMaterial({ color: 0x1b1b1d, roughness: 0.45 }));
      rad.geometry.translate(0, 0.029, 0); rad.rotation.x = (k / 6) * Math.PI * 2; rad.position.x = sd * 0.027; r.add(rad);
    }
    const tapa = new THREE.Mesh(new THREE.CylinderGeometry(0.012, 0.012, 0.008, 20), metal); tapa.rotation.z = Math.PI / 2; tapa.position.x = sd * 0.03; r.add(tapa);
    r.position.set(sd * 0.2, 0.09, -0.2);
    g.add(r);
  }
  // ---------- patas delanteras de goma ----------
  for (const sd of [-1, 1]) {
    const pata = new THREE.Mesh(new THREE.CylinderGeometry(0.016, 0.022, 0.03, 24), goma);
    pata.position.set(sd * 0.135, 0.015, 0.15); g.add(pata);
  }
  // tornillos del faldón
  for (const [x, z] of [[-0.15, 0.193], [0.15, 0.193], [0.177, 0.12], [-0.177, 0.12], [0.177, -0.1], [-0.177, -0.1]]) {
    const t = new THREE.Mesh(new THREE.SphereGeometry(0.0035, 10, 8), metal); t.position.set(x, 0.05, z); g.add(t);
  }

  // ---------- asa trasera: aro plano que asoma sobre el borde, con su guía y cierre ----------
  const asaMat = grano(new THREE.MeshPhysicalMaterial({ color: 0x0f1012, roughness: 0.35, clearcoat: 0.5 }));
  const asaForma = new THREE.Shape(); rrect(asaForma, -0.09, 0, 0.18, 0.1, 0.03);
  const asaHueco = new THREE.Path(); rrect(asaHueco, -0.07, 0.0, 0.14, 0.078, 0.02); asaForma.holes.push(asaHueco);
  const asa = new THREE.Mesh(new THREE.ExtrudeGeometry(asaForma, { depth: 0.018, bevelEnabled: true, bevelThickness: 0.004, bevelSize: 0.004, bevelSegments: 3 }), asaMat);
  asa.position.set(0, 0.72, -0.288); g.add(asa);
  for (const sd of [-1, 1]) { const guia = new THREE.Mesh(new THREE.BoxGeometry(0.02, 0.3, 0.018), asaMat); guia.position.set(sd * 0.08, 0.6, -0.279); g.add(guia); }
  const cierre = new THREE.Mesh(new THREE.BoxGeometry(0.05, 0.06, 0.03), asaMat); cierre.position.set(0.12, 0.45, -0.25); g.add(cierre);

  g.traverse((o) => { if (o.isMesh) { o.castShadow = true; o.receiveShadow = true; } });
  mascara.castShadow = false; mascara.receiveShadow = false;
  return g;
}

function rrect(s, x, y, w, h, r) {
  s.moveTo(x + r, y); s.lineTo(x + w - r, y); s.quadraticCurveTo(x + w, y, x + w, y + r);
  s.lineTo(x + w, y + h - r); s.quadraticCurveTo(x + w, y + h, x + w - r, y + h);
  s.lineTo(x + r, y + h); s.quadraticCurveTo(x, y + h, x, y + h - r);
  s.lineTo(x, y + r); s.quadraticCurveTo(x, y, x + r, y);
}
export function mulberry(a) {
  return () => { a |= 0; a = (a + 0x6d2b79f5) | 0; let t = Math.imul(a ^ (a >>> 15), 1 | a); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
}
