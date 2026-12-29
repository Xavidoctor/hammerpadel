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
        .overlay(alignment: .bottom) { Avisos() }
    }
}

/// Encima de todo: la frase del entrenador y lo que el móvil diga de una orden que no pudo hacer.
struct Avisos: View {
    @EnvironmentObject var m: ModeloReloj

    var body: some View {
        let c = m.control
        VStack(spacing: 4) {
            if let f = c.frase {
                Burbuja(texto: f.texto, icono: "megaphone.fill", color: Tema.acento) { c.olvidarFrase() }
                    .task(id: f.n) {
                        try? await Task.sleep(nanoseconds: 6_000_000_000)
                        if c.frase?.n == f.n { c.olvidarFrase() }
                    }
            }
            if let n = c.nota {
                Burbuja(texto: traducirNota(n), icono: c.notaEsError ? "exclamationmark.triangle.fill" : "checkmark.circle.fill",
                        color: c.notaEsError ? Tema.rojo : Tema.acento) { c.olvidarNota() }
                    .task(id: n) {
                        try? await Task.sleep(nanoseconds: 5_000_000_000)
                        if c.nota == n { c.olvidarNota() }
                    }
            }
        }
        .padding(.horizontal, 6)
        .padding(.bottom, 2)
        .animation(.easeOut(duration: 0.2), value: c.frase?.n)
    }
}

/// Las notas vienen del núcleo en español; las que llevan número se traducen con su plantilla.
func traducirNota(_ n: String) -> String {
    let guardada = "Jugada guardada · "
    if n.hasPrefix(guardada), n.hasSuffix(" s") {
        return tr("Jugada guardada · %@ s", String(n.dropFirst(guardada.count).dropLast(2)))
    }
    return tr(n)
}

