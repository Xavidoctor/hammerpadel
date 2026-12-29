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
}

/// Avisos que el reloj convierte en vibración.
public enum Aviso: Equatable { case pausa, sigue, otraRepeticion, otraSerie, fin, disparo }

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

    public let demo = SesionDemo()
    private let transporte: Transporte?
    private var seq = 0
    private var anterior = EstadoSesion()

    public init(transporte: Transporte?) {
        self.transporte = transporte
        demo.alCambiar = { [weak self] _ in self?.alCambiarEstado() }
        transporte?.alRecibir = { [weak self] datos in self?.recibir(datos) }
    }

    /// Pide al móvil catálogo, máquina y estado (al abrir la app).
    public func saludar() {
        transporte?.enviar(ruta: Protocolo.rutaHola, datos: Protocolo.hola()) { _ in }
    }

    // MARK: Datos que se ven

    /// true cuando el móvil ha mandado su catálogo: a partir de ahí manda 2train.
    public var conMovil: Bool { catalogoMovil != nil }
    public var catalogo: Catalogo { catalogoMovil ?? CatalogoDemo.catalogo }
    public var maquina: Maquina { maquinaMovil ?? CatalogoDemo.maquina }
    public var estado: EstadoSesion {
        if let m = estadoMovil, m.estado != .sinEntreno { return m }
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

    public func disparoUnico(efecto: String, velocidad: Int) {
        if conMovil { enviar(.disparoUnico(efecto: efecto, velocidad: velocidad)) }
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

    public func cerrarEntreno() {
        demo.cerrar()
        pila = [.inicio]
        avisar()
    }

    // MARK: Mensajes del móvil

    func recibir(_ datos: Data) {
        guard let m = Protocolo.leer(datos) else { return }
        switch m {
        case let .catalogo(c):
            catalogoMovil = c
            if cola.isEmpty { cola = c.entreno } // su «Mi entreno» como cola de partida
            avisar()
        case let .maquina(mq):
            maquinaMovil = mq
            avisar()
        case let .estado(e):
            estadoMovil = e
            alCambiarEstado()
        case .desconocido:
            break // tipo nuevo de 2train que esta versión aún no pinta
        }
    }

    private func enviar(_ o: Orden) {
        seq += 1
        transporte?.enviar(ruta: Protocolo.rutaOrden, datos: Protocolo.orden(o, seq: seq)) { _ in }
    }

    private func alCambiarEstado() {
        let nuevo = estado
        avisarCambio(anterior, nuevo)
        seguirEntreno(anterior, nuevo)
        anterior = nuevo
        avisar()
    }

    /// Abre el entreno en cuanto arranca (también si lo lanza el móvil) y el resumen al acabar.
    private func seguirEntreno(_ antes: EstadoSesion, _ ahora: EstadoSesion) {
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
