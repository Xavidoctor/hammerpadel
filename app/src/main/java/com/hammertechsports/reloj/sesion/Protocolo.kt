package com.hammertechsports.reloj.sesion

import org.json.JSONArray
import org.json.JSONObject

/**
 * Mensajes entre el reloj y la app 2train del móvil, en JSON.
 *
 * El mismo JSON sirve para cualquier reloj: Wear OS (capa de datos), Apple Watch
 * (WatchConnectivity) o el futuro reloj con sistema propio (Bluetooth GATT).
 * Solo cambia el transporte. Ver docs/PROTOCOLO-RELOJ.md.
 */
object Protocolo {
    const val VERSION = 1

    const val RUTA_ORDEN = "/2train/reloj/orden" // reloj -> móvil
    const val RUTA_HOLA = "/2train/reloj/hola" // reloj -> móvil: "mándame todo"
    const val RUTA_ESTADO = "/2train/reloj/estado" // móvil -> reloj
    const val RUTA_CATALOGO = "/2train/reloj/catalogo" // móvil -> reloj
    const val RUTA_MAQUINA = "/2train/reloj/maquina" // móvil -> reloj

    // ---------- Reloj -> móvil ----------

    fun orden(orden: Orden, secuencia: Int): ByteArray {
        val j = JSONObject()
            .put("v", VERSION)
            .put("tipo", "orden")
            .put("orden", orden.clave)
            .put("seq", secuencia)
        when (orden) {
            is Orden.LanzarEntreno -> j.put("series", JSONArray().apply {
                orden.cola.forEach { c ->
                    put(JSONObject().put("id", c.serieId).apply { c.minutos?.let { put("minutos", it) } })
                }
            })
            is Orden.Lanzar -> {
                j.put("entrenoId", orden.entrenoId)
                orden.minutos?.let { j.put("minutos", it) }
            }
            is Orden.AjustarVelocidad -> j.put("cambio", orden.cambio)
            is Orden.AjustarRitmo -> j.put("cambioS", orden.cambioSegundos)
            is Orden.DisparoUnico -> j.put("efecto", orden.efecto).put("velocidad", orden.velocidad)
            is Orden.Averia -> j.put("mensaje", orden.mensaje).put("gravedad", orden.gravedad)
            else -> Unit
        }
        return j.toString().toByteArray(Charsets.UTF_8)
    }

    // ---------- Móvil -> reloj ----------

    fun leerEstado(bytes: ByteArray): EstadoSesion? = leer(bytes, "estado") { j ->
        EstadoSesion(
            estado = Estado.desde(j.optString("estado")),
            nombre = j.optString("nombre"),
            deporte = deporte(j.optString("deporte")),
            bolaEnSerie = j.optInt("bolaEnSerie"),
            bolasPorSerie = j.optInt("bolasPorSerie"),
            repeticion = j.optInt("repeticion"),
            repeticiones = j.optInt("repeticiones"),
            serieEnCola = j.optJSONObject("cola")?.optInt("posicion") ?: 0,
            seriesEnCola = j.optJSONObject("cola")?.optInt("total") ?: 0,
            bolasLanzadas = j.optInt("bolasLanzadas"),
            golpe = j.optJSONObject("golpe")?.let(::golpe),
            siguiente = j.optJSONObject("siguiente")?.let(::golpe),
            segundosTranscurridos = j.optInt("transcurridoS"),
            segundosRestantes = j.optInt("restanteS"),
            origen = Origen.MOVIL,
        )
    }

    fun leerCatalogo(bytes: ByteArray): Catalogo? = leer(bytes, "catalogo") { j ->
        Catalogo(
            rutinas = entrenos(j.optJSONArray("mias"), TipoEntreno.RUTINA),
            preparados = entrenos(j.optJSONArray("preparadas"), TipoEntreno.PREPARADO),
            entreno = j.optJSONArray("entreno")?.let { a ->
                (0 until a.length()).mapNotNull { i ->
                    a.optJSONObject(i)?.let { c ->
                        EnCola(c.optString("id"), if (c.has("minutos")) c.optInt("minutos") else null)
                    }
                }
            } ?: emptyList(),
        )
    }

    fun leerMaquina(bytes: ByteArray): Maquina? = leer(bytes, "maquina") { j ->
        Maquina(
            nombre = j.optString("nombre"),
            conectada = j.optBoolean("conectada"),
            bateria = if (j.has("bateria")) j.optInt("bateria") else null,
            bloqueada = j.optBoolean("bloqueada"),
        )
    }

    private fun <T> leer(bytes: ByteArray, tipo: String, convertir: (JSONObject) -> T): T? =
        runCatching {
            val j = JSONObject(String(bytes, Charsets.UTF_8))
            if (j.optString("tipo") != tipo) null else convertir(j)
        }.getOrNull()

    private fun entrenos(lista: JSONArray?, tipo: TipoEntreno): List<Entreno> {
        if (lista == null) return emptyList()
        return (0 until lista.length()).mapNotNull { i ->
            val e = lista.optJSONObject(i) ?: return@mapNotNull null
            val golpes = e.optJSONArray("golpes")
            Entreno(
                id = e.optString("id"),
                tipo = tipo,
                nombre = e.optString("nombre"),
                deporte = deporte(e.optString("deporte")),
                nivel = Nivel.entries.firstOrNull { it.name.equals(e.optString("nivel"), true) },
                categoria = e.optString("categoria").ifBlank { null },
                golpes = if (golpes == null) emptyList() else
                    (0 until golpes.length()).mapNotNull { k -> golpes.optJSONObject(k)?.let(::golpe) },
                series = e.optInt("repeticiones", 1),
                duraciones = e.optJSONArray("duraciones")?.let { d ->
                    (0 until d.length()).map { d.optInt(it) }
                } ?: emptyList(),
            )
        }
    }

    private fun golpe(j: JSONObject) = Golpe(
        zona = j.optString("zona"),
        efecto = j.optString("efecto"),
        velocidad = j.optInt("velocidad"),
        segundos = j.optDouble("segundos", 3.0),
        x = if (j.has("x")) j.optDouble("x").toFloat() else null,
        y = if (j.has("y")) j.optDouble("y").toFloat() else null,
    )

    private fun deporte(clave: String) =
        if (clave.equals("tenis", ignoreCase = true)) Deporte.TENIS else Deporte.PADEL
}
