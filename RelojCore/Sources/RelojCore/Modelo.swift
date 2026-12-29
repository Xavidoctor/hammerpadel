import Foundation

// Nombres iguales en móvil, reloj, panel y web:
// bola = un lanzamiento; serie = secuencia de bolas que se repite; repetición = cada vuelta;
// entreno («Mi entreno») = la cola de series del día.

/// Una bola de la serie: a qué zona va y cómo.
public struct Golpe: Equatable {
    public var zona: String          // p. ej. "Fondo · derecha"
    public var efecto: String        // Plano, Topspin, Cortado, Liftado
    public var velocidad: Int        // 1 a 10
    public var segundos: Double      // tiempo hasta la siguiente bola
    /// Dónde bota, en el lado del jugador: x de 0 (revés) a 1 (derecha), y de 0 (red) a 1 (fondo).
    public var x: Double?
    public var y: Double?
    /// El JSON tal como llegó, con los campos que esta versión aún no conoce.
    public var crudo: [String: Any] = [:]

    public init(zona: String, efecto: String, velocidad: Int, segundos: Double,
                x: Double? = nil, y: Double? = nil, crudo: [String: Any] = [:]) {
        self.zona = zona; self.efecto = efecto; self.velocidad = velocidad
        self.segundos = segundos; self.x = x; self.y = y; self.crudo = crudo
    }

    /// Punto de bote. Si el móvil no lo manda, se calcula por el nombre de la zona (igual que en Wear OS).
    public func bote() -> (x: Double, y: Double) {
        if let x, let y { return (min(max(x, 0), 1), min(max(y, 0), 1)) }
        let z = zona.lowercased()
        let esquina = z.contains("esquina")
        let px: Double
        if z.contains("revés") || z.contains("reves") { px = esquina ? 0.1 : 0.27 }
        else if z.contains("derecha") { px = esquina ? 0.9 : 0.73 }
        else { px = 0.5 }
        let py: Double
        if z.contains("red") { py = 0.2 }
        else if z.contains("media") { py = 0.5 }
        else if esquina { py = 0.92 }
        else if z.contains("fondo") { py = 0.82 }
        else { py = 0.6 }
        return (px, py)
    }

    public static func == (a: Golpe, b: Golpe) -> Bool {
        a.zona == b.zona && a.efecto == b.efecto && a.velocidad == b.velocidad
            && a.segundos == b.segundos && a.x == b.x && a.y == b.y
    }
}

public enum Deporte: String, CaseIterable {
    case padel, tenis
    public var texto: String { self == .padel ? "Pádel" : "Tenis" }
}

public enum Modalidad: String, CaseIterable {
    case individuales, dobles
    public var texto: String { self == .individuales ? "Individuales" : "Dobles" }
    public var detalle: String { self == .individuales ? "Sin pasillos" : "Con pasillos" }
}

public enum Nivel: String, CaseIterable {
    case iniciacion, intermedio, avanzado
    public var texto: String {
        switch self {
        case .iniciacion: return "Iniciación"
        case .intermedio: return "Intermedio"
        case .avanzado: return "Avanzado"
        }
    }
}

public enum TipoSerie { case mia, preparada }

/// Una SERIE (preparada o de las mías). El reloj no las crea ni las edita.
public struct Serie: Equatable {
    public var id: String
    public var tipo: TipoSerie
    public var nombre: String
    public var deporte: Deporte
    public var nivel: Nivel?
    public var categoria: String?
    public var golpes: [Golpe]
    public var repeticiones: Int
    /// Minutos que se pueden elegir. Vacío: se usan las repeticiones.
    public var duraciones: [Int]

    public init(id: String, tipo: TipoSerie, nombre: String, deporte: Deporte, nivel: Nivel? = nil,
                categoria: String? = nil, golpes: [Golpe], repeticiones: Int = 1, duraciones: [Int] = []) {
        self.id = id; self.tipo = tipo; self.nombre = nombre; self.deporte = deporte; self.nivel = nivel
        self.categoria = categoria; self.golpes = golpes; self.repeticiones = repeticiones
        self.duraciones = duraciones
    }
}

/// Una serie puesta en la cola de «Mi entreno».
public struct EnCola: Equatable {
    public var serieId: String
    public var minutos: Int?
    public init(serieId: String, minutos: Int? = nil) { self.serieId = serieId; self.minutos = minutos }
}

public struct Catalogo: Equatable {
    public var mias: [Serie]          // «Mis series»
    public var preparadas: [Serie]    // «Series preparadas»
    public var entreno: [EnCola]      // «Mi entreno» guardado en el móvil
    public init(mias: [Serie] = [], preparadas: [Serie] = [], entreno: [EnCola] = []) {
        self.mias = mias; self.preparadas = preparadas; self.entreno = entreno
    }
    public func buscar(_ id: String) -> Serie? { (mias + preparadas).first { $0.id == id } }
}

public struct Maquina: Equatable {
    public var nombre: String
    public var conectada: Bool
    public var bateria: Int?
    /// Máquina de alquiler sin reserva activa: el reloj no deja lanzar.
    public var bloqueada: Bool
    public init(nombre: String = "", conectada: Bool = false, bateria: Int? = nil, bloqueada: Bool = false) {
        self.nombre = nombre; self.conectada = conectada; self.bateria = bateria; self.bloqueada = bloqueada
    }
}

public enum Estado: String {
    case sinEntreno = "sin_entreno"
    case enMarcha = "en_marcha"
    case enPausa = "en_pausa"
    case terminado

    /// Un estado que esta versión no conoce se trata como «sin entreno», nunca como error.
    public static func desde(_ clave: String?) -> Estado { Estado(rawValue: clave ?? "") ?? .sinEntreno }
    public var activo: Bool { self == .enMarcha || self == .enPausa }
}

public enum Origen { case demo, movil }

/// Lo que el reloj enseña durante el entreno.
public struct EstadoSesion: Equatable {
    public var estado: Estado = .sinEntreno
    public var nombre = ""
    public var deporte: Deporte = .padel
    public var bolaEnSerie = 0        // empieza en 1
    public var bolasPorSerie = 0
    public var repeticion = 0         // empieza en 1
    public var repeticiones = 0
    public var serieEnCola = 0        // posición en «Mi entreno», empieza en 1
    public var seriesEnCola = 0
    public var bolasLanzadas = 0
    public var golpe: Golpe?
    public var siguiente: Golpe?
    public var transcurridoS = 0
    public var restanteS = 0
    public var origen: Origen = .demo
    public init() {}
}

/// Órdenes que el reloj manda al móvil (o al modo demo). Mismo vocabulario que Wear OS y la sesión compartida.
public enum Orden: Equatable {
    case lanzar(serieId: String, minutos: Int?)
    case lanzarEntreno([EnCola])
    case pausar, seguir, parar, siguiente
    case ajustarVelocidad(cambio: Int)
    case ajustarRitmo(cambioS: Double)
    case disparoUnico(efecto: String, velocidad: Int)
    case averia(mensaje: String, gravedad: String)

    public var clave: String {
        switch self {
        case .lanzar: return "lanzar"
        case .lanzarEntreno: return "lanzar_entreno"
        case .pausar: return "pausar"
        case .seguir: return "seguir"
        case .parar: return "parar"
        case .siguiente: return "siguiente"
        case .ajustarVelocidad: return "ajustar_velocidad"
        case .ajustarRitmo: return "ajustar_ritmo"
        case .disparoUnico: return "disparo_unico"
        case .averia: return "averia"
        }
    }
}
