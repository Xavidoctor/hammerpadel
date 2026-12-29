import SwiftUI
import RelojCore

/// Navegación: la pila de pantallas vive en ControlReloj (núcleo) y NavigationStack la sigue.
/// Así el comportamiento (qué pasa al volver, al parar o al terminar) es el mismo que en Wear OS.
struct Raiz: View {
    @EnvironmentObject var m: ModeloReloj

    var body: some View {
        NavigationStack(path: m.camino) {
            Inicio()
                .navigationDestination(for: Pantalla.self) { p in
                    PantallaDe(p).environmentObject(m)
                }
        }
        .background(Tema.fondo)
    }
}

struct PantallaDe: View {
    let p: Pantalla
    init(_ p: Pantalla) { self.p = p }

    var body: some View {
        switch p {
        case .inicio: Inicio()
        case .entrenar: Entrenar()
        case .misSeries: MisSeries()
        case .miEntreno: MiEntreno()
        case let .preparadas(deporte, nivel): Preparadas(deporte: deporte, nivel: nivel)
        case let .rapido(deporte, modalidad, nivel): Rapido(deporte: deporte, modalidad: modalidad, nivel: nivel)
        case let .detalle(id, rapido): Detalle(serieId: id, rapido: rapido)
        case let .elegirDuracion(id): ElegirDuracion(serieId: id)
        case .enCurso: EnCurso()
        case .ajustes: Ajustes()
        case .confirmarParar: ConfirmarParar()
        case .fin: Fin()
        case .disparoUnico: DisparoUnico()
        case .averia: Averia()
        case let .averiaEnviada(alMovil): AveriaEnviada(alMovil: alMovil)
        }
    }
}

// MARK: - Inicio

struct Inicio: View {
    @EnvironmentObject var m: ModeloReloj

    var body: some View {
        let c = m.control
        let mq = c.maquina
        List {
            VStack(spacing: 2) {
                Text("2TRAIN").font(.system(size: 20, weight: .black)).foregroundStyle(Tema.acento)
                Text(mq.conectada ? "\(mq.nombre)\(mq.bateria.map { " · ≈\($0) %" } ?? "")" : "Sin máquina")
                    .font(.system(size: 12)).foregroundStyle(Tema.tinta)
                Text(c.conMovil ? "Conectado a 2TRAIN" : "Modo demo, sin iPhone")
                    .font(.system(size: 11)).foregroundStyle(Tema.tintaSuave)
            }
            .frame(maxWidth: .infinity)
            .listRowBackground(Color.clear)

            if mq.bloqueada {
                Opcion(texto: "Máquina bloqueada", detalle: "Hace falta una reserva activa", activa: false) {}
            }
            if c.estado.estado.activo {
                Opcion(texto: "Volver al entreno", detalle: c.estado.nombre, principal: true) { c.ir(.enCurso) }
            } else {
                Opcion(texto: "Entrenar", detalle: "Rápido, series o mi entreno", principal: true) { c.ir(.entrenar) }
            }
            Opcion(texto: "Disparo único", detalle: "Lanza bolas una a una") { c.ir(.disparoUnico) }
            Opcion(texto: "Avisar de una avería") { c.ir(.averia) }
        }
    }
}

struct Entrenar: View {
    @EnvironmentObject var m: ModeloReloj

    var body: some View {
        let c = m.control
        let n = c.cola.count
        List {
            Opcion(texto: "Entreno rápido", detalle: "Elige nivel y objetivo") { c.ir(.rapido(deporte: nil, modalidad: nil, nivel: nil)) }
            Opcion(texto: "Mi entreno", detalle: n == 0 ? "Tu cola de series está vacía" : "\(n) \(n == 1 ? "serie" : "series") en cola") { c.ir(.miEntreno) }
            Opcion(texto: "Series preparadas", detalle: "Por nivel y tipo de golpe") { c.ir(.preparadas(deporte: nil, nivel: nil)) }
            Opcion(texto: "Mis series", detalle: "Las que creaste en el móvil") { c.ir(.misSeries) }
        }
        .navigationTitle("Entrenar")
    }
}

// MARK: - Elegir serie

struct MisSeries: View {
    @EnvironmentObject var m: ModeloReloj

    var body: some View {
        let c = m.control
        List {
            if c.catalogo.mias.isEmpty {
                Nota("Crea tus series en la app 2TRAIN y aparecerán aquí.")
            }
            ForEach(c.catalogo.mias, id: \.id) { s in
                Opcion(texto: s.nombre, detalle: "\(s.deporte.texto) · \(s.golpes.count) bolas × \(s.repeticiones)") {
                    c.ir(.detalle(serieId: s.id, rapido: false))
                }
            }
        }
        .navigationTitle("Mis series")
    }
}