struct Burbuja: View {
    let texto: String
    let icono: String
    let color: Color
    let cerrar: () -> Void
    var body: some View {
        Button(action: cerrar) {
            HStack(alignment: .top, spacing: 6) {
                Image(systemName: icono).font(.system(size: 12, weight: .bold)).foregroundStyle(color)
                Text(texto).font(.system(size: 13, weight: .semibold)).foregroundStyle(Tema.tinta)
                    .multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(8)
            .background(RoundedRectangle(cornerRadius: 12).fill(Tema.superficie))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(color, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
        .transition(.move(edge: .bottom).combined(with: .opacity))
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
        case .elegirLado: ElegirLado()
        case .partido: PrepararPartido()
        case .partidoReal: PartidoRealVista()
        case .terminarReal: TerminarReal()
        case .vision: VisionVista()
        case .pararVision: PararVision()
        case .resumen: ResumenVista()
        case let .resumenGuardado(juntado): ResumenGuardado(juntado: juntado)
        case .historial: Historial()
        case let .detalleHistorial(id): DetalleHistorial(id: id)
        case .permisoActividad: PermisoActividad()
        case .ajustesReloj: AjustesReloj()
        }
    }
}

// MARK: - Inicio

struct Inicio: View {
    @EnvironmentObject var m: ModeloReloj

    var body: some View {
        let c = m.control
        let mq = c.maquina
        let cx = c.conexion
        List {
            if cx.problema {
                Text(tr(cx.texto)).font(.system(size: 12, weight: .bold)).foregroundStyle(Tema.tinta)
                    .frame(maxWidth: .infinity).padding(.vertical, 4)
                    .listRowBackground(RoundedRectangle(cornerRadius: 12).fill(Tema.rojo.opacity(0.85)))
            }
            VStack(spacing: 2) {
                (Text("2").foregroundColor(Tema.acento) + Text("TRAIN").foregroundColor(Tema.tinta))
                    .font(.system(size: 20, weight: .black))
                Text(mq.conectada ? "\(mq.nombre)\(mq.bateria.map { " · ≈\($0) %" } ?? "")" : tr("Sin máquina"))
                    .font(.system(size: 12)).foregroundStyle(Tema.tinta)
                if !cx.problema {
                    Text(tr(cx.texto)).font(.system(size: 11)).foregroundStyle(Tema.tintaSuave)
                }
            }
            .frame(maxWidth: .infinity)
            .listRowBackground(Color.clear)

            if c.admite("elegir_deporte") {
                SelectorDeporte(actual: c.deporte) { c.elegirDeporte($0) }
            }
            if c.deporte == .padel && c.admite("elegir_lado") {
                Opcion(texto: tr("Lado: %@", tr(c.lado.texto)), detalle: tr("Toca para cambiar")) { c.ir(.elegirLado) }
            }
            if mq.bloqueada {
                Opcion(texto: tr("Máquina bloqueada"), detalle: tr("Hace falta una reserva activa"), activa: false) {}
            }
            if let r = c.resumen, c.conMovil {
                Opcion(texto: tr("Resumen de la sesión"), detalle: tr("%@ de %@ series · %@ min", r.hechas, r.series, r.minutos)) { c.ir(.resumen) }
            }
            if c.estado.estado.activo {
                Opcion(texto: c.estado.partido != nil ? tr("Volver al partido") : tr("Volver al entreno"),
                       detalle: c.estado.nombre, principal: true) { c.ir(.enCurso) }
            } else {
                Opcion(texto: tr("Entrenar"), detalle: tr("Rápido, series o mi entreno"), principal: true) { c.ir(.entrenar) }
            }
            if c.admite("lanzar_partido") {
                Opcion(texto: tr("Partido"), detalle: tr("Contra la máquina · sin comprobar en pista")) { c.ir(.partido) }
            }
            if c.admite("real_punto") {
                if let r = c.real, !r.terminado {
                    Opcion(texto: tr("Partido real"), detalle: tr("%@ · juegos %@", r.puntos.joined(separator: " - "), r.juegos.map(String.init).joined(separator: "-"))) { c.ir(.partidoReal) }
                } else {
                    Opcion(texto: tr("Partido real"), detalle: tr("Sin máquina. Se empieza en el móvil")) { c.ir(.partidoReal) }
                }
            }
            if c.admite("vision_empezar") {
                let jugadas = c.vision?.jugadas ?? 0
                Opcion(texto: c.vision?.grabando == true ? tr("Vision · grabando") : tr("Vision"),
                       detalle: jugadas > 0 ? tr("%@ jugadas guardadas", jugadas) : tr("Grabar jugadas · en pruebas")) { c.ir(.vision) }
            }
            if c.vision?.grabando == true {
                Opcion(texto: c.guardandoJugada ? tr("Guardando…") : tr("Guardar jugada"),
                       detalle: tr("Últimos %@ s", c.segundosJugada), activa: !c.guardandoJugada) { c.guardarJugada() }
            }
            if c.admite("disparo_unico") {
                Opcion(texto: tr("Una bola"), detalle: tr("Sin comprobar: podría lanzar varias")) { c.ir(.disparoUnico) }
            }
            if c.admite("averia") {
                Opcion(texto: tr("Avisar de una avería")) { c.ir(.averia) }
            }
            if !c.historial.isEmpty {
                Opcion(texto: tr("Últimos entrenos"), detalle: c.actividadPorEnviar.isEmpty ? nil : tr("%@ por enviar al móvil", c.actividadPorEnviar.count)) { c.ir(.historial) }
            }
            Opcion(texto: tr("Ajustes del reloj"), detalle: tr("Idioma, voz y actividad")) { c.ir(.ajustesReloj) }
            if c.modoDemo {
                Opcion(texto: tr("Salir del modo demo")) { c.salirDeDemo() }
            } else if !c.conMovil {
                Opcion(texto: tr("Probar sin máquina"), detalle: tr("Modo demo en el reloj")) { c.entrarEnDemo() }
            }
        }
    }
}

/// Pádel o tenis, como píldoras (lo elige también 2train).
struct SelectorDeporte: View {
    let actual: Deporte
    let elegir: (Deporte) -> Void
    var body: some View {
        HStack(spacing: 4) {
            ForEach(Deporte.allCases, id: \.self) { d in
                Button { elegir(d) } label: {
                    Text(tr(d.texto)).font(.system(size: 13, weight: .bold))
                        .foregroundStyle(d == actual ? Tema.fondo : Tema.tinta)
                        .frame(maxWidth: .infinity).padding(.vertical, 7)
                        .background(Capsule().fill(d == actual ? Tema.acento : Tema.superficie))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(d == actual ? .isSelected : [])
            }
        }
        .listRowBackground(Color.clear)
    }
}

struct ElegirLado: View {
    @EnvironmentObject var m: ModeloReloj
    var body: some View {
        let c = m.control
        List {
            ForEach(Lado.allCases, id: \.self) { l in
                Opcion(texto: tr(l.texto), detalle: l == c.lado ? tr("Elegido") : nil, principal: l == c.lado) { c.elegirLado(l) }
            }
            Nota(tr("Todos los ejercicios van a ese lado de la pista."))
        }
        .navigationTitle(tr("Lado"))
    }
}

struct Entrenar: View {
    @EnvironmentObject var m: ModeloReloj

    var body: some View {
        let c = m.control
        let n = c.cola.count
        List {
            Opcion(texto: tr("Entreno rápido"), detalle: tr("Elige nivel y objetivo")) { c.ir(.rapido(deporte: nil, modalidad: nil, nivel: nil)) }
            Opcion(texto: tr("Mi entreno"), detalle: n == 0 ? tr("Tu cola de series está vacía") : tr("%@ %@ en cola", n, n == 1 ? tr("serie") : tr("series"))) { c.ir(.miEntreno) }
            Opcion(texto: tr("Series preparadas"), detalle: tr("Por nivel y tipo de golpe")) { c.ir(.preparadas(deporte: nil, nivel: nil)) }
            Opcion(texto: tr("Mis series"), detalle: tr("Las que creaste en el móvil")) { c.ir(.misSeries) }
        }
        .navigationTitle(tr("Entrenar"))
    }
}

// MARK: - Elegir serie

struct MisSeries: View {
    @EnvironmentObject var m: ModeloReloj

    var body: some View {
        let c = m.control
        List {
            if c.catalogo.mias.isEmpty {
                Nota(tr("Crea tus series en la app 2TRAIN y aparecerán aquí."))
            }
            ForEach(c.catalogo.mias, id: \.id) { s in
                Opcion(texto: s.nombre, detalle: tr("%@ · %@ bolas × %@", tr(s.deporte.texto), s.golpes.count, s.repeticiones)) {
                    c.ir(.detalle(serieId: s.id, rapido: false))
                }
            }
        }
        .navigationTitle(tr("Mis series"))
    }
}

struct MiEntreno: View {
    @EnvironmentObject var m: ModeloReloj

    var body: some View {
        let c = m.control
        let bloqueada = c.maquina.bloqueada
        List {
            if c.cola.isEmpty {
                Nota(tr("Abre una serie y toca «Añadir a mi entreno». Se lanzarán una detrás de otra."))
            } else {
                Opcion(texto: bloqueada ? tr("Máquina bloqueada") : tr("Lanzar entreno"),
                       detalle: bloqueada ? tr("Hace falta una reserva activa") : tr("%@ series seguidas", c.cola.count),
                       principal: !bloqueada, activa: !bloqueada) { c.lanzarEntreno() }
                ForEach(Array(c.cola.enumerated()), id: \.offset) { i, item in
                    let s = c.buscar(item.serieId)
                    let detalle = (item.minutos.map { tr("%@ min", $0) } ?? s.map { tr("%@ bolas × %@", $0.golpes.count, $0.repeticiones) } ?? "")
                        + (i > 0 ? tr(" · toca para subir") : "")
                    Opcion(texto: "\(i + 1). \(s?.nombre ?? tr("Serie no disponible"))", detalle: detalle) { c.subirEnCola(i) }
                }
                Opcion(texto: tr("Quitar la última")) { c.quitarDeCola(c.cola.count - 1) }
                Opcion(texto: tr("Vaciar")) { c.vaciarCola() }
            }
        }
        .navigationTitle(tr("Mi entreno"))
    }
}

struct Preparadas: View {
    @EnvironmentObject var m: ModeloReloj
    let deporte: Deporte?
    let nivel: Nivel?

    var body: some View {
        let c = m.control
        if let deporte, let nivel {
            ListaSeries(titulo: tr(nivel.texto),
                        series: c.catalogo.preparadas.filter { $0.deporte == deporte && $0.nivel == nivel }) {
                c.ir(.detalle(serieId: $0.id, rapido: false))
            }
        } else if let deporte {
            ElegirNivel(titulo: tr("Series preparadas")) { c.ir(.preparadas(deporte: deporte, nivel: $0)) }
        } else {
            ElegirDeporte(titulo: tr("Series preparadas")) { c.ir(.preparadas(deporte: $0, nivel: nil)) }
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
            ElegirDeporte(titulo: tr("Entreno rápido")) { c.ir(.rapido(deporte: $0, modalidad: nil, nivel: nil)) }
        } else if deporte == .tenis && modalidad == nil {
            List {
                ForEach(Modalidad.allCases, id: \.self) { mo in
                    Opcion(texto: tr(mo.texto), detalle: tr(mo.detalle)) { c.ir(.rapido(deporte: deporte, modalidad: mo, nivel: nil)) }
                }
            }
            .navigationTitle(tr("¿Individuales o dobles?"))
        } else if nivel == nil {
            ElegirNivel(titulo: tr("Entreno rápido")) { c.ir(.rapido(deporte: deporte, modalidad: modalidad, nivel: $0)) }
        } else {
            let delDeporte = c.catalogo.preparadas.filter { $0.deporte == deporte }
            let deNivel = delDeporte.filter { $0.nivel == nivel }
            ListaSeries(titulo: tr("¿Qué trabajamos?"), series: deNivel.isEmpty ? delDeporte : deNivel) {
                c.ir(.detalle(serieId: $0.id, rapido: true))
            }
        }
    }
}

struct ElegirDeporte: View {
    let titulo: String
    let elegir: (Deporte) -> Void
    var body: some View {
        List { ForEach(Deporte.allCases, id: \.self) { d in Opcion(texto: tr(d.texto)) { elegir(d) } } }
            .navigationTitle(titulo)
    }
}

struct ElegirNivel: View {
    let titulo: String
    let elegir: (Nivel) -> Void
    private let detalle: [Nivel: String] = [
        .iniciacion: tr("Aprendiendo los golpes"), .intermedio: tr("Juegas con regularidad"), .avanzado: tr("Compites o juegas mucho"),
    ]
    var body: some View {
        List { ForEach(Nivel.allCases, id: \.self) { n in Opcion(texto: tr(n.texto), detalle: detalle[n]) { elegir(n) } } }
            .navigationTitle(titulo)
    }
}

struct ListaSeries: View {
    let titulo: String
    let series: [Serie]
    let abrir: (Serie) -> Void
    var body: some View {
        List {
            if series.isEmpty { Nota(tr("No hay series para esta elección.")) }
            ForEach(series, id: \.id) { s in Opcion(texto: s.nombre, detalle: s.categoria ?? tr("%@ bolas", s.golpes.count)) { abrir(s) } }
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
                    Text([tr(s.deporte.texto), s.nivel.map { tr($0.texto) }].compactMap { $0 }.joined(separator: " · "))
                        .font(.system(size: 11)).foregroundStyle(Tema.tintaSuave)
                    VistaPrevia(serie: s)
                }
                .frame(maxWidth: .infinity)
                .listRowBackground(Color.clear)
                if let minutos {
                    Opcion(texto: tr("Duración: %@ min", minutos), detalle: tr("Toca para cambiar")) { c.ir(.elegirDuracion(serieId: s.id)) }
                } else {
                    Nota(tr("%@ bolas × %@ repeticiones", s.golpes.count, s.repeticiones))
                }
                Opcion(texto: bloqueada ? tr("Máquina bloqueada") : tr("Lanzar ahora"),
                       detalle: bloqueada ? tr("Hace falta una reserva activa") : nil,
                       principal: !bloqueada, activa: !bloqueada) { c.lanzar(s, minutos: minutos) }
                Opcion(texto: anadida ? tr("Añadida a mi entreno") : tr("Añadir a mi entreno"),
                       detalle: anadida ? tr("Toca para añadirla otra vez") : tr("Se lanza en cola con otras series")) {
                    c.anadirACola(s, minutos: minutos)
                    anadida = true
                }
                ForEach(Array(s.golpes.enumerated()), id: \.offset) { i, g in
                    Nota(tr("%@. %@\n%@ · vel. %@ · %@", i + 1, g.zona, g.efecto, g.velocidad, textoSegundos(g.segundos)))
                }
            }
        } else {
            List { Nota(tr("Esta serie ya no está en el móvil.")) }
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
                    Opcion(texto: tr("%@ min", mi), detalle: mi == actual ? tr("Elegido") : nil, principal: mi == actual) {
                        c.elegirMinutos(s, mi)
                        c.volver()
                    }
                }
                Nota(tr("La serie se repite hasta llenar ese tiempo. Puedes pararla cuando quieras."))
            }
            .navigationTitle(tr("¿Cuánto tiempo tienes?"))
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
                    Text(tr("BOLA %@/%@", i + 1, serie.golpes.count)).font(.system(size: 11, weight: .bold)).foregroundStyle(Tema.acento)
                    Text(g.zona).font(.system(size: 12, weight: .semibold)).foregroundStyle(Tema.tinta).lineLimit(2)
                    Text(tr("%@ · vel. %@", g.efecto, g.velocidad)).font(.system(size: 11)).foregroundStyle(Tema.tintaSuave)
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
        if let p = e.partido {
            EnCursoPartido(e: e, p: p)
        } else {
            entreno(c, e)
        }
    }

