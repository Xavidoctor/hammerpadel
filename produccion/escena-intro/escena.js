// Intro de portada (propuesta de Xavi, 29-12-2026), sin textos:
//   1. pista a oscuras, la máquina tenue en la misma posición que la foto actual
//      (de tres cuartos, con la boca hacia la derecha de la pantalla);
//   2. se encienden los focos por grupos (fondo y luego delante);
//   3. la máquina gira hasta mirar a la cámara;
//   4. lanza una bola hacia la pantalla, que la llena;
//   5. la cámara se asienta: ahí la web anima el titular (HTML, no va en el vídeo).
// Se renderiza a un vídeo que se reproduce una vez por tiempo, no con el scroll.
// Mismo modelo 3D de la máquina que la escena 2 (produccion/escena-2/maquina.js).
//
// Ejes como en la escena 2: X a lo ancho (10 m), Z a lo largo (20 m, red en z = 10), Y arriba.
// La cámara está en su fondo de pista mirando hacia +Z; su derecha es -X.
import * as THREE from "three";
import { RoomEnvironment } from "three/addons/environments/RoomEnvironment.js";
import { EffectComposer } from "three/addons/postprocessing/EffectComposer.js";
import { RenderPass } from "three/addons/postprocessing/RenderPass.js";
import { UnrealBloomPass } from "three/addons/postprocessing/UnrealBloomPass.js";
import { OutputPass } from "three/addons/postprocessing/OutputPass.js";
import { GTAOPass } from "three/addons/postprocessing/GTAOPass.js";
import { ShaderPass } from "three/addons/postprocessing/ShaderPass.js";
import { crearMaquina } from "../escena-2/maquina2.js";
import { materialPelota, texturaLogo } from "../escena-2/comun.js";
import { texturaCesped, texturaMalla, texturaRed } from "../escena-2/escena.js";

/** Duración y momentos clave en segundos. IMPACTO lo usa la web para sacar el titular. */
export const DURACION = 5.5;
export const T = {
  focosFondo: 0.5, focosDelante: 0.9,
  giro0: 1.35, giro1: 2.55,
  lanza: 2.75, IMPACTO: 3.55,
};
// Cámara: rodea la máquina desde un lado (ORBITA rad) hasta el frente mientras se
// encienden los focos; después de la bola sigue derivando muy despacio.
const ORBITA = 0.32;
const MAQ_Z = 3.4;
const R_BOLA = 0.0335;
const YAW0 = -2.05;      // boca hacia la derecha de la pantalla y algo hacia la cámara (como en la foto)
const YAW1 = -Math.PI;   // boca mirando a la cámara

const clamp = (v, a = 0, b = 1) => Math.min(b, Math.max(a, v));
const suave = (t) => { t = clamp(t); return t * t * (3 - 2 * t); };
const suave5 = (t) => { t = clamp(t); return t * t * t * (t * (t * 6 - 15) + 10); };
// LED que arranca: destello corto, un parpadeo y se asienta
function led(t, t0) {
  const x = (t - t0) / 0.06;
  if (x <= 0) return 0;
  if (x < 1) return x * 1.25;
  if (x < 1.6) return 0.35;
  if (x < 2.4) return 1.15;
  return 1 + 0.15 * Math.exp(-(x - 2.4) * 1.5);
}

