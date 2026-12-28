package com.hammertechsports.reloj.sesion

import android.app.Application
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.launch

/** Pantallas del reloj. */
sealed interface Pantalla {
    data object Inicio : Pantalla
    data object Entrenar : Pantalla
    data object Rutinas : Pantalla // «Mis series»
    data object MiEntreno : Pantalla // la cola de series
    data class Preparados(val deporte: Deporte? = null, val nivel: Nivel? = null) : Pantalla
    data class Rapido(
        val deporte: Deporte? = null,
        val modalidad: Modalidad? = null,
        val nivel: Nivel? = null,
    ) : Pantalla
    data class Detalle(val entrenoId: String, val rapido: Boolean = false) : Pantalla
    data class ElegirDuracion(val entrenoId: String) : Pantalla
    data object EnCurso : Pantalla
    data object Ajustes : Pantalla
    data object ConfirmarParar : Pantalla
    data object Fin : Pantalla
    data object DisparoUnico : Pantalla
    data object Averia : Pantalla
    data class AveriaEnviada(val alMovil: Boolean) : Pantalla
}

/**
 * Cerebro del reloj. Si la app 2train del móvil está conectada, manda ella
 * (catálogo, máquina, entreno) y el reloj solo le pasa órdenes. Si no, todo va en demo.
 */
class ControlEntreno(app: Application) : AndroidViewModel(app) {

    private val demo = SesionDemo(viewModelScope)
    private val movil = EnlaceMovil(app)
    private val vibrador = crearVibrador(app)

    /** true cuando el móvil ha mandado su catálogo: a partir de ahí manda 2train. */
    val conMovil: StateFlow<Boolean> = movil.catalogo.map { it != null }
        .stateIn(viewModelScope, SharingStarted.Eagerly, false)

    val catalogo: StateFlow<Catalogo> = movil.catalogo.map { it ?: CatalogoDemo.catalogo }
        .stateIn(viewModelScope, SharingStarted.Eagerly, CatalogoDemo.catalogo)

    val maquina: StateFlow<Maquina> = movil.maquina.map { it ?: CatalogoDemo.maquina }
        .stateIn(viewModelScope, SharingStarted.Eagerly, CatalogoDemo.maquina)

    val estado: StateFlow<EstadoSesion> =
        combine(movil.estado, demo.estado) { delMovil, delDemo ->
            if (delMovil != null && delMovil.estado != Estado.SIN_ENTRENO) delMovil else delDemo
        }.stateIn(viewModelScope, SharingStarted.Eagerly, EstadoSesion())

    private val _pila = MutableStateFlow<List<Pantalla>>(listOf(Pantalla.Inicio))
    val pila: StateFlow<List<Pantalla>> = _pila

    /** «Mi entreno»: cola de series que se lanzan seguidas. */
    private val _cola = MutableStateFlow<List<EnCola>>(emptyList())
    val cola: StateFlow<List<EnCola>> = _cola

    /** Minutos elegidos para cada serie preparada (si no, 15 como en 2train). */
    private val _minutos = MutableStateFlow<Map<String, Int>>(emptyMap())
    val minutos: StateFlow<Map<String, Int>> = _minutos

    fun minutosDe(serie: Entreno, elegidos: Map<String, Int> = _minutos.value): Int? {
        if (serie.duraciones.isEmpty()) return null
        return elegidos[serie.id]?.takeIf { it in serie.duraciones }
            ?: serie.duraciones.firstOrNull { it == MINUTOS_POR_DEFECTO }
            ?: serie.duraciones.first()
    }

    fun elegirMinutos(serie: Entreno, minutos: Int) {
        _minutos.value = _minutos.value + (serie.id to minutos)
    }

    private val _disparos = MutableStateFlow(0)
    val disparos: StateFlow<Int> = _disparos

    private var anterior = EstadoSesion()

    init {
        movil.escuchar()
        viewModelScope.launch { movil.saludar() }
        viewModelScope.launch {
            // Si el móvil manda su «Mi entreno», se usa como cola de partida.
            movil.catalogo.collect { c -> if (c != null && _cola.value.isEmpty()) _cola.value = c.entreno }
        }
        viewModelScope.launch {
            estado.collect { nuevo ->
                avisarCambio(anterior, nuevo)
                seguirEntreno(anterior, nuevo)
                anterior = nuevo
            }
        }
    }

    // ---------- Navegación ----------

    fun ir(p: Pantalla) {
        _pila.value = _pila.value + p
    }

    fun volver() {
        if (_pila.value.size > 1) _pila.value = _pila.value.dropLast(1)
    }

    /** Botón físico de atrás. Devuelve false si el reloj debe cerrar la app. */
    fun atras(): Boolean {
        when (_pila.value.last()) {
            Pantalla.EnCurso -> pausarOSeguir() // en pista, el botón pausa y sigue
            Pantalla.Fin -> cerrarEntreno()
            Pantalla.Inicio -> return false
            else -> volver()
        }
        return true
    }

    /** Gesto de deslizar a la derecha. Devuelve false si hay que cerrar la app. */
    fun volverConGesto(): Boolean {
        when (_pila.value.last()) {
            Pantalla.Inicio -> return false
            Pantalla.Fin -> cerrarEntreno()
            Pantalla.ConfirmarParar -> seguirTrasParar()
            else -> volver() // en el entreno vuelve al inicio sin parar la máquina
        }
        return true
    }

    fun buscar(id: String): Entreno? =
        catalogo.value.let { c -> (c.rutinas + c.preparados).firstOrNull { it.id == id } }

    // ---------- Órdenes ----------

    fun lanzar(entreno: Entreno, minutos: Int?) {
        if (conMovil.value) {
            enviar(Orden.Lanzar(entreno.id, minutos))
        } else {
            demo.lanzar(entreno, minutos)
        }
    }

