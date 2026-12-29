import Foundation

/// Pantallas del reloj (las mismas que en Wear OS).
public enum Pantalla: Hashable {
    case inicio
    case entrenar
    case misSeries
    case miEntreno
    case preparadas(deporte: Deporte?, nivel: Nivel?)
    case rapido(deporte: Deporte?, modalidad: Modalidad?, nivel: Nivel?)
    case detalle(serieId: String, rapido: Bool)
    case elegirDuracion(serieId: String)
    case enCurso
    case ajustes
    case confirmarParar
    case fin
    case disparoUnico
    case averia
    case averiaEnviada(alMovil: Bool)
    case elegirLado
    case partido                 // preparar el partido contra la máquina
    case partidoReal
    case terminarReal
    case vision
    case pararVision
    case resumen
    case resumenGuardado(juntado: Bool)
    case historial
    case detalleHistorial(id: String)
    case permisoActividad
    case ajustesReloj
}

/// Cómo está el enlace con 2train (la línea de estado del inicio).
public enum Conexion: Equatable {
    case demo, buscando, conectado, sinConexion, appCerrada
    public var texto: String {
        switch self {
        case .demo: return "Modo demo, sin máquina"
        case .buscando: return "Buscando el móvil…"
        case .conectado: return "Conectado a 2TRAIN"
        case .sinConexion: return "Sin conexión con el móvil"
        case .appCerrada: return "Abre 2TRAIN en el móvil"
        }
    }
    public var problema: Bool { self == .sinConexion || self == .appCerrada }
}

/// Avisos que el reloj convierte en vibración.
public enum Aviso: Equatable {
    case pausa, sigue, otraRepeticion, otraSerie, fin, disparo
    /// Frase del entrenador: vibración corta, doble o larga.
    case voz(vibra: String)
    /// El móvil no pudo hacer una orden.
    case error
}

/// Cerebro del reloj, sin interfaz. Si 2train está conectado manda él (catálogo, máquina y entreno)
/// y el reloj solo le pasa órdenes. Si no, todo va en modo demo.
public final class ControlReloj {
    public private(set) var pila: [Pantalla] = [.inicio]
    public private(set) var catalogoMovil: Catalogo?
    public private(set) var maquinaMovil: Maquina?
    public private(set) var estadoMovil: EstadoSesion?
    public private(set) var cola: [EnCola] = []
    public private(set) var minutosElegidos: [String: Int] = [:]
    public private(set) var disparos = 0

    public var alCambiar: (() -> Void)?
    public var alAvisar: ((Aviso) -> Void)?
    /// El entrenador habla: el reloj dice la frase (si su voz está disponible).
    public var alHablar: ((FraseVoz) -> Void)?
    public var alCallar: (() -> Void)?

    /// El jugador eligió «Probar sin máquina».
    public private(set) var modoDemo = false
    public private(set) var appCerrada = false
    public private(set) var alcanzable = false
    /// Última frase del entrenador, para mostrarla un momento encima.
    public private(set) var frase: FraseVoz?
    /// Texto corto de lo último que dijo el móvil sobre una orden (por qué no pudo, o «Jugada guardada»).
    public private(set) var nota: String?
    /// La nota es un error (rojo) o una buena noticia.
    public private(set) var notaEsError = true
    /// Órdenes enviadas que esperan confirmación, por número de envío.
    public private(set) var pendientes: [Int: String] = [:]
    /// Puntos del partido real marcados sin conexión: se reenvían al volver (llevan id, no se duplican).
    public private(set) var realPorEnviar: [Orden] = []
    public private(set) var deporteLocal: Deporte = .padel
    public private(set) var ladoLocal: Lado = .toda
    /// Segundos de la jugada que guarda Vision.
    public private(set) var segundosJugada = 30
    private var resumenVisto = ""