    @ViewBuilder
    private func entreno(_ c: ControlReloj, _ e: EstadoSesion) -> some View {
        let enPausa = e.estado == .enPausa
        VStack(spacing: 2) {
            if let w = e.espera {
                Text(tr("%@ · %@ s", tr(w.texto).uppercased(), w.segundos)).font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Tema.fondo).padding(.horizontal, 8).padding(.vertical, 2)
                    .background(Capsule().fill(Tema.acento))
            } else if let j = e.jugador {
                Text(tr("Golpea: %@", j)).font(.system(size: 10, weight: .bold)).foregroundStyle(Tema.acento)
            } else if e.seriesEnCola > 1 {
                Text(tr("SERIE %@/%@", e.serieEnCola, e.seriesEnCola)).font(.system(size: 9, weight: .bold)).foregroundStyle(Tema.tintaSuave)
            }
            Text(e.nombre.uppercased() + (e.lado != .toda ? " · \(tr(e.lado.texto).uppercased())" : ""))
                .font(.system(size: 11, weight: .bold)).foregroundStyle(Tema.acento).lineLimit(1)
            HStack(alignment: .lastTextBaseline, spacing: 0) {
                Text("\(e.bolaEnSerie)").font(.system(size: 38, weight: .black)).foregroundStyle(Tema.tinta)
                Text(" /\(e.bolasPorSerie)").font(.system(size: 16)).foregroundStyle(Tema.tintaSuave)
            }
            Text(enPausa ? tr("EN PAUSA") : (e.golpe.map { tr("%@ · vel. %@ · rep. %@/%@", $0.efecto, $0.velocidad, e.repeticion, e.repeticiones) } ?? ""))
                .font(.system(size: 11)).foregroundStyle(enPausa ? Tema.acento : Tema.tintaSuave).lineLimit(1)
            HStack(spacing: 8) {
                Redondo(simbolo: "stop.fill", tamano: 36, descripcion: tr("Parar"), borde: true) { c.parar() }
                Redondo(simbolo: enPausa ? "play.fill" : "pause.fill", tamano: 54,
                        descripcion: enPausa ? tr("Seguir") : tr("Pausar"), principal: true) { c.pausarOSeguir() }
                Redondo(simbolo: "forward.end.fill", tamano: 36, descripcion: tr("Siguiente repetición"), borde: true) { c.ordenar(.siguiente) }
            }
            .padding(.top, 4)
            HStack(spacing: 6) {
                Redondo(simbolo: "slider.horizontal.3", tamano: 28, descripcion: tr("Ajustar")) { c.ir(.ajustes) }
                Text(tr("quedan %@", textoMinutos(e.restanteS))).font(.system(size: 11)).foregroundStyle(Tema.tintaSuave)
            }
            RecuadroActividad()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Tema.fondo)
    }
}