struct MiEntreno: View {
    @EnvironmentObject var m: ModeloReloj

    var body: some View {
        let c = m.control
        let bloqueada = c.maquina.bloqueada
        List {
            if c.cola.isEmpty {
                Nota("Abre una serie y toca «Añadir a mi entreno». Se lanzarán una detrás de otra.")
            } else {
                Opcion(texto: bloqueada ? "Máquina bloqueada" : "Lanzar entreno",
                       detalle: bloqueada ? "Hace falta una reserva activa" : "\(c.cola.count) series seguidas",
                       principal: !bloqueada, activa: !bloqueada) { c.lanzarEntreno() }
                ForEach(Array(c.cola.enumerated()), id: \.offset) { i, item in
                    let s = c.buscar(item.serieId)
                    let detalle = (item.minutos.map { "\($0) min" } ?? s.map { "\($0.golpes.count) bolas × \($0.repeticiones)" } ?? "")
                        + (i > 0 ? " · toca para subir" : "")
                    Opcion(texto: "\(i + 1). \(s?.nombre ?? "Serie no disponible")", detalle: detalle) { c.subirEnCola(i) }
                }
                Opcion(texto: "Quitar la última") { c.quitarDeCola(c.cola.count - 1) }
                Opcion(texto: "Vaciar") { c.vaciarCola() }
            }
        }
        .navigationTitle("Mi entreno")
    }
}

struct Preparadas: View {
    @EnvironmentObject var m: ModeloReloj
    let deporte: Deporte?
    let nivel: Nivel?

    var body: some View {
        let c = m.control
        if let deporte, let nivel {
            ListaSeries(titulo: "\(deporte.texto) · \(nivel.texto)",
                        series: c.catalogo.preparadas.filter { $0.deporte == deporte && $0.nivel == nivel }) {
                c.ir(.detalle(serieId: $0.id, rapido: false))
            }
        } else if let deporte {
            ElegirNivel(titulo: "Series preparadas") { c.ir(.preparadas(deporte: deporte, nivel: $0)) }
        } else {
            ElegirDeporte(titulo: "Series preparadas") { c.ir(.preparadas(deporte: $0, nivel: nil)) }
        }
    }
}

struct Rapido: View {
    @EnvironmentObject var m: ModeloReloj
    let deporte: Deporte?
    let modalidad: Modalidad?
    let nivel: Nivel?

    var body: some View {
        let c = m.control
        if deporte == nil {
            ElegirDeporte(titulo: "Entreno rápido") { c.ir(.rapido(deporte: $0, modalidad: nil, nivel: nil)) }
        } else if deporte == .tenis && modalidad == nil {
            List {
                ForEach(Modalidad.allCases, id: \.self) { mo in
                    Opcion(texto: mo.texto, detalle: mo.detalle) { c.ir(.rapido(deporte: deporte, modalidad: mo, nivel: nil)) }
                }
            }
            .navigationTitle("¿Individuales o dobles?")
        } else if nivel == nil {
            ElegirNivel(titulo: "Entreno rápido") { c.ir(.rapido(deporte: deporte, modalidad: modalidad, nivel: $0)) }
        } else {
            let delDeporte = c.catalogo.preparadas.filter { $0.deporte == deporte }
            let deNivel = delDeporte.filter { $0.nivel == nivel }
            ListaSeries(titulo: "¿Qué trabajamos?", series: deNivel.isEmpty ? delDeporte : deNivel) {
                c.ir(.detalle(serieId: $0.id, rapido: true))
            }
        }
    }
}

struct ElegirDeporte: View {
    let titulo: String
    let elegir: (Deporte) -> Void
    var body: some View {
        List { ForEach(Deporte.allCases, id: \.self) { d in Opcion(texto: d.texto) { elegir(d) } } }
            .navigationTitle(titulo)
    }
}

struct ElegirNivel: View {
    let titulo: String
    let elegir: (Nivel) -> Void
    private let detalle: [Nivel: String] = [
        .iniciacion: "Aprendiendo los golpes", .intermedio: "Juegas con regularidad", .avanzado: "Compites o juegas mucho",
    ]
    var body: some View {
        List { ForEach(Nivel.allCases, id: \.self) { n in Opcion(texto: n.texto, detalle: detalle[n]) { elegir(n) } } }
            .navigationTitle(titulo)
    }
}

