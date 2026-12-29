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
    public static let rutaInfo = "/2train/reloj/info"           // reloj -> móvil
    public static let rutaConfirmacion = "/2train/reloj/confirmacion" // móvil -> reloj
    public static let rutaEnlace = "/2train/reloj/enlace"       // móvil -> reloj
    public static let rutaVoz = "/2train/reloj/voz"             // móvil -> reloj

    /// Ruta en la que viaja cada mensaje del reloj.
    public static func ruta(de orden: Orden) -> String { rutaOrden }

    public enum Mensaje {
        case catalogo(Catalogo)
        case maquina(Maquina)
        case estado(EstadoSesion)
        case confirmacion(Confirmacion)
        /// 2train dice que su app está cerrada (o abierta otra vez).
        case enlace(appCerrada: Bool)
        case voz(FraseVoz)
        case vozParar
        /// Tipo nuevo que esta versión del reloj no sabe pintar. Se ignora sin error.
        case desconocido(tipo: String, json: [String: Any])
    }

    // MARK: Reloj -> móvil

    /// Saludo: va vacío. 2train contesta con catálogo, máquina y estado.
    public static func hola() -> Data { Data() }

    /// Lo que el reloj cuenta de sí mismo (voz, volumen, batería).
    public static func info(_ i: InfoReloj) -> Data {
        var j: [String: Any] = ["v": version, "tipo": "info"]
        var voz: [String: Any] = ["disponible": i.vozDisponible]
        if let m = i.motor { voz["motor"] = m }
        j["voz"] = voz
        if let v = i.volumen { j["volumen"] = (v * 100).rounded() / 100 }
        if let b = i.bateria { j["bateria"] = b }
        if let l = i.idiomas { voz["idiomas"] = l; j["voz"] = voz }
        return datos(j)
    }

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
        case let .disparoUnico(efecto, velocidad, deporte, x, y):
            j["efecto"] = efecto; j["velocidad"] = velocidad
            if let deporte { j["deporte"] = deporte.rawValue }
            if let x { j["x"] = dosDecimales(x) }
            if let y { j["y"] = dosDecimales(y) }
        case let .averia(mensaje, gravedad): j["mensaje"] = mensaje; j["gravedad"] = gravedad
        case let .lanzarPartido(deporte, nivel, lado, puntos):
            j["deporte"] = deporte.rawValue; j["nivel"] = nivel.rawValue; j["lado"] = lado.rawValue; j["puntos"] = puntos
        case let .marcarPunto(ganado): j["resultado"] = ganado ? "ganado" : "perdido"
        case let .elegirDeporte(d): j["deporte"] = d.rawValue
        case let .elegirLado(l): j["lado"] = l.rawValue
        case let .realPunto(equipo, id, t): j["equipo"] = equipo; j["id"] = id; j["t"] = t
        case let .realDeshacer(n): j["n"] = n
        case let .realPropuesta(accion): j["accion"] = accion
        case let .visionJugada(id, t, segundos): j["id"] = id; j["t"] = t; j["segundos"] = segundos
        case let .guardarJugada(segundos): j["segundos"] = segundos == 30 ? 30 : 15
        case let .resumenGuardar(id, modo): j["id"] = id; j["modo"] = modo
        case let .resumenCerrar(id): j["id"] = id
        case let .actividad(a): j["actividad"] = JsonActividad.aDic(a)
        case .pausar, .seguir, .parar, .siguiente, .realTerminar, .visionEmpezar, .visionParar, .visionSeguimiento:
            break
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
        case "confirmacion":
            return .confirmacion(Confirmacion(seq: entero(j["seq"]) ?? -1, orden: texto(j["orden"]) ?? "",
                                              ok: logico(j["ok"]), motivo: texto(j["motivo"]),
                                              mensaje: texto(j["mensaje"]) ?? "",
                                              jugada: (j["jugada"] as? [String: Any]).map { g in
                                                  JugadaGuardada(segundos: decimal(g["segundos"]) ?? 0,
                                                                 pedidos: entero(g["pedidos"]) ?? 15,
                                                                 completo: logico(g["completo"]))
                                              }))
        case "enlace": return .enlace(appCerrada: texto(j["app"]) == "cerrada")
        case "voz":
            return .voz(FraseVoz(n: entero(j["n"]) ?? 0, texto: texto(j["texto"]) ?? "",
                                 vibra: texto(j["vibra"]) ?? "corta", hablar: (j["hablar"] as? Bool) ?? true,
                                 idioma: texto(j["idioma"]).flatMap { $0.isEmpty ? nil : $0 }))
        case "voz_parar": return .vozParar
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
            },
            ordenes: (j["ordenes"] as? [Any]).map { Set($0.compactMap { $0 as? String }) },
            deporte: texto(j["deporte"]).map { _ in deporte(j["deporte"]) },
            lado: texto(j["lado"]).map { Lado.desde($0) },
            partido: (j["partido"] as? [String: Any]).map { p in
                OpcionesPartido(puntos: (p["puntos"] as? [Any])?.compactMap(entero) ?? [5, 10, 15, 20],
                                pausaS: entero(p["pausaS"]) ?? 15,
                                sinComprobar: (p["sinComprobar"] as? Bool) ?? true)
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
        if let w = j["espera"] as? [String: Any] {
            e.espera = Espera(tipo: texto(w["tipo"]) ?? "descanso", segundos: entero(w["segundos"]) ?? 0)
        }
        e.jugador = texto(j["jugador"]).flatMap { $0.isEmpty ? nil : $0 }
        e.sinPasillos = logico(j["sinPasillos"])
        e.lado = Lado.desde(texto(j["lado"]))
        if let p = j["partido"] as? [String: Any] {
            var x = PartidoMaquina()
            x.punto = entero(p["punto"]) ?? 1
            x.total = entero(p["total"]) ?? 0
            x.tu = entero(p["tu"]) ?? 0
            x.maquina = entero(p["maquina"]) ?? 0
            x.porMarcar = entero(p["porMarcar"]) ?? 0
            x.retenida = texto(p["retenida"]).flatMap { $0.isEmpty ? nil : $0 }
            e.partido = x
        }
        if let r = j["real"] as? [String: Any] { e.real = real(r) }
        if let v = j["vision"] as? [String: Any] {
            var x = EstadoVision()
            x.estado = texto(v["estado"]) ?? "parado"
            x.enPantalla = (v["enPantalla"] as? Bool) ?? true
            x.jugadas = entero(v["jugadas"]) ?? 0
            x.inicio = largo(v["inicio"])
            x.bateria = entero(v["bateria"])
            x.cargando = logico(v["cargando"])
            x.libreMB = entero(v["libreMB"])
            x.minutos = entero(v["minutos"])
            x.termico = entero(v["termico"])
            x.avisos = (v["avisos"] as? [Any] ?? []).compactMap { $0 as? String }
            x.seguimiento = logico(v["seguimiento"])
            x.jugadaS = (v["jugadaS"] as? [Any] ?? []).compactMap(entero)
            x.siguiendo = logico(v["siguiendo"])
            e.vision = x
        }
        if let r = j["resumen"] as? [String: Any] {
            var x = ResumenSesion()
            x.id = texto(r["id"]) ?? ""
            x.series = entero(r["series"]) ?? 0
            x.hechas = entero(r["hechas"]) ?? 0
            x.sinAcabar = entero(r["sinAcabar"]) ?? 0
            x.bolas = entero(r["bolas"]) ?? 0
            x.minutos = entero(r["minutos"]) ?? 0
            x.hayProximo = logico(r["hayProximo"])
            x.guardable = (r["guardable"] as? Bool) ?? true
            x.aciertos = entero(r["aciertos"])
            x.intentos = entero(r["intentos"])
            e.resumen = x
        }
        return e
    }

    static func real(_ r: [String: Any]) -> PartidoReal {
        var x = PartidoReal()
        x.id = texto(r["id"]) ?? ""
        x.deporte = deporte(r["deporte"])
        x.equipos = (r["equipos"] as? [Any] ?? []).compactMap { $0 as? String }
        x.sets = (r["sets"] as? [Any] ?? []).compactMap { ($0 as? [Any])?.compactMap(entero) }
        x.juegos = (r["juegos"] as? [Any])?.compactMap(entero) ?? [0, 0]
        x.puntos = (r["puntos"] as? [Any])?.map { v in texto(v) ?? entero(v).map(String.init) ?? "0" } ?? ["0", "0"]
        x.n = entero(r["n"]) ?? 0
        x.terminado = logico(r["terminado"])
        x.fin = logico(r["fin"])
        x.tieBreak = texto(r["tieBreak"]).flatMap { $0.isEmpty ? nil : $0 }
        x.saca = entero(r["saca"])
        x.sacaNombre = texto(r["sacaNombre"])
        x.puntoOro = logico(r["puntoOro"])
        x.ganador = entero(r["ganador"])
        x.propuesta = entero(r["propuesta"])
        return x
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
                duraciones: (s["duraciones"] as? [Any] ?? []).compactMap(entero),
                sinPasillos: logico(s["sinPasillos"])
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
    static func largo(_ v: Any?) -> Int64? {
        if let n = v as? Int64 { return n }
        if let n = v as? Int { return Int64(n) }
        if let d = v as? Double { return Int64(d) }
        if let n = v as? NSNumber { return n.int64Value }
        return nil
    }
    static func dosDecimales(_ v: Double) -> Double { (v * 100).rounded() / 100 }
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