export async function montar(canvas, w, h) {
  const r = new THREE.WebGLRenderer({ canvas, antialias: true, preserveDrawingBuffer: true });
  r.setSize(w, h, false);
  r.setPixelRatio(1);
  r.shadowMap.enabled = true;
  r.shadowMap.type = THREE.VSMShadowMap; // sombras suaves (penumbra variable con el desenfoque)
  r.toneMapping = THREE.ACESFilmicToneMapping;
  r.toneMappingExposure = 0.9;
  r.outputColorSpace = THREE.SRGBColorSpace;
  const vertical = h > w;

  const sc = new THREE.Scene();
  sc.background = new THREE.Color(0x020306);
  sc.fog = new THREE.FogExp2(0x03050b, 0.018); // bruma ligera: da profundidad y recoge la luz de los focos
  sc.environment = new THREE.PMREMGenerator(r).fromScene(new RoomEnvironment(), 0.04).texture;

  // ---------- pista (igual que la escena 2) ----------
  const [cesMap, cesBump] = texturaCesped(THREE);
  const suelo = new THREE.Mesh(new THREE.PlaneGeometry(10, 20),
    new THREE.MeshStandardMaterial({ color: 0xffffff, map: cesMap, bumpMap: cesBump, bumpScale: 1.4, roughness: 0.93 }));
  suelo.rotation.x = -Math.PI / 2; suelo.position.set(0, 0, 10); suelo.receiveShadow = true; sc.add(suelo);
  const fuera = new THREE.Mesh(new THREE.PlaneGeometry(60, 70), new THREE.MeshStandardMaterial({ color: 0x0b0d12, roughness: 0.95 }));
  fuera.rotation.x = -Math.PI / 2; fuera.position.set(0, -0.004, 10); fuera.receiveShadow = true; sc.add(fuera);
  const lineaMat = new THREE.MeshStandardMaterial({ color: 0xf4f6fa, roughness: 0.75 });
  const linea = (x1, z1, x2, z2) => {
    const L = Math.hypot(x2 - x1, z2 - z1);
    const m = new THREE.Mesh(new THREE.PlaneGeometry(x1 === x2 ? 0.05 : L, x1 === x2 ? L : 0.05), lineaMat);
    m.rotation.x = -Math.PI / 2; m.position.set((x1 + x2) / 2, 0.003, (z1 + z2) / 2); m.receiveShadow = true; sc.add(m);
  };
  linea(-5, 3.05, 5, 3.05); linea(-5, 16.95, 5, 16.95); linea(0, 3.05, 0, 16.95);
  linea(0, 0, 0, 0.2); linea(0, 19.8, 0, 20);

  const red = new THREE.Mesh(new THREE.PlaneGeometry(10, 0.8), new THREE.MeshStandardMaterial({ map: texturaRed(THREE), transparent: true, alphaTest: 0.04, side: THREE.DoubleSide, roughness: 0.9 }));
  red.position.set(0, 0.47, 10); red.castShadow = true; sc.add(red);
  const curvaCinta = new THREE.CatmullRomCurve3(Array.from({ length: 21 }, (_, k) => { const x = -5 + k * 0.5; return new THREE.Vector3(x, 0.88 + 0.04 * (x / 5) ** 2, 10); }));
  sc.add(new THREE.Mesh(new THREE.TubeGeometry(curvaCinta, 80, 0.02, 8), lineaMat));
  const perfil = new THREE.MeshStandardMaterial({ color: 0x1a1d22, roughness: 0.45, metalness: 0.7 });
  for (const sx of [-1, 1]) { const p = new THREE.Mesh(new THREE.BoxGeometry(0.08, 1.0, 0.08), perfil); p.position.set(sx * 5.06, 0.5, 10); sc.add(p); }

  const cristal = new THREE.MeshPhysicalMaterial({ color: 0xa9bbd9, transparent: true, opacity: 0.1, roughness: 0.04, metalness: 0, envMapIntensity: 3, specularIntensity: 1, side: THREE.DoubleSide, depthWrite: false });
  const panel = (ancho, alto, x, z, ry) => {
    const m = new THREE.Mesh(new THREE.PlaneGeometry(ancho - 0.02, alto), cristal); m.position.set(x, alto / 2, z); m.rotation.y = ry; m.renderOrder = 2; sc.add(m);
  };
  const mallaTex = texturaMalla(THREE);
  const malla = (ancho, alto, x, y0, z, ry) => {
    const t = mallaTex.clone(); t.needsUpdate = true; t.repeat.set(ancho * 1.25, alto * 1.25);
    const m = new THREE.Mesh(new THREE.PlaneGeometry(ancho, alto), new THREE.MeshStandardMaterial({ map: t, transparent: true, alphaTest: 0.2, side: THREE.DoubleSide, color: 0x8b93a1, roughness: 0.5, metalness: 0.6 }));
    m.position.set(x, y0 + alto / 2, z); m.rotation.y = ry; sc.add(m);
  };
  for (const x of [-3.75, -1.25, 1.25, 3.75]) panel(2.5, 3, x, 20, 0); // solo el fondo lejano: la cámara está en el cercano
  malla(10, 1, 0, 3, 20, 0);
  for (const sx of [-1, 1]) for (const [z0, z1, alto] of [[0, 2, 3], [2, 4, 2], [16, 18, 2], [18, 20, 3]]) {
    panel(z1 - z0, alto, sx * 5, (z0 + z1) / 2, Math.PI / 2);
    malla(z1 - z0, 4 - alto, sx * 5, alto, (z0 + z1) / 2, Math.PI / 2);
  }
  for (const sx of [-1, 1]) { malla(5, 4, sx * 5, 0, 6.5, Math.PI / 2); malla(5, 4, sx * 5, 0, 13.5, Math.PI / 2); }
  for (const z of [2, 4, 9, 11, 16, 18, 20]) for (const sx of [-1, 1]) { const p = new THREE.Mesh(new THREE.BoxGeometry(0.08, 4, 0.08), perfil); p.position.set(sx * 5.04, 2, z); sc.add(p); }
  for (const sx of [-1, 1]) { const v = new THREE.Mesh(new THREE.BoxGeometry(0.06, 0.06, 20.1), perfil); v.position.set(sx * 5.04, 4, 10); sc.add(v); }
  { const v = new THREE.Mesh(new THREE.BoxGeometry(10.1, 0.06, 0.06), perfil); v.position.set(0, 4, 20); sc.add(v); }

  // ---------- focos: 4 postes con 2 proyectores LED; se encienden por grupos ----------
  const hemi = new THREE.HemisphereLight(0x9fb6ff, 0x0b1020, 0.22); sc.add(hemi);
  const carcasa = new THREE.MeshStandardMaterial({ color: 0x22252b, roughness: 0.4, metalness: 0.8 });
  const grupos = { fondo: { leds: [], luces: [] }, delante: { leds: [], luces: [] } };
  [[-5.35, 5], [5.35, 5], [-5.35, 15], [5.35, 15]].forEach(([x, z]) => {
    const gr = z > 10 ? grupos.fondo : grupos.delante;
    const poste = new THREE.Mesh(new THREE.CylinderGeometry(0.05, 0.07, 6.6, 12), carcasa); poste.position.set(x, 3.3, z); sc.add(poste);
    for (const dz of [-0.35, 0.35]) {
      const g = new THREE.Group(); g.position.set(x * 0.97, 6.55, z + dz); g.rotation.z = Math.sign(x) * 0.6;
      g.add(new THREE.Mesh(new THREE.BoxGeometry(0.5, 0.07, 0.42), carcasa));
      const ledMat = new THREE.MeshStandardMaterial({ color: 0x111111, emissive: 0xf4f7ff, emissiveIntensity: 0 });
      const l = new THREE.Mesh(new THREE.PlaneGeometry(0.44, 0.36), ledMat); l.rotation.x = Math.PI / 2; l.position.y = -0.037; g.add(l);
      gr.leds.push(ledMat); sc.add(g);
    }
    const L = new THREE.SpotLight(0xf3f6ff, 0, 34, 1.0, 0.75, 1.5);
    L.position.set(x * 0.97, 6.5, z); L.target.position.set(-x * 0.2, 0, z + (z < 10 ? 1.5 : -1.5));
    L.castShadow = true; L.shadow.mapSize.set(2048, 2048); L.shadow.bias = -0.0002; L.shadow.normalBias = 0.01; L.shadow.radius = 9; L.shadow.blurSamples = 16;
    sc.add(L, L.target); gr.luces.push(L);
    // haz volumétrico: cono aditivo que se desvanece a lo largo y por los bordes
    const desde = L.position.clone(), hasta = L.target.position.clone();
    const largo = desde.distanceTo(hasta) * 1.05;
    const haz = new THREE.Mesh(new THREE.ConeGeometry(Math.tan(0.62) * largo, largo, 48, 1, true), new THREE.ShaderMaterial({
      uniforms: { k: { value: 0 }, color: { value: new THREE.Color(0xdfe8ff) } },
      vertexShader: `varying vec3 vN; varying vec3 vV; varying float vY;
        void main() { vY = (position.y / ${largo.toFixed(3)}) + 0.5; vec4 mv = modelViewMatrix * vec4(position, 1.0);
          vN = normalize(normalMatrix * normal); vV = normalize(-mv.xyz); gl_Position = projectionMatrix * mv; }`,
      fragmentShader: `uniform float k; uniform vec3 color; varying vec3 vN; varying vec3 vV; varying float vY;
        void main() { float borde = pow(abs(dot(normalize(vN), normalize(vV))), 2.2);
          float largo = pow(vY, 1.6); gl_FragColor = vec4(color * k * 0.03 * borde * largo, 1.0); }`,
      transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide, fog: false,
    }));
    haz.position.copy(desde).add(hasta).multiplyScalar(0.5);
    haz.quaternion.setFromUnitVectors(new THREE.Vector3(0, -1, 0), hasta.clone().sub(desde).normalize());
    haz.position.copy(desde).add(hasta.clone().sub(desde).normalize().multiplyScalar(largo / 2));
    sc.add(haz); gr.haces = gr.haces || []; gr.haces.push(haz.material);
  });
  // polvo en suspensión: solo se ve dentro de los haces (lo ilumina la luz que pasa)
  const nPolvo = 500, posPolvo = new Float32Array(nPolvo * 3), rp = (() => { let a = 99; return () => ((a = (a * 16807) % 2147483647) / 2147483647); })();
  for (let i = 0; i < nPolvo; i++) { posPolvo[i * 3] = (rp() - 0.5) * 10; posPolvo[i * 3 + 1] = rp() * 5.5; posPolvo[i * 3 + 2] = 1 + rp() * 16; }
  const geoPolvo = new THREE.BufferGeometry(); geoPolvo.setAttribute("position", new THREE.BufferAttribute(posPolvo, 3));
  const matPolvo = new THREE.PointsMaterial({ color: 0xdfe8ff, size: vertical ? 0.008 : 0.007, transparent: true, opacity: 0, depthWrite: false, blending: THREE.AdditiveBlending });
  const polvo = new THREE.Points(geoPolvo, matPolvo); sc.add(polvo);

  // ---------- máquina (logo como la real: solo HAMMER) ----------
  const logo = await texturaLogo(THREE, "/public/marca/hammer-logo.svg", "#c9ccd1", "");
  const maq = crearMaquina(THREE, { logo });
  maq.position.set(0, 0, MAQ_Z); maq.rotation.y = YAW0;
  maq.traverse((o) => { if (o.isMesh) o.castShadow = true; });
  sc.add(maq);
  // luz tenue sobre la máquina desde el primer fotograma (se intuye su silueta a oscuras)
  const tenue = new THREE.SpotLight(0xbcd0ff, 1.6, 5, 0.22, 0.9, 1.5);
  tenue.position.set(-0.9, 2.6, MAQ_Z - 1.4); tenue.target.position.set(0, 0.45, MAQ_Z); sc.add(tenue, tenue.target);
  const clave = new THREE.SpotLight(0xe8eeff, 0, 6, 0.6, 0.8, 1.5);
  clave.position.set(1.0, 2.0, MAQ_Z - 2.0); clave.target.position.set(0, 0.45, MAQ_Z); sc.add(clave, clave.target);
  // contraluz: recorta la silueta de la máquina contra el fondo cuando ya hay luz
  const contra = new THREE.SpotLight(0xcfdcff, 0, 7, 0.5, 0.7, 1.5);
  contra.position.set(0.4, 2.3, MAQ_Z + 2.6); contra.target.position.set(0, 0.55, MAQ_Z); sc.add(contra, contra.target);
  // destello en la boca al lanzar
  const fogonazo = new THREE.PointLight(0xe6ff7a, 0, 1.6, 2); sc.add(fogonazo);

  // ---------- bola ----------
  const bola = new THREE.Mesh(new THREE.SphereGeometry(R_BOLA, 48, 32), materialPelota(THREE));
  bola.visible = false; sc.add(bola);

  // ---------- cámara: a la altura de la tolva, desde el fondo, como la foto ----------
  const cam = new THREE.PerspectiveCamera(vertical ? 58 : 38, w / h, 0.005, 120);
  const C0 = vertical ? new THREE.Vector3(0, 1.0, 1.35) : new THREE.Vector3(0, 1.1, 0.2);
  const C1 = vertical ? new THREE.Vector3(0, 1.1, 0.65) : new THREE.Vector3(0, 1.02, 0.55); // leve avance tipo dron
  const mira0 = new THREE.Vector3(0, vertical ? 0.55 : 0.62, 8);
  const mira1 = new THREE.Vector3(0, vertical ? 1.6 : 0.56, 8);

  const rt = new THREE.WebGLRenderTarget(w, h, { type: THREE.HalfFloatType, samples: 4 });
  const comp = new EffectComposer(r, rt);
  comp.setPixelRatio(1); comp.setSize(w, h);
  comp.addPass(new RenderPass(sc, cam));
  // oclusión ambiental (rincones, bajo la máquina, entre las bolas)
  const ao = new GTAOPass(sc, cam, w, h);
  ao.updateGtaoMaterial({ radius: 0.35, distanceExponent: 1.4, thickness: 1.2, scale: 1, samples: 16 });
  ao.updatePdMaterial({ lumaPhi: 10, depthPhi: 2, normalPhi: 3, radius: 6, rings: 2, samples: 16 });
  ao.blendIntensity = 0.9;
  comp.addPass(ao);
  const bloom = new UnrealBloomPass(new THREE.Vector2(w, h), 0.55, 0.65, 1.6);
  comp.addPass(bloom);
  comp.addPass(new OutputPass());
  // gradación de color: sombras frías, luces algo cálidas, contraste suave y viñeta
  comp.addPass(new ShaderPass({
    uniforms: { tDiffuse: { value: null }, vin: { value: vertical ? 0.32 : 0.4 } },
    vertexShader: "varying vec2 vUv; void main(){ vUv = uv; gl_Position = projectionMatrix * modelViewMatrix * vec4(position,1.0); }",
    fragmentShader: `uniform sampler2D tDiffuse; uniform float vin; varying vec2 vUv;
      void main() {
        vec3 c = texture2D(tDiffuse, vUv).rgb;
        float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
        c = mix(c, c * vec3(0.92, 1.0, 1.1), 1.0 - smoothstep(0.0, 0.45, l));     // sombras hacia azul
        c = mix(c, c * vec3(1.05, 1.02, 0.95), smoothstep(0.5, 1.0, l));          // luces algo cálidas
        c = (c - 0.5) * 1.06 + 0.5;                                               // contraste
        c = mix(vec3(l), c, 1.08);                                                // saturación
        vec2 d = vUv - 0.5; c *= 1.0 - vin * smoothstep(0.25, 0.85, length(d * vec2(1.0, 0.85)));
        gl_FragColor = vec4(clamp(c, 0.0, 1.0), 1.0);
      }`,
  }));

  const salidaLocal = maq.userData.salida.clone();
  const tmp = new THREE.Vector3();
  const EJE_Y = new THREE.Vector3(0, 1, 0);

  function fotograma(p) {
    const t = clamp(p) * DURACION;
    // focos
    const kf = led(t, T.focosFondo), kd = led(t, T.focosDelante);
    for (const [gr, k] of [[grupos.fondo, kf], [grupos.delante, kd]]) {
      gr.leds.forEach((m) => { m.emissiveIntensity = 6 * k; });
      gr.luces.forEach((L) => { L.intensity = 46 * k; });
      (gr.haces || []).forEach((m) => { m.uniforms.k.value = k; });
    }
    matPolvo.opacity = 0.2 * Math.min(1, Math.max(kf, kd));
    polvo.position.set(Math.sin(t * 0.3) * 0.08, t * 0.025, t * 0.04);
    const amb = Math.max(kf, kd) > 0 ? clamp((t - T.focosFondo) / 0.8) : 0;
    hemi.intensity = 0.005 + 0.2 * amb;
    sc.environmentIntensity = 0.008 + 0.14 * amb;
    clave.intensity = 9 * clamp((t - T.focosDelante) / 0.5);
    contra.intensity = 10 * clamp((t - T.focosFondo) / 0.6);
    tenue.intensity = 1.6 * (1 - 0.6 * amb);

    // giro de la máquina hacia la cámara, con peso: amago hacia atrás, pasa un poco y se asienta
    const ug = clamp((t - T.giro0) / (T.giro1 - T.giro0));
    const amago = -0.06 * Math.sin(clamp(ug / 0.18) * Math.PI);
    const pasa = 0.07 * Math.sin(clamp((ug - 0.7) / 0.3) * Math.PI) * (ug > 0.7 ? 1 : 0);
    maq.rotation.y = YAW0 + (YAW1 - YAW0) * (suave5(ug) + pasa) + amago * (YAW1 - YAW0);
    // pequeño retroceso al disparar
    const tr = t - T.lanza;
    const retro = tr > 0 && tr < 0.35 ? Math.sin((tr / 0.35) * Math.PI) * Math.exp(-tr * 6) : 0;
    maq.position.z = MAQ_Z + 0.012 * retro;

    // cámara: avance suave + arco alrededor de la máquina (todo el encuadre gira en torno a ella)
    const kc = suave(t / DURACION);
    cam.position.lerpVectors(C0, C1, kc);
    tmp.lerpVectors(mira0, mira1, kc);
    const ang = ORBITA * (1 - suave(t / T.giro1)) - 0.05 * suave((t - T.IMPACTO) / (DURACION - T.IMPACTO));
    const piv = new THREE.Vector3(0, 0, MAQ_Z);
    cam.position.sub(piv).applyAxisAngle(EJE_Y, ang).add(piv);
    tmp.sub(piv).applyAxisAngle(EJE_Y, ang).add(piv);
    cam.position.y -= 0.18 * (1 - suave(t / T.giro1)); // arranca más bajo y sube
    // tras el impacto, un temblor corto que se apaga
    const ti = t - T.IMPACTO;
    if (ti > 0) { const a = 0.012 * Math.exp(-ti * 7); cam.position.x += Math.sin(ti * 70) * a; cam.position.y += Math.cos(ti * 55) * a * 0.6; }
    cam.lookAt(tmp);
    cam.aspect = w / h; cam.updateProjectionMatrix();

    // bola: sale de la boca y viaja hasta la cámara (llena la pantalla justo en el impacto)
    maq.updateMatrixWorld(true);
    const o = salidaLocal.clone().applyMatrix4(maq.matrixWorld);
    fogonazo.position.copy(o).add(new THREE.Vector3(0, 0, -0.08));
    fogonazo.intensity = tr > 0 ? 1.4 * Math.exp(-tr * 14) : 0;
    const dur = T.IMPACTO - T.lanza;
    if (tr > 0 && tr < dur) {
      const u = 1 - Math.pow(1 - tr / dur, 1.8); // sale rápida y frena al llegar: cámara lenta antes del golpe
      const dest = cam.position.clone().add(new THREE.Vector3(0, -0.01, 0));
      const pos = o.clone().lerp(dest, u);
      pos.y += Math.sin(u * Math.PI) * 0.18; // arco ligero
      // a menos de ~6 cm de la cámara la bola ya llena la pantalla: se queda ahí
      const d = pos.distanceTo(cam.position);
      if (d < 0.06) pos.copy(cam.position).add(tmp.clone().sub(cam.position).normalize().multiplyScalar(0.06));
      bola.position.copy(pos);
      bola.rotation.x = -tr * 30; bola.rotation.z = tr * 7;
      bola.visible = true;
    } else bola.visible = false;

    comp.render();
    return { t };
  }
  return { fotograma };
}