    // Actividad (pulso, pasos, calorías) e historial, como el reloj Wear OS 0.7.1.
    private let almacen: Almacen?
    /// El jugador permitió medir con el reloj. Apagado por defecto.
    public private(set) var medirActividad = false
    /// Mostrar el recuadro de pulso y calorías durante el entreno.
    public private(set) var recuadroActividad = true
    public private(set) var midiendo = false
    public private(set) var medida: MedidaEnVivo?
    public private(set) var historial: [EntradaHistorial] = []
    public private(set) var actividadPorEnviar: [Actividad] = []
    /// La app empieza a medir (deporte) y deja de medir (id de la sesión de 2train si la hay).
    public var alEmpezarMedicion: ((Deporte) -> Void)?
    public var alTerminarMedicion: ((String?) -> Void)?
    private var sinEntrenoDesde: Int64?
    private var sesionDeLaMedicion: String?
    // «Guardar jugada» con Vision dentro de 2train: se repite con el mismo número hasta 24 s.
    private var jugadaEnCurso: (seq: Int, datos: Data, desde: Int64, ultimo: Int64, segundos: Int)?
    public static let esperaJugadaMs: Int64 = 24_000
    public static let repetirJugadaMs: Int64 = 3_000
    private var habiaReal = false
    private var reloj: () -> Int64 = { Int64(Date().timeIntervalSince1970 * 1000) }

    public let demo = SesionDemo()
    private let transporte: Transporte?
    private var seq = 0
    private var anterior = EstadoSesion()

    public init(transporte: Transporte?, almacen: Almacen? = nil) {
        self.transporte = transporte
        self.almacen = almacen
        medirActividad = almacen?.texto("medir") == "si"
        recuadroActividad = almacen?.texto("recuadro") != "no"
        historial = JsonActividad.leerHistorial(almacen?.texto("historial"))
        actividadPorEnviar = JsonActividad.leerCola(almacen?.texto("pendientes"))
        demo.alCambiar = { [weak self] _ in self?.alCambiarEstado() }
        transporte?.alRecibir = { [weak self] datos in self?.recibir(datos) }
        transporte?.alCambiarAlcance = { [weak self] si in self?.cambioDeAlcance(si) }
        alcanzable = transporte?.alcanzable ?? false
    }

    /// Para pruebas: hora fija en los ids del partido real y las jugadas.
    public func usarReloj(_ r: @escaping () -> Int64) { reloj = r }

    /// Pide al móvil catálogo, máquina y estado (al abrir la app y cada vez que vuelve el móvil).
    public func saludar() {
        transporte?.enviar(ruta: Protocolo.rutaHola, datos: Protocolo.hola()) { _ in }
    }

    /// Cuenta a 2train si el reloj puede hablar y cómo está (para «Dónde suena» el entrenador).
    public func contarInfo(_ i: InfoReloj) {
        transporte?.enviar(ruta: Protocolo.rutaInfo, datos: Protocolo.info(i)) { _ in }
    }

    public func entrarEnDemo() { modoDemo = true; pila = [.inicio]; avisar() }
    public func salirDeDemo() { modoDemo = false; demo.cerrar(); pila = [.inicio]; saludar(); avisar() }

    public var conexion: Conexion {
        if modoDemo { return .demo }
        if appCerrada { return .appCerrada }
        if catalogoMovil != nil { return alcanzable ? .conectado : .sinConexion }
        return .buscando
    }

    /// El transporte avisa de que el móvil aparece o desaparece.
    public func cambioDeAlcance(_ si: Bool) {
        alcanzable = si
        if si { saludar(); reenviarReal(); enviarActividad() }
        avisar()
    }

    // MARK: Datos que se ven

    /// true cuando el móvil ha mandado su catálogo: a partir de ahí manda 2train.
    public var conMovil: Bool { catalogoMovil != nil && !modoDemo }

