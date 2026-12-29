/**
 * Motor del visor 3D de la tienda. Se importa de forma diferida (solo cuando el
 * usuario pulsa «Ver en 3D»), así Three.js no pesa en la carga de la página.
 *
 * Dibuja bajo demanda: solo hay bucle de animación mientras el modelo gira solo
 * o tiene inercia, y se para fuera de pantalla o con la pestaña oculta.
 */
import {
  ACESFilmicToneMapping, Box3, DirectionalLight, Group, Mesh, PerspectiveCamera, PMREMGenerator,
  Scene, Sphere, SRGBColorSpace, Vector3, WebGLRenderer, type Material, type Texture,
} from "three";
import { GLTFLoader } from "three/addons/loaders/GLTFLoader.js";
import { RoomEnvironment } from "three/addons/environments/RoomEnvironment.js";
import { MeshoptDecoder } from "three/addons/libs/meshopt_decoder.module.js";

export type Visor = {
  girar: (dYaw: number, dPitch?: number) => void;
  zoom: (factor: number) => void;
  restablecer: () => void;
  setAuto: (activo: boolean) => void;
  destruir: () => void;
};

const YAW0 = -0.5, PITCH0 = 0.1;

export async function montarVisor(
  lienzo: HTMLCanvasElement,
  src: string,
  { autoGiro, alInteractuar }: { autoGiro: boolean; alInteractuar?: () => void },
): Promise<Visor> {
  const renderer = new WebGLRenderer({ canvas: lienzo, antialias: true, alpha: true, powerPreference: "high-performance" });
  renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 2));
  renderer.outputColorSpace = SRGBColorSpace;
  renderer.toneMapping = ACESFilmicToneMapping;
  renderer.toneMappingExposure = 1.0;

  const scene = new Scene();
  const pmrem = new PMREMGenerator(renderer);
  const entorno = pmrem.fromScene(new RoomEnvironment(), 0.04).texture;
  scene.environment = entorno;
  scene.environmentIntensity = 0.9;
  const camera = new PerspectiveCamera(28, 1, 0.005, 20);
  // luces fijas respecto a la cámara: el artículo gira como en un plató
  const key = new DirectionalLight("#ffffff", 2.2); key.position.set(-0.6, 1.2, 1);
  const rim = new DirectionalLight("#9fb4ff", 1.4); rim.position.set(1, 0.5, -1.2);
  scene.add(key, rim);

  const loader = new GLTFLoader().setMeshoptDecoder(MeshoptDecoder);
  const gltf = await loader.loadAsync(src);
  const modelo = gltf.scene;
  const pivote = new Group();
  const caja = new Box3().setFromObject(modelo);
  modelo.position.sub(caja.getCenter(new Vector3()));
  pivote.add(modelo);
  scene.add(pivote);
  const radio = caja.getBoundingSphere(new Sphere()).radius;

  let yaw = YAW0, pitch = PITCH0, zoomF = 1;
  let vYaw = 0, auto = autoGiro, raf = 0, visible = true, ultimo = 0;

  const encuadrar = () => {
    const w = lienzo.clientWidth || 1, h = lienzo.clientHeight || 1;
    renderer.setSize(w, h, false);
    camera.aspect = w / h;
    const fovV = (camera.fov * Math.PI) / 180;
    const fovH = 2 * Math.atan(Math.tan(fovV / 2) * camera.aspect);
    const dist = (radio / Math.sin(Math.min(fovV, fovH) / 2)) * 1.06 / zoomF;
    // el artículo queda algo más alto para no taparse con la barra de mandos
    const dy = -radio * 0.1 / zoomF;
    camera.position.set(0, dy, dist);
    camera.lookAt(0, dy, 0);
    camera.updateProjectionMatrix();
  };
  const pintar = () => {
    pivote.rotation.set(pitch, yaw, 0, "XYZ");
    renderer.render(scene, camera);
  };
  const bucle = (t: number) => {
    raf = 0;
    const dt = ultimo ? Math.min(0.05, (t - ultimo) / 1000) : 0.016;
    ultimo = t;
    if (auto) yaw += dt * 0.45;
    if (Math.abs(vYaw) > 0.0005) { yaw += vYaw; vYaw *= 0.92; } else vYaw = 0;
    pintar();
    if ((auto || vYaw) && visible) raf = requestAnimationFrame(bucle);
    else ultimo = 0;
  };
  const pedir = () => { if (!raf && visible) raf = requestAnimationFrame(bucle); };

  encuadrar(); pintar(); pedir();

  // arrastrar para girar; en táctil solo horizontal (el gesto vertical sigue haciendo scroll)
  let arrastre: { x: number; y: number; id: number; tactil: boolean } | null = null;
  const abajo = (e: PointerEvent) => {
    arrastre = { x: e.clientX, y: e.clientY, id: e.pointerId, tactil: e.pointerType === "touch" };
    lienzo.setPointerCapture(e.pointerId);
    auto = false; vYaw = 0; alInteractuar?.();
  };
  const mover = (e: PointerEvent) => {
    if (!arrastre || e.pointerId !== arrastre.id) return;
    const dx = e.clientX - arrastre.x, dy = e.clientY - arrastre.y;
    arrastre.x = e.clientX; arrastre.y = e.clientY;
    vYaw = dx * 0.009; yaw += vYaw;
    if (!arrastre.tactil) pitch = Math.max(-1.2, Math.min(1.2, pitch + dy * 0.006));
    pintar();
  };
  const arriba = (e: PointerEvent) => {
    if (!arrastre || e.pointerId !== arrastre.id) return;
    arrastre = null; pedir();
  };
  const dobleClic = () => { zoomF = zoomF > 1.2 ? 1 : 2.2; encuadrar(); pintar(); };
  lienzo.addEventListener("pointerdown", abajo);
  lienzo.addEventListener("pointermove", mover);
  lienzo.addEventListener("pointerup", arriba);
  lienzo.addEventListener("pointercancel", arriba);
  lienzo.addEventListener("dblclick", dobleClic);

  const ro = new ResizeObserver(() => { encuadrar(); pintar(); });
  ro.observe(lienzo);
  const io = new IntersectionObserver(([e]) => { visible = e.isIntersecting; if (visible) pedir(); });
  io.observe(lienzo);
  const vis = () => { visible = document.visibilityState === "visible"; if (visible) pedir(); };
  document.addEventListener("visibilitychange", vis);

  return {
    girar(dYaw, dPitch = 0) { auto = false; yaw += dYaw; pitch = Math.max(-1.2, Math.min(1.2, pitch + dPitch)); pintar(); },
    zoom(f) { zoomF = Math.max(0.8, Math.min(3.5, zoomF * f)); encuadrar(); pintar(); },
    restablecer() { yaw = YAW0; pitch = PITCH0; zoomF = 1; vYaw = 0; encuadrar(); pintar(); },
    setAuto(a) { auto = a; if (a) pedir(); },
    destruir() {
      cancelAnimationFrame(raf);
      ro.disconnect(); io.disconnect();
      document.removeEventListener("visibilitychange", vis);
      lienzo.removeEventListener("pointerdown", abajo);
      lienzo.removeEventListener("pointermove", mover);
      lienzo.removeEventListener("pointerup", arriba);
      lienzo.removeEventListener("pointercancel", arriba);
      lienzo.removeEventListener("dblclick", dobleClic);
      modelo.traverse((o) => {
        const m = o as Mesh;
        if (!m.isMesh) return;
        m.geometry.dispose();
        for (const mt of ([] as Material[]).concat(m.material)) {
          for (const v of Object.values(mt)) if ((v as Texture)?.isTexture) (v as Texture).dispose();
          mt.dispose();
        }
      });
      entorno.dispose(); pmrem.dispose(); renderer.dispose();
    },
  };
}
