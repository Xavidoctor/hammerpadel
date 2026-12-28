package com.hammertechsports.reloj.sesion

/** Una bola de la secuencia: a qué zona va y cómo. */
data class Golpe(
    val zona: String, // p. ej. "Fondo · derecha"
    val efecto: String, // Plano, Topspin, Cortado, Liftado
    val velocidad: Int, // 1 a 10
    val segundos: Double, // tiempo hasta la siguiente bola
    // Dónde bota, en el lado del jugador: x de 0 (revés) a 1 (derecha), y de 0 (red) a 1 (fondo).
    // Si el móvil no lo manda, se calcula a partir del nombre de la zona.
    val x: Float? = null,
    val y: Float? = null,
) {
    fun bote(): Pair<Float, Float> {
        if (x != null && y != null) return x.coerceIn(0f, 1f) to y.coerceIn(0f, 1f)
        val z = zona.lowercase()
        val esquina = "esquina" in z
        val px = when {
            "revés" in z || "reves" in z -> if (esquina) 0.1f else 0.27f
            "derecha" in z -> if (esquina) 0.9f else 0.73f
            else -> 0.5f
        }
        val py = when {
            "red" in z -> 0.2f
            "media" in z -> 0.5f
            esquina -> 0.92f
            "fondo" in z -> 0.82f
            else -> 0.6f
        }
        return px to py
    }
}

enum class Deporte(val texto: String) { PADEL("Pádel"), TENIS("Tenis") }

enum class Modalidad(val texto: String, val detalle: String) {
    INDIVIDUALES("Individuales", "Sin pasillos"),
    DOBLES("Dobles", "Con pasillos"),
}

enum class Nivel(val texto: String) {
    INICIACION("Iniciación"),
    INTERMEDIO("Intermedio"),
    AVANZADO("Avanzado"),
}

enum class TipoEntreno { RUTINA, PREPARADO, RAPIDO }

/** Un entreno ya creado en el móvil (rutina propia o preparado). El reloj no los crea. */
data class Entreno(
    val id: String,
    val tipo: TipoEntreno,
    val nombre: String,
    val deporte: Deporte,
    val nivel: Nivel? = null,
    val categoria: String? = null,
    val golpes: List<Golpe>,
    val series: Int = 1,
    val duraciones: List<Int> = emptyList(), // minutos posibles; vacío = sin elegir
)

data class Catalogo(
    val rutinas: List<Entreno> = emptyList(),
    val preparados: List<Entreno> = emptyList(),
)

data class Maquina(
    val nombre: String = "",
    val conectada: Boolean = false,
    val bateria: Int? = null,
    val bloqueada: Boolean = false, // máquina de alquiler sin reserva activa
)

enum class Estado(val clave: String) {
    SIN_ENTRENO("sin_entreno"),
    EN_MARCHA("en_marcha"),
    EN_PAUSA("en_pausa"),
    TERMINADO("terminado");

    companion object {
        fun desde(clave: String) = entries.firstOrNull { it.clave == clave } ?: SIN_ENTRENO
    }
}

enum class Origen { DEMO, MOVIL }

/** Lo que el reloj enseña durante el entreno. */
data class EstadoSesion(
    val estado: Estado = Estado.SIN_ENTRENO,
    val nombre: String = "",
    val deporte: Deporte = Deporte.PADEL,
    val bolaEnSerie: Int = 0, // empieza en 1
    val bolasPorSerie: Int = 0,
    val serie: Int = 0, // empieza en 1
    val series: Int = 0,
    val bolasLanzadas: Int = 0, // en todo el entreno
    val golpe: Golpe? = null, // bola actual
    val siguiente: Golpe? = null,
    val segundosTranscurridos: Int = 0,
    val segundosRestantes: Int = 0, // estimado, de todo el entreno
    val origen: Origen = Origen.DEMO,
)

/** Órdenes que el reloj manda al móvil (o al demo). */
sealed class Orden(val clave: String) {
    data class Lanzar(val entrenoId: String, val minutos: Int?) : Orden("lanzar")
    data object Pausar : Orden("pausar")
    data object Seguir : Orden("seguir")
    data object Parar : Orden("parar")
    data object Siguiente : Orden("siguiente") // salta a la siguiente serie
    data class AjustarVelocidad(val cambio: Int) : Orden("ajustar_velocidad")
    data class AjustarRitmo(val cambioSegundos: Double) : Orden("ajustar_ritmo")
    data class DisparoUnico(val efecto: String, val velocidad: Int) : Orden("disparo_unico")
    data class Averia(val mensaje: String, val gravedad: String) : Orden("averia")
}