    /// ¿Se puede ofrecer esta función? Con el móvil, si su 2train la anuncia; en demo, solo lo que el demo sabe hacer.
    public func admite(_ orden: String) -> Bool {
        if conMovil { return catalogo.admite(orden) }
        return ["lanzar", "lanzar_entreno", "pausar", "seguir", "parar", "siguiente", "ajustar_velocidad",
                "ajustar_ritmo", "disparo_unico", "averia", "elegir_deporte", "elegir_lado"].contains(orden)
    }

    public var deporte: Deporte { conMovil ? (catalogo.deporte ?? deporteLocal) : deporteLocal }
    public var lado: Lado { conMovil ? (catalogo.lado ?? ladoLocal) : ladoLocal }
    public var opcionesPartido: OpcionesPartido { catalogo.partido ?? OpcionesPartido() }
    public var real: PartidoReal? { estadoMovil?.real }
    public var vision: EstadoVision? { estadoMovil?.vision }
    public var resumen: ResumenSesion? { estadoMovil?.resumen }
    public var catalogo: Catalogo { catalogoMovil ?? CatalogoDemo.catalogo }
    public var maquina: Maquina { maquinaMovil ?? CatalogoDemo.maquina }
    public var estado: EstadoSesion {
        if conMovil, let m = estadoMovil, m.estado != .sinEntreno { return m }
        return demo.estado
    }
    public var pantalla: Pantalla { pila.last ?? .inicio }

    public func buscar(_ id: String) -> Serie? { catalogo.buscar(id) }

    public func minutos(de s: Serie) -> Int? {
        guard !s.duraciones.isEmpty else { return nil }
        if let m = minutosElegidos[s.id], s.duraciones.contains(m) { return m }
        return s.duraciones.first { $0 == CatalogoDemo.minutosPorDefecto } ?? s.duraciones.first
    }

    public func elegirMinutos(_ s: Serie, _ m: Int) { minutosElegidos[s.id] = m; avisar() }

    // MARK: Navegación

    public func ir(_ p: Pantalla) { pila.append(p); avisar() }

    public func volver() {
        if pila.count > 1 { pila.removeLast(); avisar() }
    }

    /// Volver con el gesto o la corona. Devuelve false si ya está en el inicio.
    @discardableResult
    public func volverConGesto() -> Bool {
        switch pantalla {
        case .inicio: return false
        case .fin: cerrarEntreno()
        case .confirmarParar: seguirTrasParar()
        case .resumen: cerrarResumen()
        case .resumenGuardado: pila = [.inicio]; avisar()
        default: volver() // en el entreno vuelve al inicio sin parar la máquina
        }
        return true
    }

    /// La navegación del sistema (atrás de watchOS) cambió el camino. Si quitó la pregunta de Parar,
    /// equivale a «Seguir»; si quitó el resumen, a «Hecho».
    public func caminoDelSistema(_ camino: [Pantalla]) {
        let nuevo = [Pantalla.inicio] + camino
        guard nuevo != pila else { return }
        let quitadas = pila.count > nuevo.count ? Array(pila[nuevo.count...]) : []
        if quitadas.contains(.fin) { cerrarEntreno(); return }
        if quitadas.contains(.resumen) { cerrarResumen(); return }
        pila = nuevo
        if quitadas.contains(.confirmarParar), estado.estado == .enPausa { ordenar(.seguir) }
        avisar()
    }

    // MARK: Órdenes

    public func lanzar(_ s: Serie, minutos: Int?) {
        if conMovil { enviar(.lanzar(serieId: s.id, minutos: minutos)) } else { demo.lanzar(s, minutos: minutos) }
    }

    public func anadirACola(_ s: Serie, minutos: Int?) { cola.append(EnCola(serieId: s.id, minutos: minutos)); avisar() }
    public func quitarDeCola(_ i: Int) { if cola.indices.contains(i) { cola.remove(at: i); avisar() } }
    public func subirEnCola(_ i: Int) {
        guard i > 0, cola.indices.contains(i) else { return }
        cola.swapAt(i, i - 1); avisar()
    }
    public func vaciarCola() { cola = []; avisar() }