/// Partido contra la máquina: marcador, pausa entre puntos y «¿Punto N?».
struct EnCursoPartido: View {
    @EnvironmentObject var m: ModeloReloj
    let e: EstadoSesion
    let p: PartidoMaquina

    var body: some View {
        let c = m.control
        let enPausa = e.estado == .enPausa
        VStack(spacing: 3) {
            Text(tr("PUNTO %@ DE %@", p.punto, p.total)).font(.system(size: 11, weight: .bold)).foregroundStyle(Tema.acento)
            HStack(spacing: 14) {
                marcador(tr("Tú"), p.tu)
                Text("·").font(.system(size: 24, weight: .black)).foregroundStyle(Tema.tintaSuave)
                marcador(tr("Máquina"), p.maquina)
            }
            if p.porMarcar > 0 {
                Text(tr("¿Punto %@?", p.punto)).font(.system(size: 13, weight: .bold)).foregroundStyle(Tema.tinta)
                HStack(spacing: 6) {
                    Boton(texto: tr("Lo gané"), principal: true) { c.marcarPunto(ganado: true) }
                    Boton(texto: tr("Lo perdí")) { c.marcarPunto(ganado: false) }
                }
            } else if p.retenida != nil {
                Text(tr("Bola retenida")).font(.system(size: 12, weight: .bold)).foregroundStyle(Tema.rojo)
            } else if let w = e.espera {
                Text(tr("Pausa · %@ s", w.segundos)).font(.system(size: 12)).foregroundStyle(Tema.tintaSuave)
            } else {
                Text(enPausa ? tr("EN PAUSA") : tr("Juega el punto")).font(.system(size: 12, weight: enPausa ? .bold : .regular))
                    .foregroundStyle(enPausa ? Tema.acento : Tema.tintaSuave)
            }
            HStack(spacing: 10) {
                Redondo(simbolo: "stop.fill", tamano: 34, descripcion: tr("Parar el partido"), borde: true) { c.parar() }
                Redondo(simbolo: enPausa ? "play.fill" : "pause.fill", tamano: 46,
                        descripcion: enPausa ? tr("Seguir") : tr("Pausar"), principal: true) { c.pausarOSeguir() }
            }
            Text(tr("Sin comprobar en pista")).font(.system(size: 9)).foregroundStyle(Tema.tintaSuave)
            RecuadroActividad()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Tema.fondo)
    }

    private func marcador(_ quien: String, _ n: Int) -> some View {
        VStack(spacing: 0) {
            Text("\(n)").font(.system(size: 32, weight: .black)).foregroundStyle(Tema.tinta)
            Text(quien).font(.system(size: 10)).foregroundStyle(Tema.tintaSuave)
        }
    }
}

/// Botón de texto pequeño (dos en fila).
struct Boton: View {
    let texto: String
    var principal = false
    var color: Color? = nil
    let accion: () -> Void
    var body: some View {
        Button(action: accion) {
            Text(texto).font(.system(size: 13, weight: .bold))
                .foregroundStyle(principal || color != nil ? Tema.fondo : Tema.tinta)
                .frame(maxWidth: .infinity).padding(.vertical, 8)
                .background(Capsule().fill(color ?? (principal ? Tema.acento : Tema.superficie)))
        }
        .buttonStyle(.plain)
    }
}

struct PrepararPartido: View {
    @EnvironmentObject var m: ModeloReloj
    @State private var nivel: Nivel = .intermedio
    @State private var puntos: Int?

    var body: some View {
        let c = m.control
        let o = c.opcionesPartido
        let elegidos = puntos ?? (o.puntos.contains(10) ? 10 : o.puntos.first ?? 10)
        let bloqueada = c.maquina.bloqueada
        List {
            Opcion(texto: tr("Nivel: %@", tr(nivel.texto)), detalle: tr("Toca para cambiar")) {
                let todos = Nivel.allCases
                nivel = todos[((todos.firstIndex(of: nivel) ?? 0) + 1) % todos.count]
            }
            Opcion(texto: tr("Puntos: %@", elegidos), detalle: tr("Toca para cambiar")) {
                let i = o.puntos.firstIndex(of: elegidos) ?? -1
                puntos = o.puntos.isEmpty ? 10 : o.puntos[(i + 1) % o.puntos.count]
            }
            Nota(tr("%@%@ · pausa de %@ s entre puntos", tr(c.deporte.texto), c.deporte == .padel ? " · \(tr(c.lado.texto))" : "", o.pausaS))
            Opcion(texto: bloqueada ? tr("Máquina bloqueada") : tr("Empezar partido"), principal: !bloqueada, activa: !bloqueada) {
                c.lanzarPartido(nivel: nivel, puntos: elegidos)
            }
            if o.sinComprobar { Nota(tr("Modo partido sin comprobar en pista con la máquina real.")) }
        }
        .navigationTitle(tr("Modo partido"))
    }
}

/// Partido real entre personas: el reloj lleva el marcador, 2train lo guarda. La máquina no lanza.
struct PartidoRealVista: View {
    @EnvironmentObject var m: ModeloReloj

    var body: some View {
        let c = m.control
        if let r = c.real {
            if r.terminado {
                FinReal(r: r)
            } else if let p = r.propuesta {
                PropuestaReal(r: r, equipo: p)
            } else {
                marcador(c, r)
            }
        } else {
            List {
                Nota(tr("Empieza el partido en el móvil y aquí verás el marcador. La máquina no lanza nada en este modo."))
            }
            .navigationTitle(tr("Partido real"))
        }
    }

