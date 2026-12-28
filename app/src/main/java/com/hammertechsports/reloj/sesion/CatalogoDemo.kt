package com.hammertechsports.reloj.sesion

/**
 * Entrenos de ejemplo para probar el reloj sin el móvil. Con 2train conectado,
 * el reloj usa los del móvil. Nombres y golpes inspirados en las pantallas de 2train.
 */
object CatalogoDemo {

    private fun g(zona: String, efecto: String = "Liftado", vel: Int = 4, s: Double = 3.0) =
        Golpe(zona, efecto, vel, s)

    // Las mismas que en 2train («¿Cuánto tiempo tienes?»).
    private val duraciones = listOf(5, 10, 15, 20, 30, 45, 60)

    val catalogo = Catalogo(
        rutinas = listOf(
            Entreno(
                id = "demo-rutina-1", tipo = TipoEntreno.RUTINA, nombre = "Mi serie de fondo",
                deporte = Deporte.PADEL, series = 2,
                golpes = listOf(
                    g("Fondo · revés"), g("Fondo · derecha", s = 2.5),
                    g("Media pista · centro", "Plano", 5), g("Red · derecha", "Cortado", 3),
                    g("Esquina · revés", "Topspin", 6),
                ),
            ),
            Entreno(
                id = "demo-rutina-2", tipo = TipoEntreno.RUTINA, nombre = "Voleas rápidas",
                deporte = Deporte.PADEL, series = 4,
                golpes = listOf(g("Red · derecha", "Plano", 5, 2.0), g("Red · revés", "Plano", 5, 2.0)),
            ),
            Entreno(
                id = "demo-rutina-3", tipo = TipoEntreno.RUTINA, nombre = "Tenis: cruzados",
                deporte = Deporte.TENIS, series = 3,
                golpes = listOf(g("Fondo · derecha", "Topspin", 6), g("Fondo · revés", "Topspin", 6)),
            ),
        ),
        preparados = listOf(
            preparado("p-fondo-dr", "Derecha y revés de fondo", Deporte.PADEL, Nivel.INTERMEDIO, "Fondo de pista",
                listOf(g("Fondo · derecha"), g("Fondo · revés"), g("Fondo · derecha"), g("Fondo · revés"))),
            preparado("p-volea", "Volea de derecha y revés", Deporte.PADEL, Nivel.INTERMEDIO, "Volea y red",
                listOf(g("Red · derecha", "Plano", 4, 2.5), g("Red · revés", "Plano", 4, 2.5))),
            preparado("p-bandeja", "Bandeja y salida a la red", Deporte.PADEL, Nivel.AVANZADO, "Volea y red",
                listOf(g("Media pista · centro", "Liftado", 6, 4.0), g("Red · derecha", "Cortado", 5, 2.5))),
            preparado("p-mov", "Movilidad lateral", Deporte.PADEL, Nivel.INICIACION, "Movilidad",
                listOf(g("Esquina · derecha", vel = 3, s = 4.0), g("Esquina · revés", vel = 3, s = 4.0))),
            preparado("p-ini", "Primeros golpes de fondo", Deporte.PADEL, Nivel.INICIACION, "Fondo de pista",
                listOf(g("Fondo · derecha", "Plano", 3, 4.0), g("Fondo · derecha", "Plano", 3, 4.0))),
            preparado("t-cruzado", "Derecha cruzada", Deporte.TENIS, Nivel.INTERMEDIO, "Fondo de pista",
                listOf(g("Fondo · derecha", "Topspin", 6), g("Fondo · derecha", "Topspin", 6))),
            preparado("t-reves", "Revés paralelo", Deporte.TENIS, Nivel.AVANZADO, "Fondo de pista",
                listOf(g("Fondo · revés", "Topspin", 7), g("Fondo · revés", "Cortado", 6))),
            preparado("t-red", "Subida a la red", Deporte.TENIS, Nivel.INICIACION, "Volea y red",
                listOf(g("Media pista · centro", "Plano", 3, 4.0), g("Red · derecha", "Plano", 3, 3.5))),
        ),
    )

    private fun preparado(
        id: String, nombre: String, deporte: Deporte, nivel: Nivel, categoria: String, golpes: List<Golpe>,
    ) = Entreno(
        id = id, tipo = TipoEntreno.PREPARADO, nombre = nombre, deporte = deporte, nivel = nivel,
        categoria = categoria, golpes = golpes, series = 1, duraciones = duraciones,
    )

    val maquina = Maquina(nombre = "Máquina de prueba", conectada = true, bateria = 80)
}
