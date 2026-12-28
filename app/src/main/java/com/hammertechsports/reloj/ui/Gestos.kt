package com.hammertechsports.reloj.ui

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.tween
import androidx.compose.foundation.gestures.detectHorizontalDragGestures
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.pointer.pointerInput
import kotlinx.coroutines.launch

/**
 * Deslizar el dedo hacia la derecha para volver a la pantalla anterior, como en Wear OS.
 * La pantalla acompaña al dedo; si se suelta antes de un tercio del ancho, vuelve a su sitio.
 */
@Composable
fun DeslizarParaVolver(clave: Any, alVolver: () -> Unit, contenido: @Composable () -> Unit) {
    val desplazamiento = remember { Animatable(0f) }
    val ambito = rememberCoroutineScope()
    LaunchedEffect(clave) { desplazamiento.snapTo(0f) } // pantalla nueva: sin desplazar

    Box(
        Modifier
            .fillMaxSize()
            .pointerInput(clave) {
                val umbral = size.width / 3f
                detectHorizontalDragGestures(
                    onDragEnd = {
                        ambito.launch {
                            if (desplazamiento.value > umbral) {
                                desplazamiento.animateTo(size.width.toFloat(), tween(120))
                                alVolver()
                                desplazamiento.snapTo(0f)
                            } else {
                                desplazamiento.animateTo(0f, tween(150))
                            }
                        }
                    },
                    onDragCancel = { ambito.launch { desplazamiento.animateTo(0f, tween(150)) } },
                ) { cambio, dx ->
                    cambio.consume()
                    ambito.launch { desplazamiento.snapTo((desplazamiento.value + dx).coerceAtLeast(0f)) }
                }
            }
            .graphicsLayer {
                translationX = desplazamiento.value
                alpha = 1f - (desplazamiento.value / size.width).coerceIn(0f, 0.7f)
            },
    ) {
        contenido()
    }
}