    public func lanzarEntreno() {
        guard !cola.isEmpty else { return }
        if conMovil { enviar(.lanzarEntreno(cola)) }
        else { demo.lanzarEntreno(cola.compactMap { c in buscar(c.serieId).map { ($0, c.minutos) } }) }
    }

    public func ordenar(_ o: Orden) {
        if estado.origen == .movil || conMovil { enviar(o) } else { demo.ejecutar(o) }
    }

    public func pausarOSeguir() {
        switch estado.estado {
        case .enMarcha: ordenar(.pausar)
        case .enPausa: ordenar(.seguir)
        default: break
        }
    }

    /// Botón Parar (igual que en el móvil): la máquina para al primer toque y luego pregunta.
    public func parar() {
        if estado.estado == .enMarcha { ordenar(.pausar) }
        ir(.confirmarParar)
    }

    public func seguirTrasParar() {
        volver()
        if estado.estado == .enPausa { ordenar(.seguir) }
    }

    public func terminar() {
        volver() // primero se cierra la pregunta: al terminar se abre el resumen
        ordenar(.parar)
    }

    /// «Una bola». Con sitio (x, y de 0 a 1) si el jugador lo tocó en la pista.
    public func disparoUnico(efecto: String, velocidad: Int, x: Double? = nil, y: Double? = nil) {
        if conMovil { enviar(.disparoUnico(efecto: efecto, velocidad: velocidad, deporte: deporte, x: x, y: y)) }
        disparos += 1
        alAvisar?(.disparo)
        avisar()
    }

    public func avisarAveria(mensaje: String, gravedad: String) {
        let alMovil = conMovil
        if alMovil { enviar(.averia(mensaje: mensaje, gravedad: gravedad)) }
        pila = [.inicio, .averiaEnviada(alMovil: alMovil)]
        avisar()
    }

    // MARK: Deporte y lado

    public func elegirDeporte(_ d: Deporte) {
        deporteLocal = d
        if conMovil { enviar(.elegirDeporte(d)) }
        avisar()
    }

    public func elegirLado(_ l: Lado) {
        ladoLocal = l
        if conMovil { enviar(.elegirLado(l)) }
        if pantalla == .elegirLado { volver() } else { avisar() }
    }

    // MARK: Partido contra la máquina

    public func lanzarPartido(nivel: Nivel, puntos: Int) {
        guard conMovil else { return }
        enviar(.lanzarPartido(deporte: deporte, nivel: nivel, lado: lado, puntos: puntos))
    }

    public func marcarPunto(ganado: Bool) { enviar(.marcarPunto(ganado: ganado)) }

    // MARK: Partido real

    /// Punto para un equipo (0 o 1). Lleva id: si se manda dos veces, 2train lo cuenta una.
    public func realPunto(_ equipo: Int) {
        let t = reloj()
        let o = Orden.realPunto(equipo: equipo, id: "p-" + String(t, radix: 16), t: t)
        enviar(o) { [weak self] llego in
            guard let self, !llego else { return }
            self.realPorEnviar.append(o)
            self.avisar()
        }
    }

    public func realDeshacer() { enviar(.realDeshacer(n: real?.n ?? 0)) }
    public func realTerminar() { enviar(.realTerminar); if pantalla == .terminarReal { volver() } }
    /// Respuesta a lo que propone Hammer Vision: aceptar, corregir (es del otro) o descartar.
    public func realPropuesta(_ accion: String) { enviar(.realPropuesta(accion: accion)) }

    private func reenviarReal() {
        let lista = realPorEnviar
        realPorEnviar = []
        for o in lista {
            enviar(o) { [weak self] llego in if !llego { self?.realPorEnviar.append(o) } }
        }
    }

    // MARK: Vision