struct ListaSeries: View {
    let titulo: String
    let series: [Serie]
    let abrir: (Serie) -> Void
    var body: some View {
        List {
            if series.isEmpty { Nota("No hay series para esta elección.") }
            ForEach(series, id: \.id) { s in Opcion(texto: s.nombre, detalle: s.categoria ?? "\(s.golpes.count) bolas") { abrir(s) } }
        }
        .navigationTitle(titulo)
    }
}

struct Detalle: View {
    @EnvironmentObject var m: ModeloReloj
    let serieId: String
    let rapido: Bool
    @State private var anadida = false

    var body: some View {
        let c = m.control
        if let s = c.buscar(serieId) {
            let minutos = c.minutos(de: s)
            let bloqueada = c.maquina.bloqueada
            List {
                VStack(spacing: 4) {
                    Text(s.nombre).font(.system(size: 15, weight: .bold)).foregroundStyle(Tema.tinta).multilineTextAlignment(.center)
                    Text([s.deporte.texto, s.nivel?.texto].compactMap { $0 }.joined(separator: " · "))
                        .font(.system(size: 11)).foregroundStyle(Tema.tintaSuave)
                    VistaPrevia(serie: s)
                }
                .frame(maxWidth: .infinity)
                .listRowBackground(Color.clear)
                if let minutos {
                    Opcion(texto: "Duración: \(minutos) min", detalle: "Toca para cambiar") { c.ir(.elegirDuracion(serieId: s.id)) }
                } else {
                    Nota("\(s.golpes.count) bolas × \(s.repeticiones) repeticiones")
                }
                Opcion(texto: bloqueada ? "Máquina bloqueada" : "Lanzar ahora",
                       detalle: bloqueada ? "Hace falta una reserva activa" : nil,
                       principal: !bloqueada, activa: !bloqueada) { c.lanzar(s, minutos: minutos) }
                Opcion(texto: anadida ? "Añadida a mi entreno" : "Añadir a mi entreno",
                       detalle: anadida ? "Toca para añadirla otra vez" : "Se lanza en cola con otras series") {
                    c.anadirACola(s, minutos: minutos)
                    anadida = true
                }
                ForEach(Array(s.golpes.enumerated()), id: \.offset) { i, g in
                    Nota("\(i + 1). \(g.zona)\n\(g.efecto) · vel. \(g.velocidad) · \(textoSegundos(g.segundos))")
                }
            }
        } else {
            List { Nota("Esta serie ya no está en el móvil.") }
        }
    }
}

/// Como en 2TRAIN: «¿Cuánto tiempo tienes?». La serie se repite hasta llenar ese tiempo.
struct ElegirDuracion: View {
    @EnvironmentObject var m: ModeloReloj
    let serieId: String

    var body: some View {
        let c = m.control
        if let s = c.buscar(serieId) {
            let actual = c.minutos(de: s)
            List {
                ForEach(s.duraciones, id: \.self) { mi in
                    Opcion(texto: "\(mi) min", detalle: mi == actual ? "Elegido" : nil, principal: mi == actual) {
                        c.elegirMinutos(s, mi)
                        c.volver()
                    }
                }
                Nota("La serie se repite hasta llenar ese tiempo. Puedes pararla cuando quieras.")
            }
            .navigationTitle("¿Cuánto tiempo tienes?")
        }
    }
}

/// Pista con la serie en bucle, para ver a dónde irá cada bola antes de lanzarla.
struct VistaPrevia: View {
    let serie: Serie
    @State private var bola = 0

    var body: some View {
        if !serie.golpes.isEmpty {
            let i = bola % serie.golpes.count
            let g = serie.golpes[i]
            HStack(spacing: 8) {
                MiniPista(deporte: serie.deporte, golpe: g,
                          siguiente: serie.golpes.count > 1 ? serie.golpes[(i + 1) % serie.golpes.count] : nil,
                          numeroBola: bola, enMarcha: true)
                    .frame(width: 50, height: 96)
                VStack(alignment: .leading, spacing: 1) {
                    Text("BOLA \(i + 1)/\(serie.golpes.count)").font(.system(size: 11, weight: .bold)).foregroundStyle(Tema.acento)
                    Text(g.zona).font(.system(size: 12, weight: .semibold)).foregroundStyle(Tema.tinta).lineLimit(2)
                    Text("\(g.efecto) · vel. \(g.velocidad)").font(.system(size: 11)).foregroundStyle(Tema.tintaSuave)
                    Text(textoSegundos(g.segundos)).font(.system(size: 11)).foregroundStyle(Tema.tintaSuave)
                }
            }
            .task(id: serie.id) {
                while !Task.isCancelled {
                    let g = serie.golpes[bola % serie.golpes.count]
                    try? await Task.sleep(nanoseconds: UInt64(min(max(g.segundos, 1.2), 2.5) * 1_000_000_000))
                    bola += 1
                }
            }
        }
    }
}

