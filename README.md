# 2train Reloj (prototipo Wear OS)

App de reloj para controlar la máquina Hammer X MAX desde la muñeca mientras el móvil
graba con Hammer Vision. Prototipo para Galaxy Watch 5 (Wear OS 3 o superior).

En el reloj está todo salvo crear series:

- Elegir y lanzar: entreno rápido (deporte, individuales o dobles en tenis, nivel y objetivo),
  series preparadas (deporte, nivel, duración) y mis series. Cada serie muestra una pista pequeña
  con la animación de a dónde irá cada bola.
- «Mi entreno»: cola de series que se lanzan una detrás de otra.
- Durante el entreno: bola, repetición y serie, efecto y velocidad, pausar y seguir, parar (para al
  primer toque y luego pregunta seguir o terminar), siguiente repetición, ajustar velocidad y tiempo entre bolas, tiempo restante.
- Disparo único, estado de la máquina (batería, bloqueada sin reserva) y avisar de una avería.
- Vibra al pausar, al cambiar de repetición o de serie y al terminar. Pantalla siempre encendida durante
  el entreno.
- **Deslizar a la derecha: volver** a la pantalla anterior (en el entreno vuelve al inicio sin
  parar la máquina; en el inicio cierra la app).
- **Botón de abajo del reloj (atrás): pausa y sigue** durante el entreno.

Sin la app 2train conectada funciona en **modo demo**: entrenos de ejemplo y máquina simulada,
sin mover nada real. Los mensajes con 2train están en [docs/PROTOCOLO-RELOJ.md](docs/PROTOCOLO-RELOJ.md).

## Instalar en el Galaxy Watch 5

1. Descarga el APK: en GitHub, pestaña **Actions** → «APK del reloj» → la última ejecución en
   verde → **2train-reloj-debug** (zip con `app-debug.apk`).
2. En el reloj: Ajustes → Información del reloj → Información de software → toca
   **Versión de software** 5 veces (se activan las opciones de desarrollador).
3. Ajustes → Opciones de desarrollador → activa **Depuración ADB** y **Depuración por Wi-Fi**.
   Reloj y PC en la misma Wi-Fi. Apunta la IP y el puerto que salen.
4. En el PC (con `adb`, el mismo que usas para el APK de 2train):

   ```
   adb pair IP:PUERTO_DE_EMPAREJAR      (código de emparejamiento que muestra el reloj)
   adb connect IP:PUERTO
   adb -s IP:PUERTO install -r app-debug.apk
   ```

5. Busca **2train Reloj** en las apps del reloj.

Si al actualizar dice que la firma no coincide: `adb uninstall com.hammertechsports.reloj` y
vuelve a instalar (cada compilación automática firma con una clave de prueba distinta).

## Compilar en local

Android Studio o `./gradlew assembleDebug` con el SDK de Android. Salida:
`app/build/outputs/apk/debug/app-debug.apk`.