    public func visionEmpezar() { enviar(.visionEmpezar) }
    public func visionSeguimiento() { enviar(.visionSeguimiento) }
    public func visionParar() {
        enviar(.visionParar)
        if pantalla == .pararVision { volver() }
    }

    /// Con Vision dentro de 2train usa «guardar_jugada» (15 o 30 s, se repite hasta 24 s con el mismo
    /// número para que no se guarde dos veces); con Vision como app aparte, «vision_jugada».
    public func guardarJugada() {
        let t = reloj()
        if conMovil && catalogo.admite("guardar_jugada") {
            let s = segundosJugada == 30 ? 30 : 15
            seq += 1
            let datos = Protocolo.orden(.guardarJugada(segundos: s), seq: seq)
            pendientes[seq] = "guardar_jugada"
            jugadaEnCurso = (seq, datos, t, t, s)
            transporte?.enviar(ruta: Protocolo.rutaOrden, datos: datos) { _ in }
        } else {
            enviar(.visionJugada(id: "j-" + String(t, radix: 16), t: t, segundos: segundosJugada))
        }
    }

    /// true mientras se espera la respuesta a «Guardar jugada».
    public var guardandoJugada: Bool { jugadaEnCurso != nil }

    /// Cambia los segundos de la jugada entre los que ofrece Vision (15 o 30 con Vision en 2train).
    public func otrosSegundos() {
        let enUnion = conMovil && catalogo.admite("guardar_jugada")
        let opciones = enUnion ? [15, 30] : (vision?.jugadaS.isEmpty == false ? vision!.jugadaS : [15, 30, 60])
        let i = opciones.firstIndex(of: segundosJugada).map { ($0 + 1) % opciones.count } ?? 0
        segundosJugada = opciones[i]
        avisar()
    }

    // MARK: Resumen de la sesión

    /// «Guardar para la próxima». Si ya hay un próximo entreno, modo «sustituir» o «juntar».
    public func guardarResumen(modo: String = "sustituir") {
        guard let r = resumen else { return }
        enviar(.resumenGuardar(id: r.id, modo: modo))
        pila = [.inicio, .resumenGuardado(juntado: modo == "juntar")]
        avisar()
    }

    public func cerrarResumen() {
        if let r = resumen { enviar(.resumenCerrar(id: r.id)) }
        pila = [.inicio]
        avisar()
    }

    public func cerrarEntreno() {
        demo.cerrar()
        pila = [.inicio]
        avisar()
    }

    // MARK: Mensajes del móvil

    /// Un mensaje del móvil (normalmente lo llama el transporte).
    public func recibir(_ datos: Data) {
        guard let m = Protocolo.leer(datos) else { return }
        switch m {
        case let .catalogo(c):
            catalogoMovil = c
            appCerrada = false
            enviarActividad()
            if cola.isEmpty { cola = c.entreno } // su «Mi entreno» como cola de partida
            avisar()
        case let .maquina(mq):
            maquinaMovil = mq
            avisar()
        case let .estado(e):
            estadoMovil = e
            appCerrada = false
            alCambiarEstado()
        case let .confirmacion(c):
            let orden = pendientes.removeValue(forKey: c.seq) ?? c.orden
            if let j = jugadaEnCurso, j.seq == c.seq {
                jugadaEnCurso = nil
                if c.ok {
                    let s = c.jugada.map { max(Int($0.segundos.rounded()), 1) } ?? j.segundos
                    nota = c.jugada?.completo == false && !c.mensaje.isEmpty ? c.mensaje : "Jugada guardada · \(s) s"
                    notaEsError = false
                    alAvisar?(.disparo)
                } else {
                    nota = c.mensaje.isEmpty ? "No se pudo guardar la jugada" : c.mensaje
                    notaEsError = true
                    alAvisar?(.error)
                }
            } else if c.ok { if notaEsError { nota = nil } }
            else {
                nota = c.mensaje.isEmpty ? "2train no pudo hacer «\(orden)»" : c.mensaje
                notaEsError = true
                alAvisar?(.error)
            }
            avisar()
        case let .enlace(cerrada):
            appCerrada = cerrada
            avisar()
        case let .voz(f):
            frase = f
            alAvisar?(.voz(vibra: f.vibra))
            if f.hablar { alHablar?(f) }
            avisar()
        case .vozParar:
            frase = nil
            alCallar?()
            avisar()
        case .desconocido:
            break // tipo nuevo de 2train que esta versión aún no pinta
        }
    }