// MARK: - Entreno en curso

struct EnCurso: View {
    @EnvironmentObject var m: ModeloReloj

    var body: some View {
        let c = m.control
        let e = c.estado
        let enPausa = e.estado == .enPausa
        VStack(spacing: 2) {
            if e.seriesEnCola > 1 {
                Text("SERIE \(e.serieEnCola)/\(e.seriesEnCola)").font(.system(size: 9, weight: .bold)).foregroundStyle(Tema.tintaSuave)
            }
            Text(e.nombre.uppercased()).font(.system(size: 11, weight: .bold)).foregroundStyle(Tema.acento).lineLimit(1)
            HStack(alignment: .lastTextBaseline, spacing: 0) {
                Text("\(e.bolaEnSerie)").font(.system(size: 38, weight: .black)).foregroundStyle(Tema.tinta)
                Text(" /\(e.bolasPorSerie)").font(.system(size: 16)).foregroundStyle(Tema.tintaSuave)
            }
            Text(enPausa ? "EN PAUSA" : (e.golpe.map { "\($0.efecto) · vel. \($0.velocidad) · rep. \(e.repeticion)/\(e.repeticiones)" } ?? ""))
                .font(.system(size: 11)).foregroundStyle(enPausa ? Tema.acento : Tema.tintaSuave).lineLimit(1)
            HStack(spacing: 8) {
                Redondo(simbolo: "stop.fill", tamano: 36, descripcion: "Parar", borde: true) { c.parar() }
                Redondo(simbolo: enPausa ? "play.fill" : "pause.fill", tamano: 54,
                        descripcion: enPausa ? "Seguir" : "Pausar", principal: true) { c.pausarOSeguir() }
                Redondo(simbolo: "forward.end.fill", tamano: 36, descripcion: "Siguiente repetición", borde: true) { c.ordenar(.siguiente) }
            }
            .padding(.top, 4)
            HStack(spacing: 6) {
                Redondo(simbolo: "slider.horizontal.3", tamano: 28, descripcion: "Ajustar") { c.ir(.ajustes) }
                Text("quedan \(textoMinutos(e.restanteS))").font(.system(size: 11)).foregroundStyle(Tema.tintaSuave)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Tema.fondo)
    }
}

struct Ajustes: View {
    @EnvironmentObject var m: ModeloReloj

    var body: some View {
        let c = m.control
        let g = c.estado.golpe
        List {
            Regulador(nombre: "Velocidad", valor: g.map { "\($0.velocidad)/10" } ?? "-",
                      menos: { c.ordenar(.ajustarVelocidad(cambio: -1)) }, mas: { c.ordenar(.ajustarVelocidad(cambio: 1)) })
            Regulador(nombre: "Tiempo entre bolas", valor: g.map { textoSegundos($0.segundos) } ?? "-",
                      menos: { c.ordenar(.ajustarRitmo(cambioS: -0.5)) }, mas: { c.ordenar(.ajustarRitmo(cambioS: 0.5)) })
            Opcion(texto: "Saltar a la siguiente repetición") { c.ordenar(.siguiente) }
            Opcion(texto: "Volver", principal: true) { c.volver() }
        }
        .navigationTitle("Ajustar en pista")
    }
}

struct Regulador: View {
    let nombre: String
    let valor: String
    let menos: () -> Void
    let mas: () -> Void
    var body: some View {
        VStack(spacing: 2) {
            Text(nombre).font(.system(size: 11)).foregroundStyle(Tema.tintaSuave)
            HStack(spacing: 8) {
                Redondo(simbolo: "minus", tamano: 34, descripcion: "Bajar \(nombre)", borde: true, accion: menos)
                Text(valor).font(.system(size: 17, weight: .bold)).foregroundStyle(Tema.tinta).frame(width: 62)
                Redondo(simbolo: "plus", tamano: 34, descripcion: "Subir \(nombre)", borde: true, accion: mas)
            }
        }
        .frame(maxWidth: .infinity)
        .listRowBackground(Color.clear)
    }
}

struct ConfirmarParar: View {
    @EnvironmentObject var m: ModeloReloj

