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
    /// Tenis individuales: la serie no usa los pasillos.
    public var sinPasillos: Bool

    public init(id: String, tipo: TipoSerie, nombre: String, deporte: Deporte, nivel: Nivel? = nil,
                categoria: String? = nil, golpes: [Golpe], repeticiones: Int = 1, duraciones: [Int] = [],
                sinPasillos: Bool = false) {
        self.id = id; self.tipo = tipo; self.nombre = nombre; self.deporte = deporte; self.nivel = nivel
        self.categoria = categoria; self.golpes = golpes; self.repeticiones = repeticiones
        self.duraciones = duraciones; self.sinPasillos = sinPasillos
    }
}

/// Una serie puesta en la cola de «Mi entreno».
public struct EnCola: Equatable {
    public var serieId: String
    public var minutos: Int?
    public init(serieId: String, minutos: Int? = nil) { self.serieId = serieId; self.minutos = minutos }
}

/// Lado de la pista en pádel: todos los ejercicios van a ese lado.
public enum Lado: String, CaseIterable {
    case toda, derecha, reves
    public var texto: String {
        switch self {
        case .toda: return "Toda la pista"
        case .derecha: return "Derecha"
        case .reves: return "Revés"
        }
    }
    public static func desde(_ clave: String?) -> Lado { Lado(rawValue: clave ?? "") ?? .toda }
}

/// Opciones del modo partido contra la máquina que manda 2train.
public struct OpcionesPartido: Equatable {
    public var puntos: [Int]
    public var pausaS: Int
    /// El modo partido aún no se ha probado en pista con la máquina real.
    public var sinComprobar: Bool
    public init(puntos: [Int] = [5, 10, 15, 20], pausaS: Int = 15, sinComprobar: Bool = true) {
        self.puntos = puntos; self.pausaS = pausaS; self.sinComprobar = sinComprobar
    }
}

public struct Catalogo: Equatable {
    public var mias: [Serie]          // «Mis series»
    public var preparadas: [Serie]    // «Series preparadas»
    public var entreno: [EnCola]      // «Mi entreno» guardado en el móvil
    /// Órdenes que entiende esta versión de 2train. nil = no lo dice (versión antigua): se supone todo.
    public var ordenes: Set<String>?
    public var deporte: Deporte?
    public var lado: Lado?
    public var partido: OpcionesPartido?
    public init(mias: [Serie] = [], preparadas: [Serie] = [], entreno: [EnCola] = [], ordenes: Set<String>? = nil,
                deporte: Deporte? = nil, lado: Lado? = nil, partido: OpcionesPartido? = nil) {
        self.mias = mias; self.preparadas = preparadas; self.entreno = entreno; self.ordenes = ordenes
        self.deporte = deporte; self.lado = lado; self.partido = partido
    }
    /// ¿2train sabe hacer esta orden? Las pantallas que la necesitan se esconden si no.
    public func admite(_ orden: String) -> Bool { ordenes?.contains(orden) ?? true }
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
    /// Pausa entre series o jugadores (descanso, turno, recarga).
    public var espera: Espera?
    /// A quién le toca golpear (entrenos de varias personas).
    public var jugador: String?
    public var sinPasillos = false
    public var lado: Lado = .toda
    /// Modo partido contra la máquina.
    public var partido: PartidoMaquina?
    /// Partido real entre personas (marcador).
    public var real: PartidoReal?
    /// Estado de Hammer Vision en el móvil.
    public var vision: EstadoVision?
    /// Resumen de la sesión al terminar.
    public var resumen: ResumenSesion?
    public init() {}
}

public struct Espera: Equatable {
    public var tipo: String      // descanso, turno, recarga
    public var segundos: Int
    public init(tipo: String, segundos: Int) { self.tipo = tipo; self.segundos = segundos }
    public var texto: String {
        switch tipo {
        case "turno": return "Cambio de jugador"
        case "recarga": return "Recoger y rellenar"
        default: return "Descanso"
        }
    }
}

