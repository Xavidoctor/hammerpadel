package com.hammertechsports.reloj

import android.os.Bundle
import android.view.WindowManager
import androidx.activity.ComponentActivity
import androidx.activity.OnBackPressedCallback
import androidx.activity.compose.setContent
import androidx.activity.viewModels
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.lifecycleScope
import androidx.lifecycle.repeatOnLifecycle
import com.hammertechsports.reloj.sesion.ControlEntreno
import com.hammertechsports.reloj.sesion.Estado
import com.hammertechsports.reloj.ui.Reloj
import com.hammertechsports.reloj.ui.TemaReloj
import com.hammertechsports.reloj.ui.VistaEnMovil
import kotlinx.coroutines.launch

class MainActivity : ComponentActivity() {

    private val control: ControlEntreno by viewModels()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        // Botón físico de atrás: en el entreno pausa y sigue; en el resto vuelve.
        onBackPressedDispatcher.addCallback(this, object : OnBackPressedCallback(true) {
            override fun handleOnBackPressed() {
                if (!control.atras()) {
                    isEnabled = false
                    onBackPressedDispatcher.onBackPressed()
                    isEnabled = true
                }
            }
        })

        // Pantalla encendida solo mientras hay un entreno en marcha.
        lifecycleScope.launch {
            repeatOnLifecycle(Lifecycle.State.STARTED) {
                control.estado.collect { e ->
                    val activo = e.estado == Estado.EN_MARCHA || e.estado == Estado.EN_PAUSA
                    if (activo) {
                        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    } else {
                        window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    }
                }
            }
        }

        setContent {
            TemaReloj {
                if (BuildConfig.VISTA_MOVIL) VistaEnMovil { Reloj(control, ::finish) } else Reloj(control, ::finish)
            }
        }
    }
}
