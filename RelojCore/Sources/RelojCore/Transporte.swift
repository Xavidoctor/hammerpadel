import Foundation

/// Cómo llegan los mensajes entre reloj y móvil. La lógica del reloj no sabe cuál se usa:
/// WatchConnectivity en Apple Watch, la capa de datos en Wear OS o Bluetooth en un reloj propio.
public protocol Transporte: AnyObject {
    /// Se llama con cada mensaje del móvil (ya sin sobre: solo el JSON).
    var alRecibir: ((Data) -> Void)? { get set }
    /// Devuelve true si el móvil lo recibió.
    func enviar(ruta: String, datos: Data, alTerminar: @escaping (Bool) -> Void)
    /// true si ahora mismo se puede hablar con el móvil.
    var alcanzable: Bool { get }
    /// Se llama cuando el móvil aparece o desaparece.
    var alCambiarAlcance: ((Bool) -> Void)? { get set }
}

/// Sobre para transportes que mandan diccionarios (WatchConnectivity):
/// `{ "ruta": "/2train/reloj/orden", "json": "<el mismo JSON que en Wear OS>" }`.
/// Llevar el JSON como texto deja el contenido idéntico en todos los relojes.
public enum Sobre {
    public static func empaquetar(ruta: String, datos: Data) -> [String: Any] {
        ["ruta": ruta, "json": String(data: datos, encoding: .utf8) ?? ""]
    }

    /// Acepta el sobre y también un diccionario con el JSON ya abierto (por si 2train lo manda así).
    public static func desempaquetar(_ d: [String: Any]) -> (ruta: String?, datos: Data)? {
        let ruta = d["ruta"] as? String
        if let json = d["json"] as? String, let datos = json.data(using: .utf8) { return (ruta, datos) }
        var limpio = d
        limpio.removeValue(forKey: "ruta")
        guard limpio["tipo"] != nil,
              let datos = try? JSONSerialization.data(withJSONObject: limpio) else { return nil }
        return (ruta, datos)
    }
}

/// Transporte en memoria para pruebas: guarda lo enviado y permite simular mensajes del móvil.
public final class TransporteDePrueba: Transporte {
    public var alRecibir: ((Data) -> Void)?
    public var alCambiarAlcance: ((Bool) -> Void)?
    public var hayMovil: Bool { didSet { alCambiarAlcance?(hayMovil) } }
    public var alcanzable: Bool { hayMovil }
    public private(set) var enviados: [(ruta: String, json: [String: Any])] = []

    public init(hayMovil: Bool = true) { self.hayMovil = hayMovil }

    public func enviar(ruta: String, datos: Data, alTerminar: @escaping (Bool) -> Void) {
        let json = (try? JSONSerialization.jsonObject(with: datos)) as? [String: Any] ?? [:]
        if hayMovil { enviados.append((ruta, json)) }
        alTerminar(hayMovil)
    }

    public func recibir(_ json: [String: Any]) {
        alRecibir?((try? JSONSerialization.data(withJSONObject: json)) ?? Data())
    }
}
