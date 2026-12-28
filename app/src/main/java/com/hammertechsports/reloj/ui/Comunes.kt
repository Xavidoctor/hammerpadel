package com.hammertechsports.reloj.ui

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.wear.compose.foundation.lazy.ScalingLazyColumn
import androidx.wear.compose.foundation.lazy.ScalingLazyListScope
import androidx.wear.compose.foundation.lazy.rememberScalingLazyListState
import androidx.wear.compose.material.Chip
import androidx.wear.compose.material.ChipDefaults
import androidx.wear.compose.material.Colors
import androidx.wear.compose.material.MaterialTheme
import androidx.wear.compose.material.PositionIndicator
import androidx.wear.compose.material.Scaffold
import androidx.wear.compose.material.Text
import androidx.wear.compose.material.TimeText

// Colores de la web Hammer Tech Sports.
val Fondo = Color(0xFF0B0D10)
val Superficie = Color(0xFF1B1F26)
val Acento = Color(0xFFD7FF1E)
val Tinta = Color(0xFFF3F4F1)
val TintaSuave = Color(0xFFA5ADBB)
val Rojo = Color(0xFFFF5A5A)
val Pista = Color(0xFF1D4FBF)

@Composable
fun TemaReloj(contenido: @Composable () -> Unit) {
    MaterialTheme(
        colors = Colors(
            primary = Acento,
            primaryVariant = Acento,
            secondary = Pista,
            background = Fondo,
            surface = Superficie,
            error = Rojo,
            onPrimary = Fondo,
            onSecondary = Tinta,
            onBackground = Tinta,
            onSurface = Tinta,
            onSurfaceVariant = TintaSuave,
            onError = Fondo,
        ),
        content = contenido,
    )
}

/** Lista que se curva con la pantalla redonda, con la hora arriba. */
@Composable
fun Lista(titulo: String?, contenido: ScalingLazyListScope.() -> Unit) {
    val estado = rememberScalingLazyListState()
    Scaffold(
        timeText = { TimeText() },
        positionIndicator = { PositionIndicator(scalingLazyListState = estado) },
    ) {
        ScalingLazyColumn(
            modifier = Modifier.fillMaxWidth(),
            state = estado,
            contentPadding = PaddingValues(horizontal = 10.dp, vertical = 28.dp),
            verticalArrangement = Arrangement.spacedBy(6.dp),
        ) {
            if (titulo != null) {
                item { Titulo(titulo) }
            }
            contenido()
        }
    }
}

@Composable
fun Titulo(texto: String, subtitulo: String? = null) {
    // Con margen a los lados: arriba la pantalla redonda es más estrecha.
    androidx.compose.foundation.layout.Column(
        horizontalAlignment = androidx.compose.ui.Alignment.CenterHorizontally,
        modifier = Modifier.fillMaxWidth().padding(horizontal = 22.dp),
    ) {
        Text(
            texto.uppercase(),
            color = Acento,
            fontSize = 13.sp,
            fontWeight = FontWeight.Bold,
            textAlign = TextAlign.Center,
            maxLines = 2,
            overflow = TextOverflow.Ellipsis,
        )
        if (subtitulo != null) {
            Text(subtitulo, color = TintaSuave, fontSize = 11.sp, textAlign = TextAlign.Center, maxLines = 1)
        }
    }
}

/** Opción de lista. principal = amarilla (acción importante). */
@Composable
fun Opcion(
    texto: String,
    detalle: String? = null,
    principal: Boolean = false,
    activa: Boolean = true,
    onClick: () -> Unit,
) {
    Chip(
        label = {
            Text(
                texto, maxLines = 2, fontWeight = FontWeight.SemiBold,
                textAlign = TextAlign.Center, modifier = Modifier.fillMaxWidth(),
            )
        },
        secondaryLabel = if (detalle != null) {
            {
                Text(
                    detalle, maxLines = 2, fontSize = 11.sp,
                    textAlign = TextAlign.Center, modifier = Modifier.fillMaxWidth(),
                )
            }
        } else {
            null
        },
        onClick = onClick,
        enabled = activa,
        colors = if (principal) {
            ChipDefaults.primaryChipColors(backgroundColor = Acento, contentColor = Fondo, secondaryContentColor = Fondo)
        } else {
            ChipDefaults.primaryChipColors(backgroundColor = Superficie, contentColor = Tinta, secondaryContentColor = TintaSuave)
        },
        modifier = Modifier.fillMaxWidth(),
    )
}