/// Partido contra la máquina.
public struct PartidoMaquina: Equatable {
    public var punto = 1
    public var total = 0
    public var tu = 0
    public var maquina = 0
    /// Puntos jugados que aún hay que marcar (¿lo ganaste o lo perdiste?).
    public var porMarcar = 0
    /// Por qué la máquina retiene la bola (por ejemplo, Vision no responde). nil = no la retiene.
    public var retenida: String?
    public init() {}
}

/// Partido real entre personas: el reloj lleva el marcador y 2train lo guarda.
public struct PartidoReal: Equatable {
    public var id = ""
    public var deporte: Deporte = .padel
    public var equipos: [String] = []
    public var sets: [[Int]] = []
    public var juegos: [Int] = [0, 0]
    public var puntos: [String] = ["0", "0"]
    public var n = 0
    public var terminado = false
    public var fin = false
    public var tieBreak: String?     // "normal" o "super"
    public var saca: Int?
    public var sacaNombre: String?
    public var puntoOro = false
    public var ganador: Int?
    /// Equipo al que Hammer Vision propone dar el punto (0 o 1).
    public var propuesta: Int?
    public init() {}
    public func nombre(_ equipo: Int) -> String {
        equipo < equipos.count ? equipos[equipo] : (equipo == 0 ? "Equipo 1" : "Equipo 2")
    }
}

public struct EstadoVision: Equatable {
    public var estado = "parado"     // parado, grabando...
    public var enPantalla = true
    public var jugadas = 0
    public var inicio: Int64?        // ms desde 1970, al empezar a grabar
    public var bateria: Int?
    public var cargando = false
    public var libreMB: Int?
    public var minutos: Int?         // minutos de grabación que quedan
    public var termico: Int?
    public var avisos: [String] = []
    /// Vision solo sigue la pelota, sin grabar.
    public var seguimiento = false
    /// Duraciones posibles de una jugada guardada, en segundos.
    public var jugadaS: [Int] = []
    public var siguiendo = false
    public init() {}
    public var grabando: Bool { estado == "grabando" }
}

public struct ResumenSesion: Equatable {
    public var id = ""
    public var series = 0
    public var hechas = 0
    public var sinAcabar = 0
    public var bolas = 0
    public var minutos = 0
    /// Ya hay un entreno guardado para la próxima: preguntar si sustituir o juntar.
    public var hayProximo = false
    public var guardable = true
    public var aciertos: Int?
    public var intentos: Int?
    public init() {}
}

/// Respuesta del móvil a una orden.
public struct Confirmacion: Equatable {
    public var seq: Int
    public var orden: String
    public var ok: Bool
    public var motivo: String?
    public var mensaje: String
    /// Respuesta a «guardar_jugada»: cuánto se guardó de verdad.
    public var jugada: JugadaGuardada?
    public init(seq: Int, orden: String, ok: Bool, motivo: String? = nil, mensaje: String = "", jugada: JugadaGuardada? = nil) {
        self.seq = seq; self.orden = orden; self.ok = ok; self.motivo = motivo; self.mensaje = mensaje; self.jugada = jugada
    }
}

public struct JugadaGuardada: Equatable {
    public var segundos: Double
    public var pedidos: Int
    public var completo: Bool
    public init(segundos: Double, pedidos: Int = 15, completo: Bool = false) {
        self.segundos = segundos; self.pedidos = pedidos; self.completo = completo
    }
}

/// Frase del entrenador de voz para el reloj.
public struct FraseVoz: Equatable {
    public var n: Int
    public var texto: String
    public var vibra: String        // corta, doble, larga
    public var hablar: Bool
    /// Idioma del entrenador (por ejemplo "es-ES", "en-GB"), que puede ser otro que el de la app.
    /// nil = español, como hasta ahora.
    public var idioma: String?
    public init(n: Int, texto: String, vibra: String = "corta", hablar: Bool = true, idioma: String? = nil) {
        self.n = n; self.texto = texto; self.vibra = vibra; self.hablar = hablar; self.idioma = idioma
    }
}

