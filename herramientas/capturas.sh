#!/usr/bin/env bash
# Instala el APK en el emulador de Wear OS, recorre las pantallas en modo demo y hace capturas.
set -u
APK="$1"
SALIDA="$2"
mkdir -p "$SALIDA"
n=0

foto() {
  n=$((n + 1))
  sleep 1.5
  adb exec-out screencap -p > "$SALIDA/$(printf '%02d' $n)-$1.png"
}

tocar() {
  for intento in 1 2 3 4 5 6 7; do
    adb shell uiautomator dump /sdcard/u.xml >/dev/null 2>&1
    adb pull /sdcard/u.xml /tmp/u.xml >/dev/null 2>&1
    if pos=$(python3 herramientas/tocar.py /tmp/u.xml "$1"); then
      adb shell input tap $pos
      sleep 1.2
      return 0
    fi
    if [ $intento -le 3 ]; then
      adb shell input swipe 227 330 227 130 300   # baja la lista y vuelve a buscar
    else
      adb shell input swipe 227 200 227 400 300   # sube la lista
    fi
    sleep 0.8
  done
  echo "No encuentro: $1"
  cp /tmp/u.xml "$SALIDA/error-$(echo "$1" | tr ' /' '__').xml" 2>/dev/null
  adb exec-out screencap -p > "$SALIDA/error-$(echo "$1" | tr ' /' '__').png"
  return 1
}

rafaga() {
  for k in 1 2 3 4 5 6; do
    adb exec-out screencap -p > "$SALIDA/vuelo-$1-$k.png"
    sleep 0.15
  done
}

deslizar() { adb shell input swipe 60 227 400 227 250; sleep 1.2; }

atras() { adb shell input keyevent KEYCODE_BACK; sleep 1; }

# Espera a que el reloj termine de arrancar y se salta el asistente inicial.
adb wait-for-device
until [ "$(adb shell getprop sys.boot_completed | tr -d '\r')" = "1" ]; do sleep 2; done
adb shell settings put global device_provisioned 1
adb shell settings put secure user_setup_complete 1
adb shell am broadcast -a com.google.android.clockwork.action.TEST_MODE >/dev/null 2>&1
adb shell settings put system screen_off_timeout 1800000
adb shell svc power stayon true
sleep 40
adb shell input keyevent KEYCODE_WAKEUP

adb install -r "$APK"
for intento in 1 2 3 4 5 6; do
  adb shell am start -W -n com.hammertechsports.reloj/.MainActivity
  sleep 6
  if adb shell dumpsys activity activities | grep -q "topResumedActivity.*hammertechsports"; then break; fi
  echo "La app aún no está delante (intento $intento)"
  adb shell input keyevent KEYCODE_BACK
  sleep 10
done
foto inicio
tocar "Entrenar"; foto entrenar
tocar "Series preparadas"; foto deporte
tocar "Pádel"; foto nivel
tocar "Intermedio"; foto lista-preparados
tocar "Derecha y revés de fondo"; foto detalle
rafaga padel
tocar "Duración: 15 min"; foto duraciones
tocar "30 min"; foto detalle-30
tocar "Añadir a mi entreno"; foto detalle-anadida
atras
tocar "Volea de derecha y revés"; tocar "Añadir a mi entreno"
deslizar; foto tras-deslizar
atras; atras; atras
tocar "Mi entreno"; foto mi-entreno
tocar "Lanzar entreno"; sleep 6; foto en-curso
atras; foto en-pausa
atras; sleep 3
tocar "Ajustar"; foto ajustes
tocar "Subir Velocidad"; foto ajustes-velocidad
tocar "Volver"
tocar "Siguiente repetición"
tocar "Parar"; foto parado
tocar "Seguir"; sleep 2; foto seguir-tras-parar
tocar "Parar"
tocar "Terminar"; sleep 2; foto fin
tocar "Hecho"
tocar "Entrenar"
tocar "Entreno rápido"
tocar "Tenis"; foto rapido-modalidad
tocar "Dobles"; tocar "Avanzado"; foto rapido-objetivo
atras; atras; atras; atras
tocar "Mis series"; foto mis-series
tocar "Tenis: cruzados"; sleep 1; foto detalle-tenis
rafaga tenis
atras; atras; atras
tocar "Disparo único"; tocar "Lanzar una bola"; foto disparo-unico
atras
tocar "Avisar de una avería"; foto averia
tocar "Se atasca la bola"; foto averia-enviada
ls -la "$SALIDA"