enum class Icono(val descripcion: String) {
    PAUSA("Pausar"), PLAY("Seguir"), STOP("Parar"), SIGUIENTE("Siguiente repetición"),
    MAS("Subir"), MENOS("Bajar"), AJUSTES("Ajustar"), CHECK("Aceptar"), CERRAR("Cancelar"),
}

/** Iconos dibujados a mano para no cargar librerías. */
@Composable
fun DibujoIcono(icono: Icono, color: Color, tamano: Dp = 22.dp) {
    Canvas(Modifier.size(tamano)) {
        val w = size.width
        val h = size.height
        val grosor = w * 0.14f
        when (icono) {
            Icono.PAUSA -> {
                val ancho = w * 0.26f
                drawRoundRect(color, Offset(w * 0.18f, h * 0.15f), Size(ancho, h * 0.7f), CornerRadius(3f))
                drawRoundRect(color, Offset(w * 0.56f, h * 0.15f), Size(ancho, h * 0.7f), CornerRadius(3f))
            }
            Icono.PLAY -> drawPath(
                Path().apply { moveTo(w * 0.25f, h * 0.12f); lineTo(w * 0.88f, h * 0.5f); lineTo(w * 0.25f, h * 0.88f); close() },
                color,
            )
            Icono.STOP -> drawRoundRect(color, Offset(w * 0.2f, h * 0.2f), Size(w * 0.6f, h * 0.6f), CornerRadius(4f))
            Icono.SIGUIENTE -> {
                drawPath(
                    Path().apply { moveTo(w * 0.15f, h * 0.15f); lineTo(w * 0.65f, h * 0.5f); lineTo(w * 0.15f, h * 0.85f); close() },
                    color,
                )
                drawRect(color, Offset(w * 0.68f, h * 0.15f), Size(w * 0.16f, h * 0.7f))
            }
            Icono.MAS -> {
                drawLine(color, Offset(w * 0.5f, h * 0.15f), Offset(w * 0.5f, h * 0.85f), grosor)
                drawLine(color, Offset(w * 0.15f, h * 0.5f), Offset(w * 0.85f, h * 0.5f), grosor)
            }
            Icono.MENOS -> drawLine(color, Offset(w * 0.15f, h * 0.5f), Offset(w * 0.85f, h * 0.5f), grosor)
            Icono.AJUSTES -> {
                for (i in 0..2) {
                    val y = h * (0.22f + i * 0.28f)
                    drawLine(color, Offset(w * 0.1f, y), Offset(w * 0.9f, y), grosor * 0.6f)
                    val x = w * listOf(0.3f, 0.7f, 0.45f)[i]
                    drawCircle(color, w * 0.11f, Offset(x, y))
                }
            }
            Icono.CHECK -> drawPath(
                Path().apply { moveTo(w * 0.15f, h * 0.52f); lineTo(w * 0.4f, h * 0.78f); lineTo(w * 0.87f, h * 0.25f) },
                color,
                style = androidx.compose.ui.graphics.drawscope.Stroke(width = grosor),
            )
            Icono.CERRAR -> {
                drawLine(color, Offset(w * 0.2f, h * 0.2f), Offset(w * 0.8f, h * 0.8f), grosor)
                drawLine(color, Offset(w * 0.8f, h * 0.2f), Offset(w * 0.2f, h * 0.8f), grosor)
            }
        }
    }
}

fun minutos(segundos: Int): String = "%d:%02d".format(segundos / 60, segundos % 60)
