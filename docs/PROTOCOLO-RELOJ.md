# Mensajes entre el reloj y 2train

El reloj **no habla con la máquina**. Habla con la app 2train del móvil, que es la que
tiene el Bluetooth de la máquina, la reserva y la cuenta. Así la regla «sin reserva la
máquina no funciona» sigue en un solo sitio.

```
Reloj  ──órdenes──▶  App 2train (móvil)  ──Bluetooth──▶  Hammer X MAX
       ◀─estado────                      ◀────────────
```

Los mensajes son JSON en UTF-8 y son **iguales para todos los relojes**. Solo cambia el
transporte:

| Reloj | Transporte | Estado |
|---|---|---|
| Wear OS (Galaxy Watch, Pixel Watch…) | Capa de datos de Wear OS, `MessageClient`, rutas de abajo | Reloj hecho (prototipo). Falta la parte del móvil |
| Apple Watch | WatchConnectivity (`sendMessage`), con la ruta en el campo `ruta` | Por hacer |
| Reloj propio Hammer | Bluetooth GATT, una característica de escritura y otra de avisos | Por hacer |

## Rutas

| Ruta | Sentido | Para qué |
|---|---|---|
| `/2train/reloj/hola` | reloj → móvil | El reloj se ha abierto: el móvil responde con catálogo, máquina y estado |
| `/2train/reloj/orden` | reloj → móvil | Una orden (ver abajo) |
| `/2train/reloj/catalogo` | móvil → reloj | Rutinas y entrenos preparados disponibles |
| `/2train/reloj/maquina` | móvil → reloj | Máquina conectada, batería y si está bloqueada |
| `/2train/reloj/estado` | móvil → reloj | Estado del entreno. Enviar al cambiar algo y una vez por segundo mientras dure |

Todos llevan `"v": 1` (versión) y `"tipo"`.

## Órdenes (reloj → móvil)

```json
{ "v": 1, "tipo": "orden", "orden": "pausar", "seq": 12 }
```

`seq` sube en cada orden; el móvil puede ignorar una repetida.

| `orden` | Campos extra | Qué hace el móvil |
|---|---|---|
| `lanzar` | `entrenoId`, `minutos` (opcional, en preparados) | Empieza ese entreno, si hay reserva |
| `pausar` / `seguir` | | Pausa o reanuda |
| `parar` | | Termina el entreno |
| `siguiente` | | Salta a la siguiente serie |
| `ajustar_velocidad` | `cambio` (+1 / -1) | Sube o baja la velocidad de todas las bolas, de 1 a 10 |
| `ajustar_ritmo` | `cambioS` (+0.5 / -0.5) | Cambia el tiempo entre bolas, de 1,5 a 8 s |
| `disparo_unico` | `efecto`, `velocidad` | Lanza una sola bola |
| `averia` | `mensaje`, `gravedad` (`baja`, `media`, `alta`) | Crea el evento `averia` del panel (ver EVENTOS-APP.md) |

Crear o editar entrenos **no** está en el reloj: se hace en el móvil.

## Catálogo (móvil → reloj)

```json
{
  "v": 1, "tipo": "catalogo",
  "rutinas": [
    { "id": "r-41", "nombre": "Mi rutina de fondo", "deporte": "padel", "series": 2,
      "golpes": [ { "zona": "Fondo · revés", "efecto": "Liftado", "velocidad": 4, "segundos": 3 } ] }
  ],
  "preparados": [
    { "id": "p-fondo-dr", "nombre": "Derecha y revés de fondo", "deporte": "padel",
      "nivel": "intermedio", "categoria": "Fondo de pista", "duraciones": [10, 20, 30, 45],
      "golpes": [ ... ] }
  ]
}
```

`deporte`: `padel` o `tenis`. `nivel`: `iniciacion`, `intermedio` o `avanzado`.
En tenis, el reloj pregunta individuales o dobles en el entreno rápido; de momento solo filtra
por deporte y nivel.

## Máquina (móvil → reloj)

```json
{ "v": 1, "tipo": "maquina", "nombre": "Hammer 3", "conectada": true, "bateria": 80, "bloqueada": false }
```

`bloqueada: true` cuando es de alquiler y no hay reserva activa: el reloj no deja lanzar.

## Estado (móvil → reloj)

```json
{
  "v": 1, "tipo": "estado",
  "estado": "en_marcha",
  "nombre": "Derecha y revés de fondo", "deporte": "padel",
  "bolaEnSerie": 4, "bolasPorSerie": 10, "serie": 2, "series": 25,
  "bolasLanzadas": 14,
  "golpe": { "zona": "Fondo · derecha", "efecto": "Cortado", "velocidad": 6, "segundos": 2.5 },
  "siguiente": { "zona": "Fondo · revés", "efecto": "Cortado", "velocidad": 6, "segundos": 2.5 },
  "transcurridoS": 95, "restanteS": 1105
}
```

`estado`: `sin_entreno`, `en_marcha`, `en_pausa` o `terminado`.

## Seguridad

- La parada del reloj es una ayuda, **no un paro de emergencia**.
- Si el reloj pierde el móvil, la máquina sigue según 2train. Pendiente de decidir: ¿2train
  pausa sola si deja de ver el reloj unos segundos?