    var body: some View {
        let c = m.control
        VStack(spacing: 4) {
            Text("Entreno parado").font(.system(size: 15, weight: .bold)).foregroundStyle(Tema.acento)
            Text("¿Seguir o terminar?").font(.system(size: 14)).foregroundStyle(Tema.tinta)
            HStack(spacing: 18) {
                VStack {
                    Redondo(simbolo: "play.fill", tamano: 50, descripcion: "Seguir", principal: true) { c.seguirTrasParar() }
                    Text("Seguir").font(.system(size: 11)).foregroundStyle(Tema.tintaSuave)
                }
                VStack {
                    Redondo(simbolo: "stop.fill", tamano: 50, descripcion: "Terminar", fondo: Tema.rojo) { c.terminar() }
                    Text("Terminar").font(.system(size: 11)).foregroundStyle(Tema.tintaSuave)
                }
            }
            .padding(.top, 8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Tema.fondo)
    }
}

struct Fin: View {
    @EnvironmentObject var m: ModeloReloj

    var body: some View {
        let c = m.control
        let e = c.estado
        List {
            VStack(spacing: 2) {
                Text("Entreno terminado").font(.system(size: 15, weight: .bold)).foregroundStyle(Tema.acento)
                Text(e.nombre).font(.system(size: 12)).foregroundStyle(Tema.tintaSuave)
                Text("\(e.bolasLanzadas)").font(.system(size: 34, weight: .black)).foregroundStyle(Tema.tinta)
                Text("bolas en \(textoMinutos(e.transcurridoS))").font(.system(size: 12)).foregroundStyle(Tema.tintaSuave)
            }
            .frame(maxWidth: .infinity)
            .listRowBackground(Color.clear)
            Opcion(texto: "Hecho", principal: true) { c.cerrarEntreno() }
        }
    }
}

// MARK: - Otros controles

struct DisparoUnico: View {
    @EnvironmentObject var m: ModeloReloj
    private let efectos = ["Plano", "Topspin", "Cortado", "Liftado"]
    @State private var efecto = 0
    @State private var velocidad = 4

    var body: some View {
        let c = m.control
        List {
            VStack(spacing: 2) {
                Redondo(simbolo: "play.fill", tamano: 58, descripcion: "Lanzar una bola", principal: true) {
                    c.disparoUnico(efecto: efectos[efecto], velocidad: velocidad)
                }
                Text("Lanzadas: \(c.disparos)").font(.system(size: 11)).foregroundStyle(Tema.tintaSuave)
            }
            .frame(maxWidth: .infinity)
            .listRowBackground(Color.clear)
            Regulador(nombre: "Velocidad", valor: "\(velocidad)/10",
                      menos: { velocidad = max(velocidad - 1, 1) }, mas: { velocidad = min(velocidad + 1, 10) })
            Opcion(texto: "Efecto: \(efectos[efecto])", detalle: "Toca para cambiar") { efecto = (efecto + 1) % efectos.count }
        }
        .navigationTitle("Disparo único")
    }
}

struct Averia: View {
    @EnvironmentObject var m: ModeloReloj
    private let motivos = [("No lanza bolas", "alta"), ("Se atasca la bola", "alta"), ("No conecta con el móvil", "media"),
                           ("Se queda sin batería", "media"), ("Hace un ruido raro", "baja"), ("Otra cosa", "baja")]

    var body: some View {
        List {
            ForEach(motivos, id: \.0) { texto, gravedad in
                Opcion(texto: texto) { m.control.avisarAveria(mensaje: texto, gravedad: gravedad) }
            }
        }
        .navigationTitle("¿Qué le pasa?")
    }
}

struct AveriaEnviada: View {
    @EnvironmentObject var m: ModeloReloj
    let alMovil: Bool

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill").font(.system(size: 32)).foregroundStyle(Tema.acento)
            Text(alMovil ? "Aviso enviado. Lo verás en 2TRAIN." : "Modo demo: con 2TRAIN conectado, el aviso llega al panel.")
                .font(.system(size: 13)).foregroundStyle(Tema.tinta).multilineTextAlignment(.center)
            Redondo(simbolo: "checkmark", tamano: 40, descripcion: "Vale", principal: true) { m.control.volver() }
        }
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Tema.fondo)
    }
}

struct Nota: View {
    let texto: String
    init(_ texto: String) { self.texto = texto }
    var body: some View {
        Text(texto).font(.system(size: 11)).foregroundStyle(Tema.tintaSuave)
            .multilineTextAlignment(.center).frame(maxWidth: .infinity)
            .listRowBackground(Color.clear)
    }
}
