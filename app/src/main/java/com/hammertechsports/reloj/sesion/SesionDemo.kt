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

    private var entreno: Entreno? = null
    private var golpes: List<Golpe> = emptyList()
    private var series = 1
    private var serie = 0 // índice desde 0
    private var bola = 0 // índice desde 0 de la bola actual en la serie
    private var lanzadas = 0
    private var desdeBolaMs = 0L
    private var transcurridoMs = 0L
    private var reloj: Job? = null

    fun lanzar(e: Entreno, minutos: Int?) {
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
        lanzadas = 1 // la primera bola sale al lanzar
        desdeBolaMs = 0
        transcurridoMs = 0
        publicar(Estado.EN_MARCHA)
        arrancarReloj()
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
                    terminar()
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
        val restante = (quedanEnSerie + quedanSeries + golpes[bola].segundos - desdeBolaMs / 1000.0)
        _estado.value = EstadoSesion(
            estado = estado,
            nombre = e.nombre,
            deporte = e.deporte,
            bolaEnSerie = bola + 1,
            bolasPorSerie = golpes.size,
            serie = serie + 1,
            series = series,
            bolasLanzadas = lanzadas,
            golpe = golpes[bola],
            siguiente = golpes.getOrNull(bola + 1) ?: if (serie + 1 < series) golpes.first() else null,
            segundosTranscurridos = (transcurridoMs / 1000).toInt(),
            segundosRestantes = if (estado == Estado.TERMINADO) 0 else restante.roundToInt().coerceAtLeast(0),
            origen = Origen.DEMO,
        )
    }

    private companion object {
        const val PASO_MS = 250L
    }
}
