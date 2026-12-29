import AVFoundation
import Foundation

/// Textos del reloj por idioma. Cada idioma es un archivo `textos-<código>.json` en Recursos
/// (clave = texto en español, valor = traducción). Añadir un idioma = añadir un archivo y su línea en `disponibles`.
/// Lo que llega del móvil (nombres de series, frases del entrenador) ya viene en su idioma y no pasa por aquí.
enum Idioma {
    static let disponibles: [(codigo: String, nombre: String)] = [("es", "Español"), ("en", "English")]
    private static let clave = "reloj.idiomaApp"

    /// "auto" sigue el idioma del reloj; si no hay archivo para él, español.
    static var elegido: String {
        get { UserDefaults.standard.string(forKey: clave) ?? "auto" }
        set { UserDefaults.standard.set(newValue, forKey: clave); cargar() }
    }

    static private(set) var actual = "es"
    static private var tabla: [String: String] = [:]

    /// Solo para las capturas: idioma sin guardarlo.
    static func forzar(_ codigo: String) {
        UserDefaults.standard.set(codigo, forKey: clave)
        cargar()
        UserDefaults.standard.removeObject(forKey: clave)
    }

    static func cargar() {
        var codigo = elegido
        if codigo == "auto" {
            let sistema = Locale.preferredLanguages.first.map { String($0.prefix(2)) } ?? "es"
            codigo = disponibles.contains { $0.codigo == sistema } ? sistema : "es"
        }
        actual = codigo
        tabla = [:]
        guard codigo != "es",
              let url = Bundle.main.url(forResource: "textos-\(codigo)", withExtension: "json"),
              let d = try? Data(contentsOf: url),
              let t = try? JSONSerialization.jsonObject(with: d) as? [String: String] else { return }
        tabla = t
    }

    static var nombreElegido: String {
        elegido == "auto" ? "Automático" : (disponibles.first { $0.codigo == elegido }?.nombre ?? elegido)
    }

    /// Siguiente opción: Automático, Español, English...
    static func siguiente() {
        let opciones = ["auto"] + disponibles.map(\.codigo)
        let i = opciones.firstIndex(of: elegido) ?? 0
        elegido = opciones[(i + 1) % opciones.count]
    }

    static func traducir(_ es: String) -> String { tabla[es] ?? es }
}

/// Texto traducido. Los huecos `%@` se rellenan en orden con los argumentos.
func tr(_ es: String, _ args: Any...) -> String {
    var t = Idioma.traducir(es)
    for a in args {
        guard let r = t.range(of: "%@") else { break }
        t.replaceSubrange(r, with: String(describing: a))
    }
    return t
}

/// Voz del entrenador en el reloj. El idioma lo decide 2train (puede ser otro que el de la app);
/// la voz concreta de cada idioma la elige el jugador aquí.
enum VozEntrenador {
    static let idiomaPorDefecto = "es-ES"

    static func voces(_ idioma: String) -> [AVSpeechSynthesisVoice] {
        let base = String(idioma.prefix(2))
        let todas = AVSpeechSynthesisVoice.speechVoices().filter { $0.language.hasPrefix(base) }
        let exactas = todas.filter { $0.language == idioma }
        return (exactas.isEmpty ? todas : exactas).sorted { $0.quality.rawValue > $1.quality.rawValue }
    }

    static func elegida(_ idioma: String) -> AVSpeechSynthesisVoice? {
        let lista = voces(idioma)
        if let id = UserDefaults.standard.string(forKey: "reloj.voz.\(idioma)"),
           let v = lista.first(where: { $0.identifier == id }) { return v }
        return lista.first
    }

    static func siguiente(_ idioma: String) {
        let lista = voces(idioma)
        guard !lista.isEmpty else { return }
        let i = lista.firstIndex { $0.identifier == elegida(idioma)?.identifier } ?? -1
        UserDefaults.standard.set(lista[(i + 1) % lista.count].identifier, forKey: "reloj.voz.\(idioma)")
    }

    /// Idiomas con alguna voz instalada en el reloj (se cuentan a 2train en «info»).
    static var idiomasInstalados: [String] {
        Array(Set(AVSpeechSynthesisVoice.speechVoices().map(\.language))).sorted()
    }
}
