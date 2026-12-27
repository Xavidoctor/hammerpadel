/**
 * App de la máquina.
 * [CONFIRMADO] por Xavi (14/11/2026): se llamaba «HammerPadel Control»; desde el 27/12/2026 se llama «2train Hammer». Es gratis, para
 * iPhone y Android, se conecta a la máquina por Bluetooth y es la forma de controlarla
 * (también en las sesiones de alquiler). Entrenamientos preparados para jugar solo y
 * para grupos de hasta 4 personas; personalizables; se preparan antes de llegar a la pista.
 * [PENDIENTE] enlaces de descarga y capturas reales.
 */
export const app = {
  nombre: "2train Hammer",
  lema: "Prepara el entrenamiento en casa. En la pista, solo entrena.",
  datos: ["Gratis", "iPhone y Android", "Bluetooth"],
  plataformasTexto: "Gratis para iPhone y Android",
  conexionTexto: "Se conecta a la máquina por Bluetooth",
  puntos: [
    { t: "Controla la máquina", d: "Desde el móvil, por Bluetooth. También en las sesiones de alquiler." },
    { t: "Entrenamientos preparados", d: "Para entrenar solo o en grupo, de hasta 4 personas." },
    { t: "A tu medida", d: "Personaliza cada entrenamiento a tu gusto." },
    { t: "Listo antes de llegar", d: "Prepara la sesión antes de ir a la pista y no pierdas tiempo allí." },
  ],
  pendiente: "Enlaces de descarga: próximamente.",
} as const;
