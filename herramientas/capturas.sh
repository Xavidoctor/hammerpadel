#!/usr/bin/env bash
# Compila la app del reloj para el simulador de watchOS y hace una captura de cada pantalla.
# Uso (en un Mac con Xcode o en GitHub Actions): bash herramientas/capturas.sh salida/
set -euo pipefail
SALIDA="${1:-capturas}"
mkdir -p "$SALIDA"
SALIDA="$(cd "$SALIDA" && pwd)"
RAIZ="$(cd "$(dirname "$0")/.." && pwd)"
ID_APP=com.hammertechsports.reloj.watch

# Reloj más reciente disponible en el simulador.
RUNTIME=$(xcrun simctl list runtimes -j | python3 -c "import json,sys; r=[x for x in json.load(sys.stdin)['runtimes'] if x['platform']=='watchOS' and x['isAvailable']]; print(r[-1]['identifier'])")
TIPO=$(xcrun simctl list devicetypes -j | python3 -c "import json,sys; t=[x for x in json.load(sys.stdin)['devicetypes'] if 'Apple Watch' in x['name']]; m=[x for x in t if '46mm' in x['name']] or [x for x in t if '45mm' in x['name']] or t; print(m[-1]['identifier'])")
echo "Simulador: $TIPO con $RUNTIME"
DISPOSITIVO=$(xcrun simctl create "Reloj 2TRAIN" "$TIPO" "$RUNTIME")
xcrun simctl boot "$DISPOSITIVO"

cd "$RAIZ/App"
xcodegen generate
xcodebuild -project Reloj2Train.xcodeproj -scheme Reloj2Train -configuration Debug \
  -destination "id=$DISPOSITIVO" -derivedDataPath "$RAIZ/build" \
  CODE_SIGNING_ALLOWED=NO build | tail -n 30
APP=$(find "$RAIZ/build/Build/Products" -name "Reloj2Train.app" -path "*watchsimulator*" | head -1)
xcrun simctl install "$DISPOSITIVO" "$APP"
# Pantalla de la hora limpia, como en las capturas de la App Store.
xcrun simctl status_bar "$DISPOSITIVO" override --time "10:09" || true

FALLOS=""
for p in inicio conectado sin-conexion entrenar preparadas detalle detalle-tenis mientreno encurso ajustes parar fin una-bola averia partido partido-curso real real-propuesta vision resumen voz recuadro vision-guardando historial historial-detalle ajustes-reloj permiso inicio-en encurso-en; do
  xcrun simctl terminate "$DISPOSITIVO" "$ID_APP" >/dev/null 2>&1 || true
  sleep 1
  abierta=no
  for intento in 1 2 3; do
    if xcrun simctl launch "$DISPOSITIVO" "$ID_APP" -captura "$p" >/dev/null; then abierta=si; break; fi
    echo "No se abrió ($p, intento $intento); reintento"
    sleep 3
  done
  if [ "$abierta" = no ]; then FALLOS="$FALLOS $p"; continue; fi
  sleep 4
  xcrun simctl io "$DISPOSITIVO" screenshot "$SALIDA/$p.png" >/dev/null
  echo "Captura: $p"
done
# Si la app se cerró sola, guardar el informe para verlo.
for informe in $(find ~/Library/Logs/DiagnosticReports -name "Reloj2Train*" -newer "$APP" 2>/dev/null); do
  cp "$informe" "$SALIDA/"
  echo "=== Informe de cierre: $informe"; head -c 6000 "$informe"; echo
done
xcrun simctl shutdown "$DISPOSITIVO" || true
if [ -n "$FALLOS" ]; then echo "Pantallas sin captura:$FALLOS"; exit 1; fi
