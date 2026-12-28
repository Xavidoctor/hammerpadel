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
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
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
import kotlinx.coroutines.delay
import java.util.Locale

private val ES = Locale.forLanguageTag("es-ES")

@Composable
fun Reloj(control: ControlEntreno, salir: () -> Unit) {
    val pila by control.pila.collectAsState()
    // Deslizar a la derecha = volver, como en los relojes Wear OS.
    DeslizarParaVolver(
        clave = pila,
        alVolver = { if (!control.volverConGesto()) salir() },
    ) {
        PantallaActual(control, pila.last())
    }
}

@Composable
private fun PantallaActual(control: ControlEntreno, pantalla: Pantalla) {
    when (val p = pantalla) {
        Pantalla.Inicio -> Inicio(control)
        Pantalla.Entrenar -> Entrenar(control)
        Pantalla.Rutinas -> Rutinas(control)
        Pantalla.MiEntreno -> MiEntreno(control)
        is Pantalla.Preparados -> Preparados(control, p)
        is Pantalla.Rapido -> Rapido(control, p)
        is Pantalla.Detalle -> Detalle(control, p)
        is Pantalla.ElegirDuracion -> ElegirDuracion(control, p.entrenoId)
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
            item { Opcion("Entrenar", "Rápido, series o mi entreno", principal = true) { control.ir(Pantalla.Entrenar) } }
        }
        item { Opcion("Disparo único", "Lanza bolas una a una") { control.ir(Pantalla.DisparoUnico) } }
        item { Opcion("Avisar de una avería") { control.ir(Pantalla.Averia) } }
    }
}

@Composable
private fun Entrenar(control: ControlEntreno) {
    val cola by control.cola.collectAsState()
    Lista("Entrenar") {
        item { Opcion("Entreno rápido", "Elige nivel y objetivo") { control.ir(Pantalla.Rapido()) } }
        item {
            val n = cola.size
            Opcion("Mi entreno", if (n == 0) "Tu cola de series está vacía" else "$n ${if (n == 1) "serie" else "series"} en cola") {
                control.ir(Pantalla.MiEntreno)
            }
        }
        item { Opcion("Series preparadas", "Por nivel y tipo de golpe") { control.ir(Pantalla.Preparados()) } }
        item { Opcion("Mis series", "Las que creaste en el móvil") { control.ir(Pantalla.Rutinas) } }
    }
}

// ---------------------------------------------------------------- Elegir entreno

@Composable
private fun Rutinas(control: ControlEntreno) {
    val catalogo by control.catalogo.collectAsState()
    Lista("Mis series") {
        if (catalogo.rutinas.isEmpty()) {
            item { Text("Crea tus series en la app 2train y aparecerán aquí.", color = TintaSuave, textAlign = TextAlign.Center, fontSize = 12.sp) }
        }
        items(catalogo.rutinas) { r ->
            Opcion(r.nombre, "${r.deporte.texto} · ${r.golpes.size} bolas × ${r.series}") {
                control.ir(Pantalla.Detalle(r.id))
            }
        }
    }
}

@Composable
private fun MiEntreno(control: ControlEntreno) {
    val cola by control.cola.collectAsState()
    val maquina by control.maquina.collectAsState()
    Lista("Mi entreno") {
        if (cola.isEmpty()) {
            item {
                Text(
                    "Abre una serie y toca «Añadir a mi entreno». Se lanzarán una detrás de otra.",
                    color = TintaSuave, textAlign = TextAlign.Center, fontSize = 12.sp,
                )
            }
        } else {
            item {
                Opcion(
                    texto = if (maquina.bloqueada) "Máquina bloqueada" else "Lanzar entreno",
                    detalle = if (maquina.bloqueada) "Hace falta una reserva activa" else "${cola.size} series seguidas",
                    principal = !maquina.bloqueada,
                    activa = !maquina.bloqueada,
                ) { control.lanzarEntreno() }
            }
            items(cola.withIndex().toList()) { (i, c) ->
                val serie = control.buscar(c.serieId)
                val detalle = buildString {
                    append(c.minutos?.let { "$it min" } ?: serie?.let { "${it.golpes.size} bolas × ${it.series}" } ?: "")
                    append(if (i > 0) " · toca para subir" else "")
                }
                Opcion("${i + 1}. ${serie?.nombre ?: "Serie no disponible"}", detalle) { control.subirEnCola(i) }
            }
            item { Opcion("Quitar la última") { control.quitarDeCola(cola.lastIndex) } }
            item { Opcion("Vaciar") { control.vaciarCola() } }
        }
    }
}

