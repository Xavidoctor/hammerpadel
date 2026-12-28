package com.hammertechsports.reloj.ui

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.wear.compose.foundation.lazy.items
import androidx.wear.compose.material.Button
import androidx.wear.compose.material.ButtonDefaults
import androidx.wear.compose.material.Text
import com.hammertechsports.reloj.sesion.ControlEntreno
import com.hammertechsports.reloj.sesion.Deporte
import com.hammertechsports.reloj.sesion.Entreno
import com.hammertechsports.reloj.sesion.Estado
import com.hammertechsports.reloj.sesion.Modalidad
import com.hammertechsports.reloj.sesion.Nivel
import com.hammertechsports.reloj.sesion.Orden
import com.hammertechsports.reloj.sesion.Pantalla
import java.util.Locale

private val ES = Locale.forLanguageTag("es-ES")

@Composable
fun Reloj(control: ControlEntreno) {
    val pila by control.pila.collectAsState()
    when (val p = pila.last()) {
        Pantalla.Inicio -> Inicio(control)
        Pantalla.Entrenar -> Entrenar(control)
        Pantalla.Rutinas -> Rutinas(control)
        is Pantalla.Preparados -> Preparados(control, p)
        is Pantalla.Rapido -> Rapido(control, p)
        is Pantalla.Detalle -> Detalle(control, p)
        Pantalla.EnCurso -> EnCurso(control)
        Pantalla.Ajustes -> Ajustes(control)
        Pantalla.ConfirmarParar -> ConfirmarParar(control)
        Pantalla.Fin -> Fin(control)
        Pantalla.DisparoUnico -> DisparoUnico(control)
        Pantalla.Averia -> Averia(control)
        is Pantalla.AveriaEnviada -> AveriaEnviada(control, p.alMovil)
    }
}

// ---------------------------------------------------------------- Inicio

@Composable
private fun Inicio(control: ControlEntreno) {
    val maquina by control.maquina.collectAsState()
    val conMovil by control.conMovil.collectAsState()
    val estado by control.estado.collectAsState()
    val activo = estado.estado == Estado.EN_MARCHA || estado.estado == Estado.EN_PAUSA
    Lista(titulo = null) {
        item {
            Column(horizontalAlignment = Alignment.CenterHorizontally, modifier = Modifier.fillMaxWidth()) {
                Text("2train", color = Acento, fontSize = 20.sp, fontWeight = FontWeight.Black)
                val bateria = maquina.bateria?.let { " · $it %" } ?: ""
                Text(
                    if (maquina.conectada) "${maquina.nombre}$bateria" else "Sin máquina",
                    color = Tinta, fontSize = 12.sp, textAlign = TextAlign.Center,
                )
                Text(
                    if (conMovil) "Conectado a 2train" else "Modo demo, sin móvil",
                    color = TintaSuave, fontSize = 11.sp,
                )
            }
        }
        if (maquina.bloqueada) {
            item { Opcion("Máquina bloqueada", "Hace falta una reserva activa", activa = false) {} }
        }
        if (activo) {
            item { Opcion("Volver al entreno", estado.nombre, principal = true) { control.ir(Pantalla.EnCurso) } }
        } else {
            item { Opcion("Entrenar", "Rápido, preparados o tus rutinas", principal = true) { control.ir(Pantalla.Entrenar) } }
        }
        item { Opcion("Disparo único", "Lanza bolas una a una") { control.ir(Pantalla.DisparoUnico) } }
        item { Opcion("Avisar de una avería") { control.ir(Pantalla.Averia) } }
    }
}

@Composable
private fun Entrenar(control: ControlEntreno) {
    Lista("Entrenar") {
        item { Opcion("Entreno rápido", "Elige nivel y objetivo") { control.ir(Pantalla.Rapido()) } }
        item { Opcion("Entrenos preparados", "Por nivel y tipo de golpe") { control.ir(Pantalla.Preparados()) } }
        item { Opcion("Mis rutinas", "Las que creaste en el móvil") { control.ir(Pantalla.Rutinas) } }
    }
}

// ---------------------------------------------------------------- Elegir entreno

@Composable
private fun Rutinas(control: ControlEntreno) {
    val catalogo by control.catalogo.collectAsState()
    Lista("Mis rutinas") {
        if (catalogo.rutinas.isEmpty()) {
            item { Text("Crea tus rutinas en la app 2train y aparecerán aquí.", color = TintaSuave, textAlign = TextAlign.Center, fontSize = 12.sp) }
        }
        items(catalogo.rutinas) { r ->
            Opcion(r.nombre, "${r.deporte.texto} · ${r.golpes.size} bolas · ${r.series} series") {
                control.ir(Pantalla.Detalle(r.id))
            }
        }
    }
}

