package com.hammertechsports.reloj.ui

import android.content.res.Configuration
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.wear.compose.material.Text

private const val DIAMETRO = 227 // dp, como un Galaxy Watch 5 de 44 mm

/** Solo para la versión «vista»: enseña la app del reloj en el móvil, dentro de un círculo. */
@Composable
fun VistaEnMovil(contenido: @Composable () -> Unit) {
    val base = LocalConfiguration.current
    val reloj = Configuration(base).apply {
        screenWidthDp = DIAMETRO
        screenHeightDp = DIAMETRO
        smallestScreenWidthDp = DIAMETRO
        screenLayout = (screenLayout and Configuration.SCREENLAYOUT_ROUND_MASK.inv()) or
            Configuration.SCREENLAYOUT_ROUND_YES
    }
    Column(
        modifier = Modifier.fillMaxSize().background(Color(0xFF050608)),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(18.dp, Alignment.CenterVertically),
    ) {
        Text("VISTA PREVIA DEL RELOJ", color = Acento, fontSize = 13.sp)
        Box(
            modifier = Modifier
                .size(DIAMETRO.dp)
                .border(6.dp, Color(0xFF2A2F38), CircleShape)
                .clip(CircleShape)
                .background(Color.Black),
        ) {
            CompositionLocalProvider(LocalConfiguration provides reloj) { contenido() }
        }
        Text(
            "Modo demo. El botón atrás del móvil hace de botón del reloj.",
            color = TintaSuave, fontSize = 12.sp, textAlign = TextAlign.Center,
        )
    }
}
