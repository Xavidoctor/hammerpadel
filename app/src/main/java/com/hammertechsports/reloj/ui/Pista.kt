package com.hammertechsports.reloj.ui

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import com.hammertechsports.reloj.sesion.Deporte
import com.hammertechsports.reloj.sesion.Golpe
import kotlin.math.PI
import kotlin.math.sin

private val PistaOscura = Color(0xFF0F2A66)
// En 2train la pista de tenis es verde.
private val TenisVerde = Color(0xFF2E6B47)
private val TenisOscuro = Color(0xFF1A3F2A)
private val Linea = Color(0xFFE9EEFC)

/**
 * Pista vista desde arriba, con la máquina al fondo de arriba y el jugador abajo
 * (revés a la izquierda, derecha a la derecha, como en 2train). Cada bola nueva vuela
 * desde la máquina hasta su bote; la siguiente se marca con un círculo discontinuo.
 * El bote es aproximado hasta calibrar la máquina.
 */
@Composable
fun MiniPista(
    deporte: Deporte,
    golpe: Golpe?,
    siguiente: Golpe?,
    numeroBola: Int, // cambia con cada bola lanzada
    enMarcha: Boolean,
    modifier: Modifier = Modifier,
) {
    val vuelo = remember { Animatable(1f) }
    LaunchedEffect(numeroBola) {
        if (enMarcha && golpe != null) {
            val ms = (golpe.segundos * 1000 * 0.55).toInt().coerceIn(350, 900)
            vuelo.snapTo(0f)
            vuelo.animateTo(1f, tween(ms, easing = FastOutSlowInEasing))
        }
    }
    val latido by rememberInfiniteTransition(label = "latido").animateFloat(
        initialValue = 0f,
        targetValue = 1f,
        animationSpec = infiniteRepeatable(tween(1100, easing = LinearEasing), RepeatMode.Restart),
        label = "anillo",
    )

    Canvas(modifier) {
        val margen = size.width * 0.08f
        val campo = Size(size.width - margen * 2, size.height - margen * 2)
        val origen = Offset(margen, margen)

        // Fondo y pista
        val tenis = deporte == Deporte.TENIS
        drawRoundRect(if (tenis) TenisOscuro else PistaOscura, cornerRadius = CornerRadius(size.width * 0.1f))
        drawRect(if (tenis) TenisVerde else Pista, origen, campo)
        dibujarLineas(deporte, origen, campo)

        // Máquina, en el centro del fondo de arriba
        val maquina = Offset(origen.x + campo.width / 2, origen.y + campo.height * 0.035f)
        val lado = size.width * 0.13f
        drawRoundRect(
            Fondo, Offset(maquina.x - lado / 2, maquina.y - lado / 2), Size(lado, lado), CornerRadius(lado * 0.25f),
        )
        drawCircle(Acento, lado * 0.18f, maquina)

        fun enPista(g: Golpe): Offset {
            val (x, y) = g.bote()
            return Offset(origen.x + campo.width * x, origen.y + campo.height * (0.5f + 0.5f * y))
        }

        val radio = size.width * 0.075f

        // Siguiente bola
        siguiente?.let {
            drawCircle(
                Acento, radio, enPista(it),
                style = Stroke(width = radio * 0.3f, pathEffect = PathEffect.dashPathEffect(floatArrayOf(radio * 0.5f, radio * 0.4f))),
            )
        }

        // Bola actual
        golpe?.let {
            val destino = enPista(it)
            val p = vuelo.value
            drawLine(Acento.copy(alpha = 0.35f), maquina, destino, strokeWidth = size.width * 0.015f)
            if (p < 1f) {
                val suelo = lerp(maquina, destino, p)
                val altura = sin(PI * p).toFloat()
                drawCircle(Color.Black.copy(alpha = 0.35f), radio * 0.8f, suelo) // sombra
                drawCircle(
                    Acento, radio * (1f + 0.55f * altura),
                    Offset(suelo.x, suelo.y - altura * campo.height * 0.06f),
                )
            } else {
                if (enMarcha) {
                    drawCircle(
                        Acento.copy(alpha = (1f - latido) * 0.8f), radio * (1f + latido * 1.4f), destino,
                        style = Stroke(width = radio * 0.25f),
                    )
                }
                drawCircle(Acento, radio, destino)
                drawCircle(Fondo, radio, destino, style = Stroke(width = radio * 0.22f))
            }
        }
    }
}

private fun DrawScope.dibujarLineas(deporte: Deporte, o: Offset, c: Size) {
    val g = size.width * 0.018f
    val red = o.y + c.height / 2
    fun h(y: Float, x1: Float = o.x, x2: Float = o.x + c.width, grosor: Float = g) =
        drawLine(Linea, Offset(x1, y), Offset(x2, y), grosor)
    fun v(x: Float, y1: Float, y2: Float) = drawLine(Linea, Offset(x, y1), Offset(x, y2), g)

    drawRect(Linea, o, c, style = Stroke(width = g))
    val centro = o.x + c.width / 2
    when (deporte) {
        Deporte.PADEL -> {
            // Pista de 10 x 20 m: líneas de saque a 6,95 m de la red.
            val saque = c.height / 2 * 0.695f
            h(red - saque)
            h(red + saque)
            v(centro, red - saque, red + saque)
        }
        Deporte.TENIS -> {
            // 10,97 x 23,77 m: pasillos de 1,37 m y líneas de saque a 6,40 m de la red.
            val pasillo = c.width * 0.125f
            v(o.x + pasillo, o.y, o.y + c.height)
            v(o.x + c.width - pasillo, o.y, o.y + c.height)
            val saque = c.height / 2 * 0.538f
            h(red - saque, o.x + pasillo, o.x + c.width - pasillo)
            h(red + saque, o.x + pasillo, o.x + c.width - pasillo)
            v(centro, red - saque, red + saque)
        }
    }
    h(red, o.x - g * 2, o.x + c.width + g * 2, g * 1.8f) // red
}

private fun lerp(a: Offset, b: Offset, t: Float) = Offset(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t)