    // MARK: Latido (cada 250 ms desde la app)

    /// Repite «guardar_jugada» si no hay respuesta y cierra la actividad tras 20 min sin entreno.
    public func latido() {
        let ahora = reloj()
        if let j = jugadaEnCurso {
            if ahora - j.desde >= Self.esperaJugadaMs {
                jugadaEnCurso = nil
                pendientes.removeValue(forKey: j.seq)
                nota = "Sin respuesta de 2train: la jugada puede no haberse guardado"
                notaEsError = true
                alAvisar?(.error)
                avisar()
            } else if ahora - j.ultimo >= Self.repetirJugadaMs {
                jugadaEnCurso?.ultimo = ahora
                transporte?.enviar(ruta: Protocolo.rutaOrden, datos: j.datos) { _ in }
            }
        }
        if midiendo {
            let hay = hayEntreno
            if hay { sinEntrenoDesde = nil } else if sinEntrenoDesde == nil { sinEntrenoDesde = ahora }
            if ReglasActividad.debeCerrar(midiendo: true, hayEntreno: hay,
                                          sinEntrenoDesdeMs: sinEntrenoDesde.map { ahora - $0 }) {
                terminarMedicion()
            }
        }
    }

    // MARK: Actividad

    private var hayEntreno: Bool {
        estado.estado.activo || (conMovil && real.map { !$0.terminado } == true)
    }

    /// El jugador permite (o deja de permitir) medir pulso y pasos con el reloj.
    public func permitirActividad(_ si: Bool) {
        medirActividad = si
        almacen?.guardar(si ? "si" : "no", "medir")
        if !si && midiendo { terminarMedicion() }
        if pantalla == .permisoActividad { volver() } else { avisar() }
    }

    public func cambiarRecuadro() {
        recuadroActividad.toggle()
        almacen?.guardar(recuadroActividad ? "si" : "no", "recuadro")
        avisar()
    }

    /// La app manda lo que va midiendo (para el recuadro).
    public func actualizarMedida(_ m: MedidaEnVivo) { medida = m; avisar() }

    private func empezarMedicion() {
        guard medirActividad, !midiendo else { return }
        midiendo = true
        sinEntrenoDesde = nil
        sesionDeLaMedicion = nil
        medida = nil
        alEmpezarMedicion?(estado.origen == .movil ? estado.deporte : (real?.deporte ?? estado.deporte))
    }

    private func terminarMedicion() {
        guard midiendo else { return }
        midiendo = false
        medida = nil
        alTerminarMedicion?(sesionDeLaMedicion)
        avisar()
    }

    /// La app terminó de medir: se guarda en «Últimos entrenos» y se manda a 2train (o espera al móvil).
    public func registrarActividad(_ a: Actividad) {
        historial = ReglasActividad.apuntar(historial, EntradaHistorial(id: a.sesionId ?? a.id, fecha: a.fin, actividad: a))
        actividadPorEnviar = ReglasActividad.encolar(actividadPorEnviar, a)
        guardarActividad()
        enviarActividad()
        avisar()
    }

    private func enviarActividad() {
        guard conMovil, alcanzable, catalogo.admite("actividad") else { return }
        for a in actividadPorEnviar {
            enviar(.actividad(a)) { [weak self] llego in
                guard let self, llego else { return }
                self.actividadPorEnviar.removeAll { $0.id == a.id }
                self.guardarActividad()
                self.avisar()
            }
        }
    }

