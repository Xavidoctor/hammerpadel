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
  for intento in 1 2 3 4; do
    adb shell uiautomator dump /sdcard/u.xml >/dev/null 2>&1
    adb pull /sdcard/u.xml /tmp/u.xml >/dev/null 2>&1
    if pos=$(python3 herramientas/tocar.py /tmp/u.xml "$1"); then
      adb shell input tap $pos
      sleep 1.2
      return 0
    fi
    adb shell input swipe 200 330 200 130 300   # baja la lista y vuelve a buscar
    sleep 0.8
  done
  echo "No encuentro: $1"
  adb exec-out screencap -p > "$SALIDA/error-$(echo "$1" | tr ' /' '__').png"
  return 1
}

atras() { adb shell input keyevent KEYCODE_BACK; sleep 1; }

adb install -r "$APK"
adb shell am start -n com.hammertechsports.reloj/.MainActivity
sleep 6
foto inicio
tocar "Entrenar"; foto entrenar
tocar "Entrenos preparados"; foto deporte
tocar "Pádel"; foto nivel
tocar "Intermedio"; foto lista-preparados
tocar "Derecha y revés de fondo"; foto detalle
tocar "Lanzar ahora"; sleep 6; foto en-curso
atras; foto en-pausa
atras; sleep 3
tocar "Ajustar"; foto ajustes
tocar "Subir Velocidad"; foto ajustes-velocidad
tocar "Volver"
tocar "Parar"; foto confirmar-parar
tocar "Sí, parar"; sleep 2; foto fin
tocar "Hecho"
tocar "Entrenar"
tocar "Entreno rápido"
tocar "Tenis"; foto rapido-modalidad
tocar "Dobles"; tocar "Avanzado"; foto rapido-objetivo
atras; atras; atras; atras; atras
tocar "Mis rutinas"; foto mis-rutinas
atras; atras
tocar "Disparo único"; tocar "Lanzar una bola"; foto disparo-unico
atras
tocar "Avisar de una avería"; foto averia
tocar "Se atasca la bola"; foto averia-enviada
ls -la "$SALIDA"
