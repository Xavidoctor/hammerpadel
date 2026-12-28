package com.hammertechsports.reloj.sesion

import android.content.Context
import com.google.android.gms.wearable.MessageClient
import com.google.android.gms.wearable.MessageEvent
import com.google.android.gms.wearable.Wearable
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.tasks.await

/**
 * Conexión con la app 2train del móvil por la capa de datos de Wear OS.
 * El móvil manda catálogo, máquina y estado del entreno; el reloj manda órdenes.
 * Mientras 2train no tenga su parte, aquí no llega nada y el reloj va en modo demo.
 */
class EnlaceMovil(context: Context) : MessageClient.OnMessageReceivedListener {

    private val mensajes = Wearable.getMessageClient(context)
    private val nodos = Wearable.getNodeClient(context)
    private var secuencia = 0

    private val _estado = MutableStateFlow<EstadoSesion?>(null)
    val estado: StateFlow<EstadoSesion?> = _estado

    private val _catalogo = MutableStateFlow<Catalogo?>(null)
    val catalogo: StateFlow<Catalogo?> = _catalogo

    private val _maquina = MutableStateFlow<Maquina?>(null)
    val maquina: StateFlow<Maquina?> = _maquina

    fun escuchar() = mensajes.addListener(this)

    fun dejarDeEscuchar() = mensajes.removeListener(this)

    override fun onMessageReceived(evento: MessageEvent) {
        when (evento.path) {
            Protocolo.RUTA_ESTADO -> Protocolo.leerEstado(evento.data)?.let { _estado.value = it }
            Protocolo.RUTA_CATALOGO -> Protocolo.leerCatalogo(evento.data)?.let { _catalogo.value = it }
            Protocolo.RUTA_MAQUINA -> Protocolo.leerMaquina(evento.data)?.let { _maquina.value = it }
        }
    }

    /** Pide al móvil catálogo, máquina y estado. */
    suspend fun saludar(): Boolean = enviar(Protocolo.RUTA_HOLA, ByteArray(0))

    /** Devuelve true si algún móvil conectado recibió la orden. */
    suspend fun enviar(orden: Orden): Boolean =
        enviar(Protocolo.RUTA_ORDEN, Protocolo.orden(orden, ++secuencia))

    private suspend fun enviar(ruta: String, datos: ByteArray): Boolean = runCatching {
        var entregado = false
        for (nodo in nodos.connectedNodes.await()) {
            mensajes.sendMessage(nodo.id, ruta, datos).await()
            entregado = true
        }
        entregado
    }.getOrDefault(false)
}