    private func marcador(_ c: ControlReloj, _ r: PartidoReal) -> some View {
        ScrollView {
            VStack(spacing: 4) {
                if let tb = r.tieBreak {
                    Text(tb == "super" ? tr("Súper tie-break") : tr("Tie-break")).font(.system(size: 10, weight: .bold)).foregroundStyle(Tema.acento)
                } else if r.puntoOro {
                    Text(tr("Punto de oro")).font(.system(size: 10, weight: .bold)).foregroundStyle(Tema.acento)
                }
                HStack(spacing: 4) {
                    lado(c, r, 0)
                    lado(c, r, 1)
                }
                Text(tr("Juegos %@", r.juegos.map(String.init).joined(separator: " - ")) +
                     (r.sets.isEmpty ? "" : tr(" · sets ") + r.sets.map { $0.map(String.init).joined(separator: "-") }.joined(separator: " ")))
                    .font(.system(size: 11)).foregroundStyle(Tema.tintaSuave)
                if let s = r.sacaNombre ?? r.saca.map({ r.nombre($0) }) {
                    Text(tr("Saca %@", s)).font(.system(size: 11)).foregroundStyle(Tema.tintaSuave)
                }
                if !c.realPorEnviar.isEmpty {
                    Text(tr("%@ por enviar al móvil", c.realPorEnviar.count)).font(.system(size: 11, weight: .bold)).foregroundStyle(Tema.rojo)
                }
                Boton(texto: tr("Deshacer el último punto")) { c.realDeshacer() }
                Boton(texto: tr("Terminar el partido")) { c.ir(.terminarReal) }
            }
            .padding(.horizontal, 4)
        }
        .background(Tema.fondo)
    }

    private func lado(_ c: ControlReloj, _ r: PartidoReal, _ i: Int) -> some View {
        let punto = i < r.puntos.count ? r.puntos[i] : "0"
        return Button { c.realPunto(i) } label: {
            VStack(spacing: 0) {
                Text(punto == "AD" ? "AD" : punto).font(.system(size: 30, weight: .black)).foregroundStyle(Tema.tinta)
                    .minimumScaleFactor(0.6).lineLimit(1)
                Text(r.nombre(i)).font(.system(size: 10)).foregroundStyle(Tema.tintaSuave).lineLimit(1)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 8)
            .background(RoundedRectangle(cornerRadius: 12).fill(i == 0 ? Tema.pista : Tema.superficie))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tr("Punto para %@", r.nombre(i)))
    }
}

struct PropuestaReal: View {
    @EnvironmentObject var m: ModeloReloj
    let r: PartidoReal
    let equipo: Int
    var body: some View {
        let c = m.control
        VStack(spacing: 6) {
            Text(tr("HAMMER VISION")).font(.system(size: 10, weight: .bold)).foregroundStyle(Tema.acento)
            Text(tr("¿Punto de %@?", r.nombre(equipo))).font(.system(size: 16, weight: .bold)).foregroundStyle(Tema.tinta)
                .multilineTextAlignment(.center)
            Boton(texto: tr("Sí, sumar"), principal: true) { c.realPropuesta("aceptar") }
            HStack(spacing: 4) {
                Boton(texto: tr("Es del otro")) { c.realPropuesta("corregir") }
                Boton(texto: tr("No")) { c.realPropuesta("descartar") }
            }
        }
        .padding(.horizontal, 6)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Tema.fondo)
    }
}

struct TerminarReal: View {
    @EnvironmentObject var m: ModeloReloj
    var body: some View {
        let c = m.control
        VStack(spacing: 6) {
            Text(tr("¿Terminar el partido?")).font(.system(size: 15, weight: .bold)).foregroundStyle(Tema.acento)
            Text(tr("Se guarda con el marcador de ahora")).font(.system(size: 12)).foregroundStyle(Tema.tinta)
                .multilineTextAlignment(.center)
            HStack(spacing: 4) {
                Boton(texto: tr("Seguir"), principal: true) { c.volver() }
                Boton(texto: tr("Terminar"), color: Tema.rojo) { c.realTerminar() }
            }
        }
        .padding(.horizontal, 6)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Tema.fondo)
    }
}

struct FinReal: View {
    @EnvironmentObject var m: ModeloReloj
    let r: PartidoReal
    var body: some View {
        let c = m.control
        List {
            VStack(spacing: 3) {
                Text(tr("Partido terminado")).font(.system(size: 15, weight: .bold)).foregroundStyle(Tema.acento)
                Text(r.ganador.map { tr("Gana %@", r.nombre($0)) } ?? tr("Sin acabar")).font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Tema.tinta)
                Text(r.sets.map { $0.map(String.init).joined(separator: "-") }.joined(separator: "  "))
                    .font(.system(size: 18, weight: .black)).foregroundStyle(Tema.tinta)
                Text(tr("Guardado en el historial del móvil")).font(.system(size: 11)).foregroundStyle(Tema.tintaSuave)
            }
            .frame(maxWidth: .infinity)
            .listRowBackground(Color.clear)
            Opcion(texto: tr("Cerrar"), principal: true) { c.volver() }
            Opcion(texto: tr("Deshacer el último punto")) { c.realDeshacer() }
        }
    }
}

/// Hammer Vision desde el reloj: grabar, guardar la jugada y parar. Vision corre en el móvil.
struct VisionVista: View {
    @EnvironmentObject var m: ModeloReloj

    var body: some View {
        let c = m.control
        let v = c.vision ?? EstadoVision()
        if v.grabando {
            VStack(spacing: 4) {
                HStack(spacing: 6) {
                    Circle().fill(Tema.rojo).frame(width: 8, height: 8)
                    if let inicio = v.inicio {
                        Text(Date(timeIntervalSince1970: Double(inicio) / 1000), style: .timer)
                            .font(.system(size: 13, weight: .bold).monospacedDigit()).foregroundStyle(Tema.tinta)
                    }
                    Text(tr("%@ jug.", v.jugadas)).font(.system(size: 12)).foregroundStyle(Tema.tintaSuave)
                }
                Button { c.guardarJugada() } label: {
                    VStack(spacing: 0) {
                        Text(c.guardandoJugada ? tr("GUARDANDO…") : tr("GUARDAR JUGADA")).font(.system(size: 15, weight: .black))
                        Text(tr("últimos %@ s", c.segundosJugada)).font(.system(size: 11))
                    }
                    .foregroundStyle(Tema.fondo).frame(maxWidth: .infinity).padding(.vertical, 12)
                    .background(RoundedRectangle(cornerRadius: 16).fill(Tema.acento))
                }
                .buttonStyle(.plain)
                HStack(spacing: 4) {
                    Boton(texto: tr("Parar")) { c.ir(.pararVision) }
                    Boton(texto: tr("%@ seg.", c.segundosJugada)) { c.otrosSegundos() }
                }
                Text(estadoMovil(v)).font(.system(size: 10)).foregroundStyle(c.conexion == .conectado ? Tema.tintaSuave : Tema.rojo)
            }
            .padding(.horizontal, 6)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Tema.fondo)
        } else {
            List {
                Text(tr("VISION · EN PRUEBAS")).font(.system(size: 11, weight: .bold)).foregroundStyle(Tema.acento)
                    .frame(maxWidth: .infinity).listRowBackground(Color.clear)
                Opcion(texto: tr("Grabar"), detalle: tr("Guarda jugadas para el resumen"), principal: true) { c.visionEmpezar() }
                if v.seguimiento || v.siguiendo {
                    Nota(tr("Vision sigue la pelota sin grabar: para guardar jugadas, toca Grabar."))
                } else if c.admite("vision_seguimiento") {
                    Opcion(texto: tr("Seguir sin grabar"), detalle: tr("Solo sigue la pelota")) { c.visionSeguimiento() }
                }
                ForEach(v.avisos, id: \.self) { Nota($0) }
            }
            .navigationTitle(tr("Vision"))
        }
    }

    private func estadoMovil(_ v: EstadoVision) -> String {
        if m.control.conexion != .conectado { return tr("Sin conexión · el móvil sigue grabando") }
        var partes: [String] = []
        if let b = v.bateria { partes.append(tr("Móvil %@ %", b) + (v.cargando ? tr(" cargando") : "")) }
        if let mi = v.minutos { partes.append(tr("%@ h %@", mi / 60, mi % 60)) }
        return partes.joined(separator: " · ")
    }
}

