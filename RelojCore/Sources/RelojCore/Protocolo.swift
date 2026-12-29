import Foundation

/// Mensajes entre el reloj y la app 2train del móvil, en JSON UTF-8.
/// Son los mismos que usa el reloj Wear OS (docs/PROTOCOLO-RELOJ.md); solo cambia el transporte.
///
/// Reglas para que un cambio en 2train no obligue a reescribir el reloj:
/// - Un campo que no se conoce se ignora (y se guarda en `crudo`).
/// - Un campo que falta toma un valor por defecto.
/// - Un tipo de mensaje que no se conoce se devuelve como `.desconocido`, sin fallar.
/// - Una versión `v` mayor que la nuestra se lee igual: solo se usan los campos conocidos.
public enum Protocolo {
    public static let version = 1

    public static let rutaHola = "/2train/reloj/hola"           // reloj -> móvil
    public static let rutaOrden = "/2train/reloj/orden"         // reloj -> móvil
    public static let rutaCatalogo = "/2train/reloj/catalogo"   // móvil -> reloj
    public static let rutaMaquina = "/2train/reloj/maquina"     // móvil -> reloj
    public static let rutaEstado = "/2train/reloj/estado"       // móvil -> reloj

    public enum Mensaje {
        case catalogo(Catalogo)
        case maquina(Maquina)
        case estado(EstadoSesion)
        /// Tipo nuevo que esta versión del reloj no sabe pintar. Se ignora sin error.
        case desconocido(tipo: String, json: [String: Any])
    }

    // MARK: Reloj -> móvil

    public static func hola(capacidades: [String] = Protocolo.capacidades) -> Data {
        datos(["v": version, "tipo": "hola", "reloj": "apple_watch", "capacidades": capacidades])
    }

    /// Lo que sabe hacer este reloj. 2train puede usarlo para no mandar lo que no entiende.
    public static let capacidades = ["series", "mi_entreno", "disparo_unico", "averia", "ajustes", "pista"]

    public static func orden(_ orden: Orden, seq: Int) -> Data {
        var j: [String: Any] = ["v": version, "tipo": "orden", "orden": orden.clave, "seq": seq]
        switch orden {
        case let .lanzar(serieId, minutos):
            j["entrenoId"] = serieId
            if let minutos { j["minutos"] = minutos }
        case let .lanzarEntreno(cola):
            j["series"] = cola.map { c -> [String: Any] in
                var s: [String: Any] = ["id": c.serieId]
                if let m = c.minutos { s["minutos"] = m }
                return s
            }
        case let .ajustarVelocidad(cambio): j["cambio"] = cambio
        case let .ajustarRitmo(cambioS): j["cambioS"] = cambioS
        case let .disparoUnico(efecto, velocidad): j["efecto"] = efecto; j["velocidad"] = velocidad
        case let .averia(mensaje, gravedad): j["mensaje"] = mensaje; j["gravedad"] = gravedad
        case .pausar, .seguir, .parar, .siguiente: break
        }
        return datos(j)
    }

    // MARK: Móvil -> reloj

    /// Lee cualquier mensaje del móvil. Devuelve nil solo si no es JSON.
    public static func leer(_ datos: Data) -> Mensaje? {
        guard let j = (try? JSONSerialization.jsonObject(with: datos)) as? [String: Any] else { return nil }
        switch j["tipo"] as? String ?? "" {
        case "catalogo": return .catalogo(catalogo(j))
        case "maquina": return .maquina(maquina(j))
        case "estado": return .estado(estado(j))
        case let otro: return .desconocido(tipo: otro, json: j)
        }
    }

    public static func catalogo(_ j: [String: Any]) -> Catalogo {
        Catalogo(
            mias: series(j["mias"], tipo: .mia),
            preparadas: series(j["preparadas"], tipo: .preparada),
            entreno: lista(j["entreno"]).compactMap { c in
                guard let id = texto(c["id"]), !id.isEmpty else { return nil }
                return EnCola(serieId: id, minutos: entero(c["minutos"]))
            }
        )
    }