    fun anadirACola(serie: Entreno, minutos: Int?) {
        _cola.value = _cola.value + EnCola(serie.id, minutos)
    }

    fun quitarDeCola(indice: Int) {
        _cola.value = _cola.value.filterIndexed { i, _ -> i != indice }
    }

    fun subirEnCola(indice: Int) {
        if (indice <= 0) return
        val l = _cola.value.toMutableList()
        l.add(indice - 1, l.removeAt(indice))
        _cola.value = l
    }

    fun vaciarCola() {
        _cola.value = emptyList()
    }

    fun lanzarEntreno() {
        val cola = _cola.value
        if (cola.isEmpty()) return
        if (conMovil.value) {
            enviar(Orden.LanzarEntreno(cola))
        } else {
            demo.lanzarEntreno(cola.mapNotNull { c -> buscar(c.serieId)?.let { it to c.minutos } })
        }
    }

    fun ordenar(orden: Orden) {
        if (estado.value.origen == Origen.MOVIL || conMovil.value) enviar(orden) else demo.ejecutar(orden)
    }

    fun pausarOSeguir() = when (estado.value.estado) {
        Estado.EN_MARCHA -> ordenar(Orden.Pausar)
        Estado.EN_PAUSA -> ordenar(Orden.Seguir)
        else -> Unit
    }

    /** Botón Parar: la máquina para al primer toque y luego se pregunta seguir o terminar. */
    fun parar() {
        if (estado.value.estado == Estado.EN_MARCHA) ordenar(Orden.Pausar)
        ir(Pantalla.ConfirmarParar)
    }

    fun seguirTrasParar() {
        volver()
        if (estado.value.estado == Estado.EN_PAUSA) ordenar(Orden.Seguir)
    }

    fun terminar() {
        volver() // primero cerrar la pregunta: al terminar se abre el resumen al instante
        ordenar(Orden.Parar)
    }

    fun disparoUnico(efecto: String, velocidad: Int) {
        if (conMovil.value) enviar(Orden.DisparoUnico(efecto, velocidad))
        _disparos.value++
        vibrar(VibrationEffect.createOneShot(60, VibrationEffect.DEFAULT_AMPLITUDE))
    }

    fun avisarAveria(mensaje: String, gravedad: String) {
        val alMovil = conMovil.value
        if (alMovil) enviar(Orden.Averia(mensaje, gravedad))
        _pila.value = listOf(Pantalla.Inicio, Pantalla.AveriaEnviada(alMovil))
    }

    fun cerrarEntreno() {
        demo.cerrar()
        _pila.value = listOf(Pantalla.Inicio)
    }

    override fun onCleared() {
        movil.dejarDeEscuchar()
    }

    private fun enviar(orden: Orden) {
        viewModelScope.launch { movil.enviar(orden) }
    }

    // Abre el entreno en cuanto arranca (también si lo lanza el móvil) y el resumen al acabar.
    private fun seguirEntreno(antes: EstadoSesion, ahora: EstadoSesion) {
        val deEntreno = listOf(Pantalla.EnCurso, Pantalla.Ajustes, Pantalla.ConfirmarParar)
        val pantalla = _pila.value.last()
        val arranca = (ahora.estado == Estado.EN_MARCHA || ahora.estado == Estado.EN_PAUSA) &&
            (antes.estado == Estado.SIN_ENTRENO || antes.estado == Estado.TERMINADO)
        when {
            arranca && pantalla !in deEntreno ->
                _pila.value = listOf(Pantalla.Inicio, Pantalla.EnCurso)
            ahora.estado == Estado.TERMINADO && antes.estado != Estado.TERMINADO ->
                _pila.value = listOf(Pantalla.Inicio, Pantalla.Fin)
            ahora.estado == Estado.SIN_ENTRENO && pantalla in deEntreno ->
                _pila.value = listOf(Pantalla.Inicio)
        }
    }

    // Vibraciones: corta al pausar o seguir, doble al cambiar de repetición, larga al terminar.
    private fun avisarCambio(antes: EstadoSesion, ahora: EstadoSesion) {
        val efecto = when {
            ahora.estado == Estado.TERMINADO && antes.estado != Estado.TERMINADO ->
                VibrationEffect.createOneShot(600, VibrationEffect.DEFAULT_AMPLITUDE)
            ahora.estado == Estado.EN_PAUSA && antes.estado == Estado.EN_MARCHA ->
                VibrationEffect.createOneShot(80, VibrationEffect.DEFAULT_AMPLITUDE)
            ahora.estado == Estado.EN_MARCHA && antes.estado == Estado.EN_PAUSA ->
                VibrationEffect.createOneShot(80, VibrationEffect.DEFAULT_AMPLITUDE)
            ahora.estado == Estado.EN_MARCHA && antes.estado == Estado.EN_MARCHA && ahora.serieEnCola != antes.serieEnCola ->
                VibrationEffect.createWaveform(longArrayOf(0, 300, 150, 300), -1) // empieza otra serie
            ahora.estado == Estado.EN_MARCHA && antes.estado == Estado.EN_MARCHA && ahora.repeticion != antes.repeticion ->
                VibrationEffect.createWaveform(longArrayOf(0, 120, 120, 120), -1) // otra repetición
            else -> null
        }
        efecto?.let(::vibrar)
    }

    private fun vibrar(efecto: VibrationEffect) {
        vibrador?.vibrate(efecto)
    }

    @Suppress("DEPRECATION")
    private fun crearVibrador(app: Application): Vibrator? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            app.getSystemService(VibratorManager::class.java)?.defaultVibrator
        } else {
            app.getSystemService(Vibrator::class.java)
        }

    private companion object {
        const val MINUTOS_POR_DEFECTO = 15
    }
}