struct PararVision: View {
    @EnvironmentObject var m: ModeloReloj
    var body: some View {
        let c = m.control
        VStack(spacing: 6) {
            Text(tr("¿Parar la grabación?")).font(.system(size: 15, weight: .bold)).foregroundStyle(Tema.acento)
            Text(tr("Las jugadas guardadas se quedan · La máquina sigue igual")).font(.system(size: 11)).foregroundStyle(Tema.tinta)
                .multilineTextAlignment(.center)
            Boton(texto: tr("Seguir grabando"), principal: true) { c.volver() }
            Boton(texto: tr("Parar la grabación"), color: Tema.rojo) { c.visionParar() }
        }
        .padding(.horizontal, 6)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Tema.fondo)
    }
}

/// Al terminar la sesión: lo hecho y «Guardar para la próxima».
struct ResumenVista: View {
    @EnvironmentObject var m: ModeloReloj
    @State private var preguntar = false

    var body: some View {
        let c = m.control
        if let r = c.resumen {
            List {
                VStack(spacing: 1) {
                    Text(tr("SESIÓN TERMINADA")).font(.system(size: 11, weight: .bold)).foregroundStyle(Tema.acento)
                    Text("\(r.hechas)").font(.system(size: 36, weight: .black)).foregroundStyle(Tema.tinta)
                    Text(r.hechas == 1 ? tr("serie hecha") : tr("series hechas")).font(.system(size: 12)).foregroundStyle(Tema.tintaSuave)
                    if r.sinAcabar > 0 {
                        Text(tr("%@ sin acabar", r.sinAcabar)).font(.system(size: 11)).foregroundStyle(Tema.tintaSuave)
                    }
                }
                .frame(maxWidth: .infinity)
                .listRowBackground(Color.clear)
                Fila(nombre: tr("Tiempo"), valor: tr("%@ min", r.minutos))
                Fila(nombre: tr("Bolas"), valor: "\(r.bolas)")
                if let a = r.aciertos {
                    Fila(nombre: tr("Aciertos"), valor: r.intentos.map { tr("%@ de %@", a, $0) } ?? "\(a)")
                }
                if r.guardable {
                    if preguntar {
                        Nota(tr("YA TIENES UN PRÓXIMO ENTRENO. ¿Qué hago con este?"))
                        Opcion(texto: tr("Sustituirlo"), detalle: tr("Queda solo el de hoy"), principal: true) { c.guardarResumen(modo: "sustituir") }
                        Opcion(texto: tr("Juntarlos"), detalle: tr("El de hoy va detrás")) { c.guardarResumen(modo: "juntar") }
                        Opcion(texto: tr("Cancelar")) { preguntar = false }
                    } else {
                        Opcion(texto: tr("Guardar para la próxima"), principal: true) {
                            if r.hayProximo { preguntar = true } else { c.guardarResumen() }
                        }
                        Opcion(texto: tr("No, gracias")) { c.cerrarResumen() }
                    }
                } else {
                    Opcion(texto: tr("Cerrar"), principal: true) { c.cerrarResumen() }
                }
            }
        } else {
            List { Nota(tr("No hay resumen de sesión.")) }
        }
    }
}

struct Fila: View {
    let nombre: String
    let valor: String
    var body: some View {
        HStack {
            Text(nombre).font(.system(size: 13)).foregroundStyle(Tema.tintaSuave)
            Spacer()
            Text(valor).font(.system(size: 14, weight: .bold)).foregroundStyle(Tema.tinta)
        }
        .listRowBackground(RoundedRectangle(cornerRadius: 12).fill(Tema.superficie))
    }
}