@Composable
private fun Preparados(control: ControlEntreno, p: Pantalla.Preparados) {
    val catalogo by control.catalogo.collectAsState()
    when {
        p.deporte == null -> ElegirDeporte("Preparados") { control.ir(p.copy(deporte = it)) }
        p.nivel == null -> ElegirNivel("Preparados") { control.ir(p.copy(nivel = it)) }
        else -> {
            val lista = catalogo.preparados.filter { it.deporte == p.deporte && it.nivel == p.nivel }
            ListaEntrenos("${p.deporte.texto} · ${p.nivel.texto}", lista) { control.ir(Pantalla.Detalle(it.id)) }
        }
    }
}

@Composable
private fun Rapido(control: ControlEntreno, p: Pantalla.Rapido) {
    val catalogo by control.catalogo.collectAsState()
    when {
        p.deporte == null -> ElegirDeporte("Entreno rápido") { control.ir(p.copy(deporte = it)) }
        p.deporte == Deporte.TENIS && p.modalidad == null -> Lista("¿Individuales o dobles?") {
            items(Modalidad.entries) { m -> Opcion(m.texto, m.detalle) { control.ir(p.copy(modalidad = m)) } }
        }
        p.nivel == null -> ElegirNivel("Entreno rápido") { control.ir(p.copy(nivel = it)) }
        else -> {
            val delDeporte = catalogo.preparados.filter { it.deporte == p.deporte }
            val lista = delDeporte.filter { it.nivel == p.nivel }.ifEmpty { delDeporte }
            ListaEntrenos("¿Qué trabajamos?", lista) { control.ir(Pantalla.Detalle(it.id, rapido = true)) }
        }
    }
}

@Composable
private fun ElegirDeporte(titulo: String, elegir: (Deporte) -> Unit) {
    Lista(titulo) { items(Deporte.entries) { d -> Opcion(d.texto) { elegir(d) } } }
}

@Composable
private fun ElegirNivel(titulo: String, elegir: (Nivel) -> Unit) {
    val detalle = mapOf(
        Nivel.INICIACION to "Aprendiendo los golpes",
        Nivel.INTERMEDIO to "Juegas con regularidad",
        Nivel.AVANZADO to "Compites o juegas mucho",
    )
    Lista(titulo) { items(Nivel.entries) { n -> Opcion(n.texto, detalle[n]) { elegir(n) } } }
}

@Composable
private fun ListaEntrenos(titulo: String, lista: List<Entreno>, abrir: (Entreno) -> Unit) {
    Lista(titulo) {
        if (lista.isEmpty()) {
            item { Text("No hay entrenos para esta elección.", color = TintaSuave, textAlign = TextAlign.Center, fontSize = 12.sp) }
        }
        items(lista) { e -> Opcion(e.nombre, e.categoria ?: "${e.golpes.size} bolas") { abrir(e) } }
    }
}

@Composable
private fun Detalle(control: ControlEntreno, p: Pantalla.Detalle) {
    val entreno = control.buscar(p.entrenoId)
    val maquina by control.maquina.collectAsState()
    if (entreno == null) {
        Lista("Entreno") { item { Text("Este entreno ya no está en el móvil.", color = TintaSuave, textAlign = TextAlign.Center) } }
        return
    }
    var indiceDuracion by remember(entreno.id) {
        mutableIntStateOf(entreno.duraciones.indexOf(20).coerceAtLeast(0))
    }
    val minutosElegidos = entreno.duraciones.getOrNull(indiceDuracion)
    Lista(titulo = null) {
        item {
            Titulo(entreno.nombre, listOfNotNull(entreno.deporte.texto, entreno.nivel?.texto).joinToString(" · "))
        }
        item {
            val primero = entreno.golpes.firstOrNull()
            val resumen = buildString {
                append("${entreno.golpes.size} bolas por serie")
                if (minutosElegidos == null) append(" · ${entreno.series} series")
                if (primero != null) append("\nvel. ${primero.velocidad} · ${primero.efecto}")
            }
            Text(resumen, color = TintaSuave, fontSize = 12.sp, textAlign = TextAlign.Center, modifier = Modifier.fillMaxWidth())
        }
        if (minutosElegidos != null) {
            item {
                Opcion("Duración: $minutosElegidos min", "Toca para cambiar") {
                    indiceDuracion = (indiceDuracion + 1) % entreno.duraciones.size
                }
            }
        }
        item {
            Opcion(
                texto = if (maquina.bloqueada) "Máquina bloqueada" else "Lanzar ahora",
                detalle = if (maquina.bloqueada) "Hace falta una reserva activa" else null,
                principal = !maquina.bloqueada,
                activa = !maquina.bloqueada,
            ) { control.lanzar(entreno, minutosElegidos) }
        }
        items(entreno.golpes.withIndex().toList()) { (i, g) ->
            Text(
                "${i + 1}. ${g.zona}\n   ${g.efecto} · vel. ${g.velocidad} · ${segundos(g.segundos)}",
                color = TintaSuave, fontSize = 11.sp, modifier = Modifier.fillMaxWidth(),
            )
        }
    }
}

