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

/**
 * Una SERIE: secuencia de bolas que se repite (preparada o de las mías). El reloj no las crea.
 * Nombres: bola = un lanzamiento; serie = secuencia que se repite; entreno = la cola de series del día.
 */
data class Entreno(
    val id: String,
    val tipo: TipoEntreno,
    val nombre: String,
    val deporte: Deporte,
    val nivel: Nivel? = null,
    val categoria: String? = null,
    val golpes: List<Golpe>,
    val series: Int = 1, // repeticiones
    val duraciones: List<Int> = emptyList(), // minutos posibles; vacío = sin elegir
)

data class Catalogo(
    val rutinas: List<Entreno> = emptyList(), // «Mis series»
    val preparados: List<Entreno> = emptyList(), // «Series preparadas»
    val entreno: List<EnCola> = emptyList(), // «Mi entreno» guardado en el móvil
)

/** Una serie puesta en la cola de «Mi entreno». */
data class EnCola(val serieId: String, val minutos: Int? = null)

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
    val repeticion: Int = 0, // empieza en 1
    val repeticiones: Int = 0,
    val serieEnCola: Int = 0, // posición en «Mi entreno», empieza en 1
    val seriesEnCola: Int = 0,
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
    data class LanzarEntreno(val cola: List<EnCola>) : Orden("lanzar_entreno")
    data object Pausar : Orden("pausar")
    data object Seguir : Orden("seguir")
    data object Parar : Orden("parar")
    data object Siguiente : Orden("siguiente") // salta a la siguiente repetición
    data class AjustarVelocidad(val cambio: Int) : Orden("ajustar_velocidad")
    data class AjustarRitmo(val cambioSegundos: Double) : Orden("ajustar_ritmo")
    data class DisparoUnico(val efecto: String, val velocidad: Int) : Orden("disparo_unico")
    data class Averia(val mensaje: String, val gravedad: String) : Orden("averia")
}
