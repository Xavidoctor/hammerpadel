# Cómo está hecho (y por qué no habrá que reescribirlo)

2TRAIN sigue cambiando. El reloj de Apple se ha hecho para que esos cambios se **añadan**, no se
rehagan.

## 1. Un solo protocolo, el de 2TRAIN

El reloj no inventa mensajes: usa el JSON de `PROTOCOLO-RELOJ.md`, el mismo que Wear OS. Las órdenes
son el mismo vocabulario que la «Sesión compartida» (`pausar`, `seguir`, `parar`, `lanzar`...).

## 2. Lectura tolerante

- Campo desconocido: se ignora y se guarda en `crudo` (así una pantalla nueva puede usarlo sin
  cambiar el lector).
- Campo que falta: valor por defecto.
- Tipo de mensaje desconocido: `.desconocido`, sin error.
- `v` mayor que 1: se lee igual.
- Estado desconocido (por ejemplo `calibrando`): «sin entreno», nunca un fallo.

## 3. Contrato con pruebas

`contrato/ejemplos/` tiene un JSON por mensaje. Las pruebas comparan cada orden del reloj con su
ejemplo y avisan si 2TRAIN añade una orden nueva. La idea es que 2TRAIN y Wear OS pasen las mismas
pruebas con los mismos archivos.

## 4. Capas separadas

```
App (SwiftUI)  ──▶  RelojCore: ControlReloj, Protocolo, SesionDemo  ──▶  Transporte
                                                                         ├─ EnlaceWatch (WatchConnectivity)
                                                                         └─ TransporteDePrueba (pruebas)
```

- La lógica (qué hace «Parar», cuándo se abre el entreno, la cola) está en `RelojCore`, sin interfaz,
  y es una copia fiel de `ControlEntreno.kt` de Wear OS.
- La interfaz solo pinta lo que dice el núcleo.
- El transporte es una interfaz: cambiar WatchConnectivity por Bluetooth (reloj propio) no toca nada más.

## 5. WatchConnectivity

Cada mensaje va en un sobre `{ "ruta": "/2train/reloj/...", "json": "<el JSON de siempre>" }`.
El catálogo y la máquina pueden llegar como *application context* (vale el último aunque el reloj
estuviera cerrado). Las **órdenes solo salen si el iPhone está al alcance**: nunca se dejan en cola,
para que un «seguir» viejo no llegue tarde a la máquina.

Propuesta para el protocolo (pendiente de 2TRAIN): el saludo del reloj lleva
`{"tipo":"hola","reloj":"apple_watch","capacidades":[...]}` para que 2TRAIN sepa qué entiende cada reloj.

## 6. Al unirlo con 2TRAIN para iPhone

- Este proyecto pasa a ser el *target* de reloj dentro del proyecto iOS de 2TRAIN (mismo equipo de
  firma; el identificador del reloj empieza por el de la app del iPhone).
- En el iPhone, 2TRAIN necesita un plugin de WatchConnectivity con la misma interfaz JS que el plugin
  `RelojWear`, para que `src/store/reloj.js` no cambie.
- Pendiente: el protocolo actual del reloj 0.6.0 (Partido real, Hammer Vision, entrenador, resumen,
  «Guardar para la próxima»), que está en el PC de Xavi. Se añadirá como pantallas nuevas sobre este núcleo.