// ---------------------------------------------------------------- Entreno en curso

@Composable
private fun EnCurso(control: ControlEntreno) {
    val e by control.estado.collectAsState()
    val enPausa = e.estado == Estado.EN_PAUSA
    Box(Modifier.fillMaxSize().padding(horizontal = 12.dp), contentAlignment = Alignment.Center) {
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            Text(
                e.nombre.uppercase(), color = Acento, fontSize = 11.sp, fontWeight = FontWeight.Bold,
                maxLines = 1, overflow = TextOverflow.Ellipsis, modifier = Modifier.width(140.dp), textAlign = TextAlign.Center,
            )
            Spacer(Modifier.height(3.dp))
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                MiniPista(
                    deporte = e.deporte,
                    golpe = e.golpe,
                    siguiente = e.siguiente,
                    numeroBola = e.bolasLanzadas,
                    enMarcha = e.estado == Estado.EN_MARCHA,
                    modifier = Modifier.size(width = 54.dp, height = 104.dp),
                )
                Column(horizontalAlignment = Alignment.Start, modifier = Modifier.width(96.dp)) {
                    Row(verticalAlignment = Alignment.Bottom) {
                        Text("${e.bolaEnSerie}", color = Tinta, fontSize = 38.sp, fontWeight = FontWeight.Black)
                        Text(" /${e.bolasPorSerie}", color = TintaSuave, fontSize = 15.sp, modifier = Modifier.padding(bottom = 6.dp))
                    }
                    if (enPausa) {
                        Text("EN PAUSA", color = Acento, fontSize = 12.sp, fontWeight = FontWeight.Bold)
                    } else {
                        Text(e.golpe?.let { "${it.efecto} · vel. ${it.velocidad}" } ?: "", color = Tinta, fontSize = 11.sp, maxLines = 1)
                    }
                    Text(e.golpe?.zona ?: "", color = TintaSuave, fontSize = 10.sp, maxLines = 1)
                    Text("serie ${e.serie}/${e.series}", color = TintaSuave, fontSize = 10.sp, maxLines = 1)
                    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                        Redondo(Icono.AJUSTES, 26.dp) { control.ir(Pantalla.Ajustes) }
                        Text(minutos(e.segundosRestantes), color = TintaSuave, fontSize = 11.sp)
                    }
                }
            }
            Spacer(Modifier.height(6.dp))
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                Redondo(Icono.STOP, 38.dp, borde = true) { control.ir(Pantalla.ConfirmarParar) }
                Redondo(if (enPausa) Icono.PLAY else Icono.PAUSA, 56.dp, descripcion = if (enPausa) "Seguir" else "Pausar", principal = true) { control.pausarOSeguir() }
                Redondo(Icono.SIGUIENTE, 38.dp, borde = true) { control.ordenar(Orden.Siguiente) }
            }
        }
    }
}

@Composable
private fun Ajustes(control: ControlEntreno) {
    val e by control.estado.collectAsState()
    Lista("Ajustar en pista") {
        item {
            Regulador(
                "Velocidad", e.golpe?.let { "${it.velocidad}/10" } ?: "-",
                menos = { control.ordenar(Orden.AjustarVelocidad(-1)) },
                mas = { control.ordenar(Orden.AjustarVelocidad(+1)) },
            )
        }
        item {
            Regulador(
                "Tiempo entre bolas", e.golpe?.let { segundos(it.segundos) } ?: "-",
                menos = { control.ordenar(Orden.AjustarRitmo(-0.5)) },
                mas = { control.ordenar(Orden.AjustarRitmo(+0.5)) },
            )
        }
        item { Opcion("Saltar a la siguiente serie") { control.ordenar(Orden.Siguiente) } }
        item { Opcion("Volver", principal = true) { control.volver() } }
    }
}

@Composable
private fun Regulador(nombre: String, valor: String, menos: () -> Unit, mas: () -> Unit) {
    Column(horizontalAlignment = Alignment.CenterHorizontally, modifier = Modifier.fillMaxWidth()) {
        Text(nombre, color = TintaSuave, fontSize = 11.sp)
        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            Redondo(Icono.MENOS, 36.dp, descripcion = "Bajar $nombre", borde = true, onClick = menos)
            Text(valor, color = Tinta, fontSize = 18.sp, fontWeight = FontWeight.Bold, modifier = Modifier.width(64.dp), textAlign = TextAlign.Center)
            Redondo(Icono.MAS, 36.dp, descripcion = "Subir $nombre", borde = true, onClick = mas)
        }
    }
}