/// Datos del reloj que 2train usa para decidir dónde suena el entrenador.
public struct InfoReloj: Equatable {
    public var vozDisponible: Bool
    public var motor: String?
    public var volumen: Double?     // 0 a 1
    public var bateria: Int?
    /// Idiomas con voz instalada en el reloj (propuesta: 2train puede usarlo para elegir dónde suena).
    public var idiomas: [String]?
    public init(vozDisponible: Bool, motor: String? = nil, volumen: Double? = nil, bateria: Int? = nil, idiomas: [String]? = nil) {
        self.vozDisponible = vozDisponible; self.motor = motor; self.volumen = volumen; self.bateria = bateria
        self.idiomas = idiomas
    }
}

/// Actividad física medida en el reloj (pasos, pulso, calorías) para 2train.
public struct Actividad: Equatable {
    public var id: String
    public var inicio: Int64
    public var fin: Int64
    public var deporte: Deporte
    public var minutos: Int
    public var pasos: Int?
    public var distanciaM: Int?
    public var kcal: Int?
    public var pulsoMedio: Int?
    public var pulsoMax: Int?
    public var sesionId: String?
    public init(id: String, inicio: Int64, fin: Int64, deporte: Deporte, minutos: Int, pasos: Int? = nil,
                distanciaM: Int? = nil, kcal: Int? = nil, pulsoMedio: Int? = nil, pulsoMax: Int? = nil, sesionId: String? = nil) {
        self.id = id; self.inicio = inicio; self.fin = fin; self.deporte = deporte; self.minutos = minutos
        self.pasos = pasos; self.distanciaM = distanciaM; self.kcal = kcal; self.pulsoMedio = pulsoMedio
        self.pulsoMax = pulsoMax; self.sesionId = sesionId
    }
}

/// Órdenes que el reloj manda al móvil (o al modo demo). Mismo vocabulario que Wear OS y la sesión compartida.
public enum Orden: Equatable {
    case lanzar(serieId: String, minutos: Int?)
    case lanzarEntreno([EnCola])
    case pausar, seguir, parar, siguiente
    case ajustarVelocidad(cambio: Int)
    case ajustarRitmo(cambioS: Double)
    case disparoUnico(efecto: String, velocidad: Int, deporte: Deporte? = nil, x: Double? = nil, y: Double? = nil)
    case averia(mensaje: String, gravedad: String)
    case lanzarPartido(deporte: Deporte, nivel: Nivel, lado: Lado, puntos: Int)
    case marcarPunto(ganado: Bool)
    case elegirDeporte(Deporte)
    case elegirLado(Lado)
    case realPunto(equipo: Int, id: String, t: Int64)
    case realDeshacer(n: Int)
    case realTerminar
    case realPropuesta(accion: String)          // aceptar, corregir, descartar
    case visionEmpezar, visionParar, visionSeguimiento
    case visionJugada(id: String, t: Int64, segundos: Int)
    /// Vision dentro de 2train (rama de unión): guarda los últimos 15 o 30 s.
    case guardarJugada(segundos: Int)
    case resumenGuardar(id: String, modo: String)   // sustituir, juntar
    case resumenCerrar(id: String)
    case actividad(Actividad)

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
        case .lanzarPartido: return "lanzar_partido"
        case .marcarPunto: return "marcar_punto"
        case .elegirDeporte: return "elegir_deporte"
        case .elegirLado: return "elegir_lado"
        case .realPunto: return "real_punto"
        case .realDeshacer: return "real_deshacer"
        case .realTerminar: return "real_terminar"
        case .realPropuesta: return "real_propuesta"
        case .visionEmpezar: return "vision_empezar"
        case .visionParar: return "vision_parar"
        case .visionSeguimiento: return "vision_seguimiento"
        case .visionJugada: return "vision_jugada"
        case .guardarJugada: return "guardar_jugada"
        case .resumenGuardar: return "resumen_guardar"
        case .resumenCerrar: return "resumen_cerrar"
        case .actividad: return "actividad"
        }
    }
}