struct ResumenGuardado: View {
    @EnvironmentObject var m: ModeloReloj
    let juntado: Bool
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill").font(.system(size: 32)).foregroundStyle(Tema.acento)
            Text(juntado ? tr("Juntado con el próximo entreno") : tr("Guardado para la próxima"))
                .font(.system(size: 14, weight: .semibold)).foregroundStyle(Tema.tinta).multilineTextAlignment(.center)
            Redondo(simbolo: "checkmark", tamano: 40, descripcion: tr("Vale"), principal: true) { m.control.volverConGesto() }
        }
        .padding(.horizontal, 8)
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
            Regulador(nombre: tr("Velocidad"), valor: g.map { "\($0.velocidad)/10" } ?? "-",
                      menos: { c.ordenar(.ajustarVelocidad(cambio: -1)) }, mas: { c.ordenar(.ajustarVelocidad(cambio: 1)) })
            Regulador(nombre: tr("Tiempo entre bolas"), valor: g.map { textoSegundos($0.segundos) } ?? "-",
                      menos: { c.ordenar(.ajustarRitmo(cambioS: -0.5)) }, mas: { c.ordenar(.ajustarRitmo(cambioS: 0.5)) })
            Opcion(texto: tr("Saltar a la siguiente repetición")) { c.ordenar(.siguiente) }
            Opcion(texto: tr("Volver"), principal: true) { c.volver() }
        }
        .navigationTitle(tr("Ajustar en pista"))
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
                Redondo(simbolo: "minus", tamano: 34, descripcion: tr("Bajar %@", nombre), borde: true, accion: menos)
                Text(valor).font(.system(size: 17, weight: .bold)).foregroundStyle(Tema.tinta).frame(width: 62)
                Redondo(simbolo: "plus", tamano: 34, descripcion: tr("Subir %@", nombre), borde: true, accion: mas)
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
            Text(tr("Entreno parado")).font(.system(size: 15, weight: .bold)).foregroundStyle(Tema.acento)
            Text(tr("¿Seguir o terminar?")).font(.system(size: 14)).foregroundStyle(Tema.tinta)
            HStack(spacing: 18) {
                VStack {
                    Redondo(simbolo: "play.fill", tamano: 50, descripcion: tr("Seguir"), principal: true) { c.seguirTrasParar() }
                    Text(tr("Seguir")).font(.system(size: 11)).foregroundStyle(Tema.tintaSuave)
                }
                VStack {
                    Redondo(simbolo: "stop.fill", tamano: 50, descripcion: tr("Terminar"), fondo: Tema.rojo) { c.terminar() }
                    Text(tr("Terminar")).font(.system(size: 11)).foregroundStyle(Tema.tintaSuave)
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
                Text(tr("Entreno terminado")).font(.system(size: 15, weight: .bold)).foregroundStyle(Tema.acento)
                Text(e.nombre).font(.system(size: 12)).foregroundStyle(Tema.tintaSuave)
                Text("\(e.bolasLanzadas)").font(.system(size: 34, weight: .black)).foregroundStyle(Tema.tinta)
                Text(tr("bolas en %@", textoMinutos(e.transcurridoS))).font(.system(size: 12)).foregroundStyle(Tema.tintaSuave)
            }
            .frame(maxWidth: .infinity)
            .listRowBackground(Color.clear)
            Opcion(texto: tr("Hecho"), principal: true) { c.cerrarEntreno() }
        }
    }
}

// MARK: - Actividad, historial y ajustes del reloj

/// Pulso, calorías, pasos y distancia mientras se entrena (si se mide y no está oculto).
struct RecuadroActividad: View {
    @EnvironmentObject var m: ModeloReloj
    var body: some View {
        let c = m.control
        if c.midiendo && c.recuadroActividad {
            let md = c.medida ?? MedidaEnVivo()
            Text(tr("♥ %@ · %@ kcal · %@ pasos", md.pulso.map(String.init) ?? "--", md.kcal.map(String.init) ?? "--", textoPasos(md.pasos)))
                .font(.system(size: 10, weight: .semibold).monospacedDigit()).foregroundStyle(Tema.tintaSuave)
                .lineLimit(1).minimumScaleFactor(0.7)
        }
    }
}

func textoPasos(_ p: Int?) -> String {
    guard let p else { return "--" }
    let f = NumberFormatter()
    f.numberStyle = .decimal
    f.locale = Locale(identifier: Idioma.actual == "es" ? "es_ES" : "en_GB")
    return f.string(from: NSNumber(value: p)) ?? "\(p)"
}

func textoDistancia(_ m: Int?) -> String {
    guard let m else { return "--" }
    if m >= 1000 { return "≈ " + (formatoES.string(from: NSNumber(value: Double(m) / 1000)) ?? "\(m / 1000)") + tr(" km") }
    return tr("≈ %@ m", Int((Double(m) / 10).rounded()) * 10)
}

func textoFecha(_ ms: Int64) -> String {
    let f = DateFormatter()
    f.locale = Locale(identifier: Idioma.actual == "es" ? "es_ES" : "en_GB")
    f.setLocalizedDateFormatFromTemplate("EEE d MMM HH:mm")
    return f.string(from: Date(timeIntervalSince1970: Double(ms) / 1000))
}

struct Historial: View {
    @EnvironmentObject var m: ModeloReloj
    var body: some View {
        let c = m.control
        List {
            if !c.actividadPorEnviar.isEmpty {
                Nota(tr("%@ por enviar al móvil", c.actividadPorEnviar.count))
            }
            ForEach(c.historial, id: \.id) { e in
                Opcion(texto: textoFecha(e.fecha), detalle: lineaHistorial(e)) { c.ir(.detalleHistorial(id: e.id)) }
            }
        }
        .navigationTitle(tr("Últimos entrenos"))
    }

    private func lineaHistorial(_ e: EntradaHistorial) -> String {
        var partes: [String] = []
        if let r = e.resumen { partes.append(tr("%@ series · %@ min", r.hechas, r.minutos)) }
        else if let a = e.actividad { partes.append(tr("%@ min", a.minutos)) }
        if let k = e.actividad?.kcal { partes.append(tr("%@ kcal", k)) }
        return partes.joined(separator: " · ")
    }
}

struct DetalleHistorial: View {
    @EnvironmentObject var m: ModeloReloj
    let id: String
    var body: some View {
        let c = m.control
        if let e = c.entradaHistorial(id) {
            List {
                Text(textoFecha(e.fecha)).font(.system(size: 12, weight: .bold)).foregroundStyle(Tema.acento)
                    .frame(maxWidth: .infinity).listRowBackground(Color.clear)
                if let r = e.resumen {
                    Fila(nombre: tr("Tiempo"), valor: tr("%@ min", r.minutos))
                    Fila(nombre: tr("Series hechas"), valor: tr("%@ de %@", r.hechas, r.series))
                    Fila(nombre: tr("Bolas"), valor: "\(r.bolas)")
                    if let a = r.aciertos { Fila(nombre: tr("Aciertos"), valor: r.intentos.map { tr("%@ de %@", a, $0) } ?? "\(a)") }
                } else if let a = e.actividad {
                    Fila(nombre: tr("Tiempo"), valor: tr("%@ min", a.minutos))
                }
                if let a = e.actividad {
                    Fila(nombre: tr("Pulso medio"), valor: a.pulsoMedio.map { tr("%@ ppm", $0) } ?? "--")
                    Fila(nombre: tr("Pulso máximo"), valor: a.pulsoMax.map { tr("%@ ppm", $0) } ?? "--")
                    Fila(nombre: tr("Calorías"), valor: a.kcal.map { tr("%@ kcal", $0) } ?? "--")
                    Fila(nombre: tr("Pasos"), valor: textoPasos(a.pasos))
                    Fila(nombre: tr("Distancia"), valor: textoDistancia(a.distanciaM))
                }
            }
        } else {
            List { Nota(tr("Este entreno ya no está en el reloj.")) }
        }
    }
}

