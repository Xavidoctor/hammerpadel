import Foundation

/// Series de ejemplo para probar el reloj sin el móvil. Las mismas que el prototipo Wear OS.
public enum CatalogoDemo {
    static func g(_ zona: String, _ efecto: String = "Liftado", _ vel: Int = 4, _ s: Double = 3) -> Golpe {
        Golpe(zona: zona, efecto: efecto, velocidad: vel, segundos: s)
    }

    /// Las mismas que en 2train («¿Cuánto tiempo tienes?»).
    public static let duraciones = [5, 10, 15, 20, 30, 45, 60]
    public static let minutosPorDefecto = 15

    static func preparada(_ id: String, _ nombre: String, _ deporte: Deporte, _ nivel: Nivel,
                          _ categoria: String, _ golpes: [Golpe]) -> Serie {
        Serie(id: id, tipo: .preparada, nombre: nombre, deporte: deporte, nivel: nivel,
              categoria: categoria, golpes: golpes, repeticiones: 1, duraciones: duraciones)
    }

    public static let catalogo = Catalogo(
        mias: [
            Serie(id: "demo-rutina-1", tipo: .mia, nombre: "Mi serie de fondo", deporte: .padel,
                  golpes: [g("Fondo · revés"), g("Fondo · derecha", "Liftado", 4, 2.5),
                           g("Media pista · centro", "Plano", 5), g("Red · derecha", "Cortado", 3),
                           g("Esquina · revés", "Topspin", 6)], repeticiones: 2),
            Serie(id: "demo-rutina-2", tipo: .mia, nombre: "Voleas rápidas", deporte: .padel,
                  golpes: [g("Red · derecha", "Plano", 5, 2), g("Red · revés", "Plano", 5, 2)], repeticiones: 4),
            Serie(id: "demo-rutina-3", tipo: .mia, nombre: "Tenis: cruzados", deporte: .tenis,
                  golpes: [g("Fondo · derecha", "Topspin", 6), g("Fondo · revés", "Topspin", 6)], repeticiones: 3),
        ],
        preparadas: [
            preparada("p-fondo-dr", "Derecha y revés de fondo", .padel, .intermedio, "Fondo de pista",
                      [g("Fondo · derecha"), g("Fondo · revés"), g("Fondo · derecha"), g("Fondo · revés")]),
            preparada("p-volea", "Volea de derecha y revés", .padel, .intermedio, "Volea y red",
                      [g("Red · derecha", "Plano", 4, 2.5), g("Red · revés", "Plano", 4, 2.5)]),
            preparada("p-bandeja", "Bandeja y salida a la red", .padel, .avanzado, "Volea y red",
                      [g("Media pista · centro", "Liftado", 6, 4), g("Red · derecha", "Cortado", 5, 2.5)]),
            preparada("p-mov", "Movilidad lateral", .padel, .iniciacion, "Movilidad",
                      [g("Esquina · derecha", "Liftado", 3, 4), g("Esquina · revés", "Liftado", 3, 4)]),
            preparada("p-ini", "Primeros golpes de fondo", .padel, .iniciacion, "Fondo de pista",
                      [g("Fondo · derecha", "Plano", 3, 4), g("Fondo · derecha", "Plano", 3, 4)]),
            preparada("t-cruzado", "Derecha cruzada", .tenis, .intermedio, "Fondo de pista",
                      [g("Fondo · derecha", "Topspin", 6), g("Fondo · derecha", "Topspin", 6)]),
            preparada("t-reves", "Revés paralelo", .tenis, .avanzado, "Fondo de pista",
                      [g("Fondo · revés", "Topspin", 7), g("Fondo · revés", "Cortado", 6)]),
            preparada("t-red", "Subida a la red", .tenis, .iniciacion, "Volea y red",
                      [g("Media pista · centro", "Plano", 3, 4), g("Red · derecha", "Plano", 3, 3.5)]),
        ]
    )

    public static let maquina = Maquina(nombre: "Máquina de prueba", conectada: true, bateria: 80)
}
