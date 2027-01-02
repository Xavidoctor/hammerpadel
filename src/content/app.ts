/**
 * App de la máquina.
 * [CONFIRMADO] por Xavi (14/11/2026): se llamaba «HammerPadel Control»; desde el 27/12/2026 se llama «2train Hammer». Es gratis, para
 * iPhone y Android, se conecta a la máquina por Bluetooth y es la forma de controlarla
 * (también en las sesiones de alquiler). Series preparadas para jugar solo y
 * para grupos de hasta 4 personas; personalizables; se preparan antes de llegar a la pista.
 * [CONFIRMADO] Xavi (28/12/2026): nombres iguales en app, reloj, panel y web.
 *   Bola = un lanzamiento. Serie = secuencia de bolas que se repite (cada vuelta, una «repetición»).
 *   Entreno = cola de series del día («Mi entreno»). «Sesión» = solo la reserva de alquiler.
 *   En la app: «Series preparadas», «Mis series», «Crear serie», «Mi entreno».
 * [PENDIENTE] enlaces de descarga y capturas reales.
 */
export const app = {
  nombre: "2train Hammer",
  lema: "Prepara tu entreno en casa. En la pista, solo entrena.",
  datos: ["Gratis", "iPhone y Android", "Bluetooth"],
  plataformasTexto: "Gratis para iPhone y Android",
  conexionTexto: "Se conecta a la máquina por Bluetooth",
  puntos: [
    { t: "Controla la máquina", d: "Desde el móvil, por Bluetooth. También en las sesiones de alquiler." },
    { t: "Series preparadas", d: "Para entrenar solo o en grupo, de hasta 4 personas." },
    { t: "Crea tus series", d: "Crea series bola a bola con «Crear serie» y guárdalas en «Mis series»." },
    { t: "Tu entreno, listo antes de llegar", d: "Pon en cola las series del día en «Mi entreno» antes de ir a la pista y no pierdas tiempo allí." },
  ],
  pendiente: "Enlaces de descarga: próximamente.",
} as const;