@Composable
private fun Preparados(control: ControlEntreno, p: Pantalla.Preparados) {
    val catalogo by control.catalogo.collectAsState()
    when {
        p.deporte == null -> ElegirDeporte("Series preparadas") { control.ir(p.copy(deporte = it)) }
        p.nivel == null -> ElegirNivel("Series preparadas") { control.ir(p.copy(nivel = it)) }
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
        Lista("Serie") { item { Text("Esta serie ya no está en el móvil.", color = TintaSuave, textAlign = TextAlign.Center) } }
        return
    }
    val elegidos by control.minutos.collectAsState()
    val minutosElegidos = control.minutosDe(entreno, elegidos)
    Lista(titulo = null) {
        // Título y pista juntos, centrados en la pantalla, para que el título no choque con la hora.
        item { Spacer(Modifier.height(1.dp)) }
        item {
            Column(horizontalAlignment = Alignment.CenterHorizontally, modifier = Modifier.fillMaxWidth()) {
                Titulo(entreno.nombre, listOfNotNull(entreno.deporte.texto, entreno.nivel?.texto).joinToString(" · "))
                Spacer(Modifier.height(4.dp))
                VistaPrevia(entreno)
            }
        }
        item {
            val primero = entreno.golpes.firstOrNull()
            val resumen = buildString {
                append("${entreno.golpes.size} bolas")
                if (minutosElegidos == null) append(" × ${entreno.series} repeticiones")
                if (primero != null) append("\nvel. ${primero.velocidad} · ${primero.efecto}")
            }
            Text(resumen, color = TintaSuave, fontSize = 12.sp, textAlign = TextAlign.Center, modifier = Modifier.fillMaxWidth())
        }
        if (minutosElegidos != null) {
            item {
                Opcion("Duración: $minutosElegidos min", "Toca para cambiar") {
                    control.ir(Pantalla.ElegirDuracion(entreno.id))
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
        item {
            var anadida by remember(entreno.id) { mutableStateOf(false) }
            Opcion(
                if (anadida) "Añadida a mi entreno" else "Añadir a mi entreno",
                if (anadida) "Toca para añadirla otra vez" else "Se lanza en cola con otras series",
            ) {
                control.anadirACola(entreno, minutosElegidos)
                anadida = true
            }
        }
        items(entreno.golpes.withIndex().toList()) { (i, g) ->
            Text(
                "${i + 1}. ${g.zona}\n${g.efecto} · vel. ${g.velocidad} · ${segundos(g.segundos)}",
                color = TintaSuave, fontSize = 11.sp, textAlign = TextAlign.Center,
                modifier = Modifier.fillMaxWidth().padding(horizontal = 16.dp),
            )
        }
    }
}

/** Como en 2train: «¿Cuánto tiempo tienes?». La serie se repite hasta llenar ese tiempo. */
@Composable
private fun ElegirDuracion(control: ControlEntreno, entrenoId: String) {
    val entreno = control.buscar(entrenoId) ?: return
    val elegidos by control.minutos.collectAsState()
    val actual = control.minutosDe(entreno, elegidos)
    Lista("¿Cuánto tiempo tienes?") {
        items(entreno.duraciones) { m ->
            Opcion("$m min", if (m == actual) "Elegido" else null, principal = m == actual) {
                control.elegirMinutos(entreno, m)
                control.volver()
            }
        }
        item {
            Text(
                "La serie se repite hasta llenar ese tiempo. Puedes pararla cuando quieras.",
                color = TintaSuave, fontSize = 11.sp, textAlign = TextAlign.Center,
                modifier = Modifier.fillMaxWidth().padding(horizontal = 16.dp),
            )
        }
    }
}

/** Pista con la secuencia del entreno en bucle, para ver a dónde irá cada bola antes de lanzarlo. */
@Composable
private fun VistaPrevia(entreno: Entreno) {
    if (entreno.golpes.isEmpty()) return
    var bola by remember(entreno.id) { mutableIntStateOf(0) }
    LaunchedEffect(entreno.id) {
        while (true) {
            val g = entreno.golpes[bola % entreno.golpes.size]
            delay((g.segundos * 1000).toLong().coerceIn(1200, 2500))
            bola++
        }
    }
    val i = bola % entreno.golpes.size
    val g = entreno.golpes[i]
    Row(
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(8.dp, Alignment.CenterHorizontally),
        modifier = Modifier.fillMaxWidth(),
    ) {
        MiniPista(
            deporte = entreno.deporte,
            golpe = g,
            siguiente = entreno.golpes.getOrNull(i + 1) ?: entreno.golpes.first().takeIf { entreno.golpes.size > 1 },
            numeroBola = bola,
            enMarcha = true,
            modifier = Modifier.size(width = 60.dp, height = 116.dp),
        )
        Column(modifier = Modifier.width(92.dp)) {
            Text("BOLA ${i + 1}/${entreno.golpes.size}", color = Acento, fontSize = 11.sp, fontWeight = FontWeight.Bold)
            Text(g.zona, color = Tinta, fontSize = 12.sp, fontWeight = FontWeight.SemiBold, maxLines = 2)
            Text("${g.efecto} · vel. ${g.velocidad}", color = TintaSuave, fontSize = 11.sp, maxLines = 1)
            Text(segundos(g.segundos), color = TintaSuave, fontSize = 11.sp)
        }
    }
}

// ---------------------------------------------------------------- Entreno en curso

@Composable
private fun EnCurso(control: ControlEntreno) {
    val e by control.estado.collectAsState()
    val enPausa = e.estado == Estado.EN_PAUSA
    Box(Modifier.fillMaxSize().padding(horizontal = 14.dp), contentAlignment = Alignment.Center) {
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            if (e.seriesEnCola > 1) {
                Text("SERIE ${e.serieEnCola}/${e.seriesEnCola}", color = TintaSuave, fontSize = 9.sp, fontWeight = FontWeight.Bold)
            }
            Text(
                e.nombre.uppercase(), color = Acento, fontSize = 11.sp, fontWeight = FontWeight.Bold,
                maxLines = 1, overflow = TextOverflow.Ellipsis, modifier = Modifier.width(118.dp), textAlign = TextAlign.Center,
            )
            Row(verticalAlignment = Alignment.Bottom) {
                Text("${e.bolaEnSerie}", color = Tinta, fontSize = 40.sp, fontWeight = FontWeight.Black)
                Text(" /${e.bolasPorSerie}", color = TintaSuave, fontSize = 16.sp, modifier = Modifier.padding(bottom = 6.dp))
            }
            Text(
                if (enPausa) "EN PAUSA" else e.golpe?.let { "${it.efecto} · vel. ${it.velocidad} · rep. ${e.repeticion}/${e.repeticiones}" } ?: "",
                color = if (enPausa) Acento else TintaSuave, fontSize = 11.sp, maxLines = 1,
            )
            Text(e.golpe?.zona ?: "", color = TintaSuave, fontSize = 10.sp, maxLines = 1)
            Spacer(Modifier.height(6.dp))
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                Redondo(Icono.STOP, 38.dp, borde = true) { control.parar() }
                Redondo(if (enPausa) Icono.PLAY else Icono.PAUSA, 60.dp, descripcion = if (enPausa) "Seguir" else "Pausar", principal = true) { control.pausarOSeguir() }
                Redondo(Icono.SIGUIENTE, 38.dp, borde = true) { control.ordenar(Orden.Siguiente) }
            }
            Spacer(Modifier.height(4.dp))
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                Redondo(Icono.AJUSTES, 30.dp) { control.ir(Pantalla.Ajustes) }
                Text("quedan ${minutos(e.segundosRestantes)}", color = TintaSuave, fontSize = 11.sp)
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
        item { Opcion("Saltar a la siguiente repetición") { control.ordenar(Orden.Siguiente) } }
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
            Text("Entreno parado", color = Acento, fontSize = 15.sp, fontWeight = FontWeight.Bold)
            Text("¿Seguir o terminar?", color = Tinta, fontSize = 14.sp)
            Spacer(Modifier.height(12.dp))
            Row(horizontalArrangement = Arrangement.spacedBy(18.dp)) {
                Column(horizontalAlignment = Alignment.CenterHorizontally) {
                    Redondo(Icono.PLAY, 52.dp, descripcion = "Seguir", principal = true) { control.seguirTrasParar() }
                    Text("Seguir", color = TintaSuave, fontSize = 11.sp)
                }
                Column(horizontalAlignment = Alignment.CenterHorizontally) {
                    Redondo(Icono.STOP, 52.dp, descripcion = "Terminar", fondo = Rojo) { control.terminar() }
                    Text("Terminar", color = TintaSuave, fontSize = 11.sp)
                }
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
