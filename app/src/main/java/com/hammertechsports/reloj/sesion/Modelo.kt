package com.hammertechsports.reloj.sesion

/** Una bola de la secuencia: a qué zona va y cómo. */
data class Golpe(
    val zona: String, // p. ej. "Fondo · derecha"
    val efecto: String, // Plano, Topspin, Cortado, Liftado
    val velocidad: Int, // 1 a 10
    val segundos: Double, // tiempo hasta la siguiente bola
)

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