struct PermisoActividad: View {
    @EnvironmentObject var m: ModeloReloj
    var body: some View {
        List {
            VStack(spacing: 4) {
                Image(systemName: "heart.fill").font(.system(size: 26)).foregroundStyle(Tema.rojo)
                Text(tr("Medir pulso y pasos")).font(.system(size: 15, weight: .bold)).foregroundStyle(Tema.tinta)
                Text(tr("Pulso y calorías durante el entreno. Se guardan en «Últimos entrenos» y se mandan a 2TRAIN, que solo los guarda en tu cuenta si lo activas allí."))
                    .font(.system(size: 11)).foregroundStyle(Tema.tintaSuave).multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .listRowBackground(Color.clear)
            Opcion(texto: tr("Permitir"), principal: true) { m.permitirActividad(true) }
            Opcion(texto: tr("Ahora no")) { m.control.volver() }
        }
    }
}

struct AjustesReloj: View {
    @EnvironmentObject var m: ModeloReloj
    var body: some View {
        let c = m.control
        let voz = VozEntrenador.elegida(m.idiomaEntrenador)
        List {
            Opcion(texto: tr("Idioma del reloj: %@", tr(Idioma.nombreElegido)), detalle: tr("Toca para cambiar")) { m.cambiarIdioma() }
            Opcion(texto: tr("Voz del entrenador: %@", voz?.name ?? "--"),
                   detalle: tr("%@ · toca para cambiar", m.idiomaEntrenador)) { m.cambiarVoz() }
            Opcion(texto: tr("Probar voz")) { m.probarVoz() }
            Nota(tr("El idioma del entrenador se elige en 2TRAIN y puede ser distinto del de la app."))
            if c.medirActividad {
                Opcion(texto: tr("Medir pulso y pasos: sí"), detalle: tr("Toca para dejar de medir")) { m.permitirActividad(false) }
                Opcion(texto: c.recuadroActividad ? tr("Ocultar recuadro de actividad") : tr("Mostrar recuadro de actividad")) { c.cambiarRecuadro() }
            } else {
                Opcion(texto: tr("Medir pulso y pasos: no"), detalle: tr("Apagado. Toca para activarlo")) { c.ir(.permisoActividad) }
            }
        }
        .navigationTitle(tr("Ajustes del reloj"))
    }
}

// MARK: - Otros controles

/// «Una bola»: efecto, velocidad y, si quieres, dónde bota (tocando la pista).
struct DisparoUnico: View {
    @EnvironmentObject var m: ModeloReloj
    private let efectos = ["Plano", "Topspin", "Cortado", "Liftado"]   // se mandan tal cual a 2train
    @State private var efecto = 0
    @State private var velocidad = 4
    @State private var sitio: CGPoint?

    var body: some View {
        let c = m.control
        List {
            VStack(spacing: 2) {
                Redondo(simbolo: "play.fill", tamano: 54, descripcion: tr("Lanzar una bola"), principal: true) {
                    c.disparoUnico(efecto: efectos[efecto], velocidad: velocidad,
                                   x: sitio.map { Double($0.x) }, y: sitio.map { Double($0.y) })
                }
                Text(tr("Lanzadas: %@", c.disparos)).font(.system(size: 11)).foregroundStyle(Tema.tintaSuave)
            }
            .frame(maxWidth: .infinity)
            .listRowBackground(Color.clear)
            VStack(spacing: 2) {
                Text(tr("Toca dónde quieres la bola")).font(.system(size: 11)).foregroundStyle(Tema.tintaSuave)
                GeometryReader { geo in
                    MiniPista(deporte: c.deporte,
                              golpe: sitio.map { Golpe(zona: "", efecto: efectos[efecto], velocidad: velocidad, segundos: 1,
                                                       x: Double($0.x), y: Double($0.y)) },
                              siguiente: nil, numeroBola: c.disparos, enMarcha: true)
                        .contentShape(Rectangle())
                        .onTapGesture { p in sitio = Self.bote(p, geo.size) }
                }
                .frame(width: 64, height: 122)
                Text(sitio == nil ? tr("Sin elegir: donde esté la máquina") : tr("Bote elegido")).font(.system(size: 10)).foregroundStyle(Tema.tintaSuave)
            }
            .frame(maxWidth: .infinity)
            .listRowBackground(Color.clear)
            if sitio != nil { Opcion(texto: tr("Quitar el sitio")) { sitio = nil } }
            Regulador(nombre: tr("Velocidad"), valor: "\(velocidad)/10",
                      menos: { velocidad = max(velocidad - 1, 1) }, mas: { velocidad = min(velocidad + 1, 10) })
            Opcion(texto: tr("Efecto: %@", tr(efectos[efecto])), detalle: tr("Toca para cambiar")) { efecto = (efecto + 1) % efectos.count }
            Nota(tr("Sin comprobar: la máquina podría lanzar varias."))
        }
        .navigationTitle(tr("Una bola"))
    }

    /// Del toque en la pista dibujada a un bote (0 a 1) en el campo del jugador, como el de MiniPista.
    static func bote(_ p: CGPoint, _ size: CGSize) -> CGPoint {
        let margen = size.width * 0.08
        let ancho = size.width - margen * 2, alto = size.height - margen * 2
        let x = (p.x - margen) / ancho
        let y = ((p.y - margen) / alto - 0.5) * 2
        func ajustar(_ v: CGFloat) -> CGFloat { (min(max(v, 0), 1) * 100).rounded() / 100 }
        return CGPoint(x: ajustar(x), y: ajustar(y))
    }
}

struct Averia: View {
    @EnvironmentObject var m: ModeloReloj
    // Se mandan en español a 2train (el panel los lee así); en pantalla, traducidos.
    private let motivos = [("No lanza bolas", "alta"), ("Se atasca la bola", "alta"), ("No conecta con el móvil", "media"),
                           ("Se queda sin batería", "media"), ("Hace un ruido raro", "baja"), ("Otra cosa", "baja")]

    var body: some View {
        List {
            ForEach(motivos, id: \.0) { texto, gravedad in
                Opcion(texto: tr(texto)) { m.control.avisarAveria(mensaje: texto, gravedad: gravedad) }
            }
        }
        .navigationTitle(tr("¿Qué le pasa?"))
    }
}

struct AveriaEnviada: View {
    @EnvironmentObject var m: ModeloReloj
    let alMovil: Bool

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill").font(.system(size: 32)).foregroundStyle(Tema.acento)
            Text(alMovil ? tr("Aviso enviado. Lo verás en 2TRAIN.") : tr("Modo demo: con 2TRAIN conectado, el aviso llega al panel."))
                .font(.system(size: 13)).foregroundStyle(Tema.tinta).multilineTextAlignment(.center)
            Redondo(simbolo: "checkmark", tamano: 40, descripcion: tr("Vale"), principal: true) { m.control.volver() }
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
