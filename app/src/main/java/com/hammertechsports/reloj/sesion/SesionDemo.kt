package com.hammertechsports.reloj.sesion

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch
import kotlin.math.ceil
import kotlin.math.roundToInt

/**
 * Entreno simulado, sin máquina ni móvil. Hace lo mismo que haría 2train con la
 * máquina, para probar en pista si manejarlo todo desde la muñeca es cómodo.
 */
class SesionDemo(private val ambito: CoroutineScope) {

    private val _estado = MutableStateFlow(EstadoSesion())
    val estado: StateFlow<EstadoSesion> = _estado

    private var cola: List<Pair<Entreno, Int?>> = emptyList() // «Mi entreno»
    private var posicion = 0 // serie de la cola que está sonando
    private var entreno: Entreno? = null
    private var golpes: List<Golpe> = emptyList()
    private var series = 1
    private var serie = 0 // índice desde 0
    private var bola = 0 // índice desde 0 de la bola actual en la serie
    private var lanzadas = 0
    private var desdeBolaMs = 0L
    private var transcurridoMs = 0L
    private var reloj: Job? = null

    /** Lanza una sola serie. */
    fun lanzar(e: Entreno, minutos: Int?) = lanzarEntreno(listOf(e to minutos))

    /** Lanza la cola de series de «Mi entreno», una detrás de otra. */
    fun lanzarEntreno(series: List<Pair<Entreno, Int?>>) {
        if (series.isEmpty()) return
        cola = series
        posicion = 0
        transcurridoMs = 0
        empezarSerie()
        publicar(Estado.EN_MARCHA)
        arrancarReloj()
    }

    private fun empezarSerie() {
        val (e, minutos) = cola[posicion]
        entreno = e
        golpes = e.golpes.ifEmpty { listOf(Golpe("Fondo · derecha", "Plano", 4, 3.0)) }
        series = if (minutos != null) {
            val porSerie = golpes.sumOf { it.segundos }.coerceAtLeast(1.0)
            ceil(minutos * 60 / porSerie).toInt().coerceAtLeast(1)
        } else {
            e.series.coerceAtLeast(1)
        }
        serie = 0
        bola = 0
        lanzadas += 1 // la primera bola sale al empezar
        desdeBolaMs = 0
        if (posicion == 0) lanzadas = 1
    }

    /** Pasa a la siguiente serie de la cola. Devuelve false si no quedan. */
    private fun siguienteDeLaCola(): Boolean {
        if (posicion + 1 >= cola.size) return false
        posicion++
        empezarSerie()
        return true
    }

    fun ejecutar(orden: Orden) {
        val actual = _estado.value.estado
        val activo = actual == Estado.EN_MARCHA || actual == Estado.EN_PAUSA
        when (orden) {
            Orden.Pausar -> if (actual == Estado.EN_MARCHA) {
                reloj?.cancel()
                publicar(Estado.EN_PAUSA)
            }
            Orden.Seguir -> if (actual == Estado.EN_PAUSA) {
                publicar(Estado.EN_MARCHA)
                arrancarReloj()
            }
            Orden.Siguiente -> if (activo) {
                if (serie + 1 >= series) {
                    if (siguienteDeLaCola()) publicar(actual) else terminar()
                } else {
                    serie++
                    bola = 0
                    desdeBolaMs = 0
                    if (actual == Estado.EN_MARCHA) lanzadas++
                    publicar(actual)
                }
            }
            Orden.Parar -> if (activo) terminar()
            is Orden.AjustarVelocidad -> if (activo) {
                golpes = golpes.map { it.copy(velocidad = (it.velocidad + orden.cambio).coerceIn(1, 10)) }
                publicar(actual)
            }
            is Orden.AjustarRitmo -> if (activo) {
                golpes = golpes.map {
                    it.copy(segundos = ((it.segundos + orden.cambioSegundos) * 10).roundToInt() / 10.0)
                        .let { g -> g.copy(segundos = g.segundos.coerceIn(1.5, 8.0)) }
                }
                publicar(actual)
            }
            else -> Unit // lanzar, disparo único y avería los lleva el control
        }
    }

    fun cerrar() {
        reloj?.cancel()
        entreno = null
        cola = emptyList()
        _estado.value = EstadoSesion()
    }

    private fun arrancarReloj() {
        reloj?.cancel()
        reloj = ambito.launch {
            while (isActive) {
                delay(PASO_MS)
                transcurridoMs += PASO_MS
                desdeBolaMs += PASO_MS
                if (desdeBolaMs >= (golpes[bola].segundos * 1000).toLong()) {
                    desdeBolaMs = 0
                    bola++
                    if (bola >= golpes.size) {
                        bola = 0
                        serie++
                        if (serie >= series) {
                            if (siguienteDeLaCola()) {
                                publicar(Estado.EN_MARCHA)
                                continue
                            }
                            serie = series - 1
                            bola = golpes.size - 1
                            terminar()
                            break
                        }
                    }
                    lanzadas++
                }
                publicar(Estado.EN_MARCHA)
            }
        }
    }

    private fun terminar() {
        reloj?.cancel()
        publicar(Estado.TERMINADO)
    }

    private fun publicar(estado: Estado) {
        val e = entreno ?: return
        val quedanEnSerie = golpes.drop(bola + 1).sumOf { it.segundos }
        val quedanSeries = (series - serie - 1) * golpes.sumOf { it.segundos }
        val quedanEnCola = cola.drop(posicion + 1).sumOf { (s, min) ->
            min?.times(60.0) ?: (s.golpes.sumOf { it.segundos } * s.series)
        }
        val restante = (quedanEnSerie + quedanSeries + quedanEnCola + golpes[bola].segundos - desdeBolaMs / 1000.0)
        _estado.value = EstadoSesion(
            estado = estado,
            nombre = e.nombre,
            deporte = e.deporte,
            bolaEnSerie = bola + 1,
            bolasPorSerie = golpes.size,
            repeticion = serie + 1,
            repeticiones = series,
            serieEnCola = posicion + 1,
            seriesEnCola = cola.size,
            bolasLanzadas = lanzadas,
            golpe = golpes[bola],
            siguiente = golpes.getOrNull(bola + 1)
                ?: if (serie + 1 < series) golpes.first() else cola.getOrNull(posicion + 1)?.first?.golpes?.firstOrNull(),
            segundosTranscurridos = (transcurridoMs / 1000).toInt(),
            segundosRestantes = if (estado == Estado.TERMINADO) 0 else restante.roundToInt().coerceAtLeast(0),
            origen = Origen.DEMO,
        )
    }

    private companion object {
        const val PASO_MS = 250L
    }
}
