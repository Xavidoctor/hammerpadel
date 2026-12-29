# 2TRAIN Reloj para Apple Watch (prototipo)

App de Apple Watch para controlar la máquina Hammer X MAX desde la muñeca a través de la app
2TRAIN del iPhone. Es la versión de Apple del reloj Wear OS (rama `claude/project-thread-t7kv9z`)
y usa **los mismos mensajes**.

Estado: modo demo (series de ejemplo y máquina simulada). Compila y se prueba en el simulador de
watchOS en GitHub Actions, sin Mac ni cuenta de Apple. Aún no hay 2TRAIN para iPhone, así que no se
conecta a nada real.

## Qué hay

| Carpeta | Qué es |
|---|---|
| `RelojCore/` | Núcleo en Swift sin interfaz: mensajes, control del entreno, «Parar», cola de «Mi entreno» y modo demo. `swift test` funciona también en Linux. |
| `App/` | Pantallas en SwiftUI (las mismas que en Wear OS) y el enlace con el iPhone por WatchConnectivity. Proyecto de Xcode generado con XcodeGen (`project.yml`). |
| `contrato/ejemplos/` | Un JSON por mensaje y por orden. Es el contrato común con 2TRAIN y con el reloj Wear OS. |
| `contrato/futuro/` | Mensajes de versiones futuras: el reloj debe leerlos sin fallar. |
| `docs/ARQUITECTURA.md` | Cómo está hecho para que los cambios de 2TRAIN no obliguen a reescribirlo. |

## Probar

- Núcleo: `cd RelojCore && swift test`.
- Capturas: pestaña **Actions** → «Reloj Apple Watch», o la release `apple-watch-prototipo`.
- En un Mac: `brew install xcodegen && cd App && xcodegen generate && open Reloj2Train.xcodeproj`.

Instalar en un Apple Watch real necesita la cuenta de Apple Developer y que exista 2TRAIN para
iPhone (el reloj se instala con ella).
