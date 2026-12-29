import Foundation

/// Dónde guarda el reloj lo que no debe perder al cerrarse (historial, actividad sin enviar, ajustes).
/// En el Apple Watch es UserDefaults; en las pruebas, memoria.
public protocol Almacen: AnyObject {
    func texto(_ clave: String) -> String?
    func guardar(_ valor: String?, _ clave: String)
}

public final class AlmacenEnMemoria: Almacen {
    public private(set) var datos: [String: String] = [:]
    public init() {}
    public func texto(_ clave: String) -> String? { datos[clave] }
    public func guardar(_ valor: String?, _ clave: String) { datos[clave] = valor }
}

/// Lo que mide el reloj en directo durante el entreno (para el recuadro de actividad).
public struct MedidaEnVivo: Equatable {
    public var pulso: Int?
    public var kcal: Int?
    public var pasos: Int?
    public var distanciaM: Int?
    public init(pulso: Int? = nil, kcal: Int? = nil, pasos: Int? = nil, distanciaM: Int? = nil) {
        self.pulso = pulso; self.kcal = kcal; self.pasos = pasos; self.distanciaM = distanciaM
    }
}

/// Una línea de «Últimos entrenos»: el resumen que mandó 2train y lo que midió el reloj.
public struct EntradaHistorial: Equatable {
    public var id: String
    public var fecha: Int64        // ms
    public var resumen: ResumenSesion?
    public var actividad: Actividad?
    public init(id: String, fecha: Int64, resumen: ResumenSesion? = nil, actividad: Actividad? = nil) {
        self.id = id; self.fecha = fecha; self.resumen = resumen; self.actividad = actividad
    }
}

/// Reglas de la actividad, las mismas que el reloj Wear OS 0.7.1.
public enum ReglasActividad {
    public static let maxHistorial = 10
    public static let maxPendientes = 20
    /// Sin entreno durante 20 minutos, la actividad se cierra.
    public static let cierreSinEntrenoMs: Int64 = 20 * 60 * 1000

    /// Añade o completa una entrada (por id) y deja las 10 más recientes.
    public static func apuntar(_ historial: [EntradaHistorial], _ e: EntradaHistorial) -> [EntradaHistorial] {
        var nueva = e
        if let vieja = historial.first(where: { $0.id == e.id }) {
            nueva = vieja
            nueva.resumen = e.resumen ?? vieja.resumen
            nueva.actividad = e.actividad ?? vieja.actividad
        }
        let resto = historial.filter { $0.id != e.id }
        return Array(([nueva] + resto).sorted { $0.fecha > $1.fecha }.prefix(maxHistorial))
    }

    /// Cola de actividades por enviar al móvil: sin repetir id y como mucho 20.
    public static func encolar(_ cola: [Actividad], _ a: Actividad) -> [Actividad] {
        Array((cola.filter { $0.id != a.id } + [a]).suffix(maxPendientes))
    }

    public static func debeCerrar(midiendo: Bool, hayEntreno: Bool, sinEntrenoDesdeMs: Int64?) -> Bool {
        guard midiendo, !hayEntreno else { return false }
        return (sinEntrenoDesdeMs ?? 0) >= cierreSinEntrenoMs
    }
}

/// Guardar y leer actividad e historial en JSON (con los mismos nombres que el protocolo).
enum JsonActividad {
    static func aDic(_ a: Actividad) -> [String: Any] {
        var x: [String: Any] = ["id": a.id, "inicio": a.inicio, "fin": a.fin, "deporte": a.deporte.rawValue, "minutos": a.minutos]
        if let v = a.pasos { x["pasos"] = v }
        if let v = a.distanciaM { x["distanciaM"] = v }
        if let v = a.kcal { x["kcal"] = v }
        if let v = a.pulsoMedio { x["pulsoMedio"] = v }
        if let v = a.pulsoMax { x["pulsoMax"] = v }
        if let v = a.sesionId { x["sesionId"] = v }
        return x
    }

    static func deDic(_ j: [String: Any]) -> Actividad? {
        guard let id = Protocolo.texto(j["id"]) else { return nil }
        return Actividad(id: id, inicio: Protocolo.largo(j["inicio"]) ?? 0, fin: Protocolo.largo(j["fin"]) ?? 0,
                         deporte: Protocolo.deporte(j["deporte"]), minutos: Protocolo.entero(j["minutos"]) ?? 0,
                         pasos: Protocolo.entero(j["pasos"]), distanciaM: Protocolo.entero(j["distanciaM"]),
                         kcal: Protocolo.entero(j["kcal"]), pulsoMedio: Protocolo.entero(j["pulsoMedio"]),
                         pulsoMax: Protocolo.entero(j["pulsoMax"]), sesionId: Protocolo.texto(j["sesionId"]))
    }

    static func resumenADic(_ r: ResumenSesion) -> [String: Any] {
        var x: [String: Any] = ["id": r.id, "series": r.series, "hechas": r.hechas, "sinAcabar": r.sinAcabar,
                                "bolas": r.bolas, "minutos": r.minutos]
        if let v = r.aciertos { x["aciertos"] = v }
        if let v = r.intentos { x["intentos"] = v }
        return x
    }

    static func resumenDeDic(_ j: [String: Any]) -> ResumenSesion {
        var r = ResumenSesion()
        r.id = Protocolo.texto(j["id"]) ?? ""
        r.series = Protocolo.entero(j["series"]) ?? 0
        r.hechas = Protocolo.entero(j["hechas"]) ?? 0
        r.sinAcabar = Protocolo.entero(j["sinAcabar"]) ?? 0
        r.bolas = Protocolo.entero(j["bolas"]) ?? 0
        r.minutos = Protocolo.entero(j["minutos"]) ?? 0
        r.aciertos = Protocolo.entero(j["aciertos"])
        r.intentos = Protocolo.entero(j["intentos"])
        r.guardable = false
        return r
    }

    static func historial(_ h: [EntradaHistorial]) -> String {
        let lista: [[String: Any]] = h.map { e in
            var x: [String: Any] = ["id": e.id, "fecha": e.fecha]
            if let r = e.resumen { x["sesion"] = resumenADic(r) }
            if let a = e.actividad { x["actividad"] = aDic(a) }
            return x
        }
        return String(data: Protocolo.datos(["l": lista]), encoding: .utf8) ?? ""
    }

    static func leerHistorial(_ texto: String?) -> [EntradaHistorial] {
        guard let d = texto?.data(using: .utf8),
              let j = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any] else { return [] }
        return Protocolo.lista(j["l"]).compactMap { x in
            guard let id = Protocolo.texto(x["id"]) else { return nil }
            return EntradaHistorial(id: id, fecha: Protocolo.largo(x["fecha"]) ?? 0,
                                    resumen: (x["sesion"] as? [String: Any]).map(resumenDeDic),
                                    actividad: (x["actividad"] as? [String: Any]).flatMap(deDic))
        }
    }

    static func cola(_ c: [Actividad]) -> String {
        String(data: Protocolo.datos(["l": c.map(aDic)]), encoding: .utf8) ?? ""
    }

    static func leerCola(_ texto: String?) -> [Actividad] {
        guard let d = texto?.data(using: .utf8),
              let j = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any] else { return [] }
        return Protocolo.lista(j["l"]).compactMap(deDic)
    }
}