    private func guardarActividad() {
        almacen?.guardar(JsonActividad.historial(historial), "historial")
        almacen?.guardar(JsonActividad.cola(actividadPorEnviar), "pendientes")
    }

    public func entradaHistorial(_ id: String) -> EntradaHistorial? { historial.first { $0.id == id } }

    /// Quita la frase del entrenador o la nota (la interfaz lo llama pasado un rato).
    public func olvidarFrase() { frase = nil; avisar() }
    public func olvidarNota() { nota = nil; avisar() }

    private func enviar(_ o: Orden, alTerminar: ((Bool) -> Void)? = nil) {
        seq += 1
        let n = seq
        pendientes[n] = o.clave
        if pendientes.count > 20, let viejo = pendientes.keys.min() { pendientes.removeValue(forKey: viejo) }
        transporte?.enviar(ruta: Protocolo.rutaOrden, datos: Protocolo.orden(o, seq: n)) { [weak self] llego in
            if !llego { self?.pendientes.removeValue(forKey: n) }
            alTerminar?(llego)
        }
    }

    private func alCambiarEstado() {
        if let r = estadoMovil?.resumen, conMovil, r.id != resumenVisto {
            var copia = r
            copia.guardable = false
            historial = ReglasActividad.apuntar(historial, EntradaHistorial(id: r.id, fecha: reloj(), resumen: copia))
            guardarActividad()
            if midiendo { sesionDeLaMedicion = r.id; terminarMedicion() }
        }
        if hayEntreno { empezarMedicion() }
        else if midiendo && demo.estado.estado == .terminado && estadoMovil?.estado != .enMarcha && !conMovil {
            terminarMedicion()
        }
        let nuevo = estado
        avisarCambio(anterior, nuevo)
        seguirEntreno(anterior, nuevo)
        anterior = nuevo
        avisar()
    }

    /// Abre el entreno en cuanto arranca (también si lo lanza el móvil) y el resumen al acabar.
    private func seguirEntreno(_ antes: EstadoSesion, _ ahora: EstadoSesion) {
        if conMovil, let r = resumen, r.id != resumenVisto {
            resumenVisto = r.id
            pila = [.inicio, .resumen]
            return
        }
        let hayReal = conMovil && real.map { !$0.terminado } == true
        defer { habiaReal = hayReal }
        if hayReal && !habiaReal && ![.partidoReal, .terminarReal].contains(pantalla) {
            pila = [.inicio, .partidoReal]
            return
        }
        let deEntreno: [Pantalla] = [.enCurso, .ajustes, .confirmarParar]
        let arranca = ahora.estado.activo && (antes.estado == .sinEntreno || antes.estado == .terminado)
        if arranca && !deEntreno.contains(pantalla) {
            pila = [.inicio, .enCurso]
        } else if ahora.estado == .terminado && antes.estado != .terminado {
            pila = [.inicio, .fin]
        } else if ahora.estado == .sinEntreno && deEntreno.contains(pantalla) {
            pila = [.inicio]
        }
    }

    private func avisarCambio(_ antes: EstadoSesion, _ ahora: EstadoSesion) {
        let aviso: Aviso?
        if ahora.estado == .terminado && antes.estado != .terminado { aviso = .fin }
        else if ahora.estado == .enPausa && antes.estado == .enMarcha { aviso = .pausa }
        else if ahora.estado == .enMarcha && antes.estado == .enPausa { aviso = .sigue }
        else if ahora.estado == .enMarcha && antes.estado == .enMarcha && ahora.serieEnCola != antes.serieEnCola { aviso = .otraSerie }
        else if ahora.estado == .enMarcha && antes.estado == .enMarcha && ahora.repeticion != antes.repeticion { aviso = .otraRepeticion }
        else { aviso = nil }
        if let aviso { alAvisar?(aviso) }
    }

    private func avisar() { alCambiar?() }
}