@Composable
private fun ConfirmarParar(control: ControlEntreno) {
    Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            Text("¿Parar el entreno?", color = Tinta, fontSize = 16.sp, fontWeight = FontWeight.Bold)
            Spacer(Modifier.height(12.dp))
            Row(horizontalArrangement = Arrangement.spacedBy(16.dp)) {
                Redondo(Icono.CERRAR, 52.dp, descripcion = "No, seguir", borde = true) { control.volver() }
                Redondo(Icono.CHECK, 52.dp, descripcion = "Sí, parar", fondo = Rojo) { control.parar() }
            }
        }
    }
}

@Composable
private fun Fin(control: ControlEntreno) {
    val e by control.estado.collectAsState()
    Lista(titulo = null) {
        item { Titulo("Entreno terminado", e.nombre) }
        item {
            Column(horizontalAlignment = Alignment.CenterHorizontally, modifier = Modifier.fillMaxWidth()) {
                Text("${e.bolasLanzadas}", color = Tinta, fontSize = 36.sp, fontWeight = FontWeight.Black)
                Text("bolas en ${minutos(e.segundosTranscurridos)}", color = TintaSuave, fontSize = 12.sp)
            }
        }
        item { Opcion("Hecho", principal = true) { control.cerrarEntreno() } }
    }
}

// ---------------------------------------------------------------- Otros controles

@Composable
private fun DisparoUnico(control: ControlEntreno) {
    val efectos = listOf("Plano", "Topspin", "Cortado", "Liftado")
    var efecto by remember { mutableIntStateOf(0) }
    var velocidad by remember { mutableIntStateOf(4) }
    val disparos by control.disparos.collectAsState()
    Lista("Disparo único") {
        item {
            Column(horizontalAlignment = Alignment.CenterHorizontally, modifier = Modifier.fillMaxWidth()) {
                Redondo(Icono.PLAY, 64.dp, descripcion = "Lanzar una bola", principal = true) { control.disparoUnico(efectos[efecto], velocidad) }
                Text("Lanzadas: $disparos", color = TintaSuave, fontSize = 11.sp)
            }
        }
        item {
            Regulador(
                "Velocidad", "$velocidad/10",
                menos = { velocidad = (velocidad - 1).coerceAtLeast(1) },
                mas = { velocidad = (velocidad + 1).coerceAtMost(10) },
            )
        }
        item { Opcion("Efecto: ${efectos[efecto]}", "Toca para cambiar") { efecto = (efecto + 1) % efectos.size } }
    }
}

@Composable
private fun Averia(control: ControlEntreno) {
    val motivos = listOf(
        "No lanza bolas" to "alta",
        "Se atasca la bola" to "alta",
        "No conecta con el móvil" to "media",
        "Se queda sin batería" to "media",
        "Hace un ruido raro" to "baja",
        "Otra cosa" to "baja",
    )
    Lista("¿Qué le pasa?") {
        items(motivos) { (texto, gravedad) -> Opcion(texto) { control.avisarAveria(texto, gravedad) } }
    }
}

@Composable
private fun AveriaEnviada(control: ControlEntreno, alMovil: Boolean) {
    Box(Modifier.fillMaxSize().padding(16.dp), contentAlignment = Alignment.Center) {
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            DibujoIcono(Icono.CHECK, Acento, 36.dp)
            Text(
                if (alMovil) "Aviso enviado. Lo verás en 2train." else "Modo demo: con 2train conectado, el aviso llega al panel.",
                color = Tinta, fontSize = 13.sp, textAlign = TextAlign.Center,
            )
            Spacer(Modifier.height(8.dp))
            Redondo(Icono.CHECK, 44.dp, descripcion = "Vale", principal = true) { control.volver() }
        }
    }
}

// ---------------------------------------------------------------- Piezas

@Composable
private fun Redondo(
    icono: Icono,
    tamano: Dp,
    descripcion: String = icono.descripcion,
    principal: Boolean = false,
    borde: Boolean = false,
    fondo: Color? = null,
    onClick: () -> Unit,
) {
    val colorFondo = fondo ?: if (principal) Acento else if (borde) Fondo else Superficie
    val colorIcono = if (principal || fondo != null) Fondo else Tinta
    Button(
        onClick = onClick,
        modifier = Modifier.size(tamano).semantics { contentDescription = descripcion },
        colors = ButtonDefaults.buttonColors(backgroundColor = colorFondo, contentColor = colorIcono),
        border = ButtonDefaults.buttonBorder(
            borderStroke = if (borde) BorderStroke(1.5.dp, TintaSuave) else null,
        ),
    ) {
        DibujoIcono(icono, colorIcono, tamano * 0.4f)
    }
}

private fun segundos(s: Double) = String.format(ES, "%.1f s", s)