    public static func maquina(_ j: [String: Any]) -> Maquina {
        Maquina(nombre: texto(j["nombre"]) ?? "", conectada: logico(j["conectada"]),
                bateria: entero(j["bateria"]), bloqueada: logico(j["bloqueada"]))
    }

    public static func estado(_ j: [String: Any]) -> EstadoSesion {
        var e = EstadoSesion()
        e.estado = Estado.desde(texto(j["estado"]))
        e.nombre = texto(j["nombre"]) ?? ""
        e.deporte = deporte(j["deporte"])
        e.bolaEnSerie = entero(j["bolaEnSerie"]) ?? 0
        e.bolasPorSerie = entero(j["bolasPorSerie"]) ?? 0
        e.repeticion = entero(j["repeticion"]) ?? 0
        e.repeticiones = entero(j["repeticiones"]) ?? 0
        let cola = j["cola"] as? [String: Any]
        e.serieEnCola = entero(cola?["posicion"]) ?? 0
        e.seriesEnCola = entero(cola?["total"]) ?? 0
        e.bolasLanzadas = entero(j["bolasLanzadas"]) ?? 0
        e.golpe = (j["golpe"] as? [String: Any]).map(golpe)
        e.siguiente = (j["siguiente"] as? [String: Any]).map(golpe)
        e.transcurridoS = entero(j["transcurridoS"]) ?? 0
        e.restanteS = entero(j["restanteS"]) ?? 0
        e.origen = .movil
        return e
    }

    // MARK: Piezas

    static func series(_ valor: Any?, tipo: TipoSerie) -> [Serie] {
        lista(valor).compactMap { s in
            guard let id = texto(s["id"]), !id.isEmpty else { return nil }
            return Serie(
                id: id, tipo: tipo,
                nombre: texto(s["nombre"]) ?? "",
                deporte: deporte(s["deporte"]),
                nivel: texto(s["nivel"]).flatMap { Nivel(rawValue: $0.lowercased()) },
                categoria: texto(s["categoria"]).flatMap { $0.isEmpty ? nil : $0 },
                golpes: lista(s["golpes"]).map(golpe),
                repeticiones: max(entero(s["repeticiones"]) ?? 1, 1),
                duraciones: (s["duraciones"] as? [Any] ?? []).compactMap(entero)
            )
        }
    }

    static func golpe(_ j: [String: Any]) -> Golpe {
        Golpe(zona: texto(j["zona"]) ?? "", efecto: texto(j["efecto"]) ?? "",
              velocidad: entero(j["velocidad"]) ?? 0, segundos: decimal(j["segundos"]) ?? 3.0,
              x: decimal(j["x"]), y: decimal(j["y"]), crudo: j)
    }

    static func deporte(_ v: Any?) -> Deporte { (texto(v)?.lowercased() == "tenis") ? .tenis : .padel }
    static func lista(_ v: Any?) -> [[String: Any]] { (v as? [Any] ?? []).compactMap { $0 as? [String: Any] } }
    static func texto(_ v: Any?) -> String? { v as? String }
    static func logico(_ v: Any?) -> Bool { (v as? Bool) ?? ((v as? NSNumber)?.boolValue ?? false) }
    static func entero(_ v: Any?) -> Int? {
        if let n = v as? Int { return n }
        if let d = v as? Double { return Int(d.rounded()) }
        if let n = v as? NSNumber { return n.intValue }
        return nil
    }
    static func decimal(_ v: Any?) -> Double? {
        if let d = v as? Double { return d }
        if let n = v as? Int { return Double(n) }
        if let n = v as? NSNumber { return n.doubleValue }
        return nil
    }

    static func datos(_ j: [String: Any]) -> Data {
        (try? JSONSerialization.data(withJSONObject: j, options: [.sortedKeys])) ?? Data()
    }
}
