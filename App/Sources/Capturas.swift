import Foundation
import RelojCore

/// Abre la app directamente en una pantalla para hacer capturas en el simulador:
/// `xcrun simctl launch booted com.hammertechsports.reloj.watch -captura encurso`.
/// Sin ese argumento no hace nada.
enum Capturas {
    static var activas: Bool { ProcessInfo.processInfo.arguments.contains("-captura") }

    static func preparar(_ c: ControlReloj) {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-captura"), i + 1 < args.count else { return }
        Idioma.forzar("es")   // el simulador está en inglés; las capturas «-en» lo cambian
        let demo = CatalogoDemo.catalogo
        switch args[i + 1] {
        case "entrenar":
            c.ir(.entrenar)
        case "preparadas":
            c.ir(.entrenar); c.ir(.preparadas(deporte: .padel, nivel: .intermedio))
        case "detalle":
            c.ir(.entrenar); c.ir(.detalle(serieId: "p-fondo-dr", rapido: false))
        case "detalle-tenis":
            c.ir(.entrenar); c.ir(.detalle(serieId: "t-cruzado", rapido: false))
        case "mientreno":
            c.anadirACola(demo.preparadas[0], minutos: 15)
            c.anadirACola(demo.mias[0], minutos: nil)
            c.ir(.entrenar); c.ir(.miEntreno)
        case "encurso":
            c.lanzar(demo.mias[0], minutos: nil)
            c.demo.avanzar(ms: 6_500)
        case "ajustes":
            c.lanzar(demo.mias[0], minutos: nil)
            c.ir(.ajustes)
        case "parar":
            c.lanzar(demo.mias[0], minutos: nil)
            c.demo.avanzar(ms: 3_000)
            c.parar()
        case "fin":
            c.lanzar(demo.mias[1], minutos: nil)
            c.demo.avanzar(ms: 9_000)
            c.ordenar(.parar)
        case "disparo":
            c.ir(.disparoUnico)
        case "averia":
            c.ir(.averia)
        case "una-bola":
            c.ir(.disparoUnico)
        // Desde aquí, 2train del móvil simulado: los mensajes pasan por el mismo lector que los reales.
        case "conectado":
            movil(c)
        case "sin-conexion":
            movil(c); c.cambioDeAlcance(false)
        case "partido":
            movil(c); c.ir(.partido)
        case "partido-curso":
            movil(c)
            enviar(c, ["v": 1, "tipo": "estado", "estado": "en_marcha", "nombre": "Partido", "deporte": "padel",
                       "partido": ["punto": 7, "total": 10, "tu": 4, "maquina": 2, "porMarcar": 1]])
        case "real":
            movil(c)
            enviar(c, ["v": 1, "tipo": "estado", "estado": "sin_entreno",
                       "real": ["id": "pr-1", "deporte": "padel", "equipos": ["Xavi y Marc", "Rivales"],
                                "sets": [[6, 4]], "juegos": [3, 2], "puntos": ["40", "30"], "n": 57,
                                "saca": 0, "sacaNombre": "Xavi y Marc", "puntoOro": true]])
        case "real-propuesta":
            movil(c)
            enviar(c, ["v": 1, "tipo": "estado", "estado": "sin_entreno",
                       "real": ["id": "pr-1", "equipos": ["Xavi y Marc", "Rivales"], "juegos": [3, 2],
                                "puntos": ["40", "30"], "n": 57, "propuesta": 1]])
        case "vision":
            movil(c)
            enviar(c, ["v": 1, "tipo": "estado", "estado": "sin_entreno",
                       "vision": ["estado": "grabando", "jugadas": 3, "bateria": 78, "minutos": 153,
                                  "inicio": Int64(Date().timeIntervalSince1970 * 1000) - 754_000, "jugadaS": [15, 30, 60]]])
            c.ir(.vision)
        case "resumen":
            movil(c)
            enviar(c, ["v": 1, "tipo": "estado", "estado": "sin_entreno",
                       "resumen": ["id": "ses-1", "series": 3, "hechas": 2, "sinAcabar": 1, "bolas": 115,
                                   "minutos": 40, "hayProximo": true, "guardable": true, "aciertos": 71, "intentos": 115]])
        case "ajustes-reloj":
            c.ir(.ajustesReloj)
        case "permiso":
            c.ir(.ajustesReloj); c.ir(.permisoActividad)
        case "recuadro":
            movil(c)
            c.permitirActividad(true)
            enviar(c, ["v": 1, "tipo": "estado", "estado": "en_marcha", "nombre": "Bandejas", "deporte": "padel",
                       "bolaEnSerie": 3, "bolasPorSerie": 4, "repeticion": 2, "repeticiones": 3, "restanteS": 600,
                       "golpe": ["zona": "Media pista · revés", "efecto": "Slice", "velocidad": 5, "segundos": 3]])
            c.actualizarMedida(MedidaEnVivo(pulso: 132, kcal: 214, pasos: 2480, distanciaM: 1710))
        case "historial", "historial-detalle":
            movil(c)
            enviar(c, ["v": 1, "tipo": "estado", "estado": "sin_entreno",
                       "resumen": ["id": "ses-1", "series": 3, "hechas": 3, "sinAcabar": 0, "bolas": 132, "minutos": 45]])
            let fin = Int64(Date().timeIntervalSince1970 * 1000)
            c.registrarActividad(Actividad(id: "a-1", inicio: fin - 2_700_000, fin: fin, deporte: .padel, minutos: 45,
                                           pasos: 3820, distanciaM: 2634, kcal: 412, pulsoMedio: 124, pulsoMax: 168,
                                           sesionId: "ses-1"))
            c.registrarActividad(Actividad(id: "a-0", inicio: fin - 90_000_000, fin: fin - 86_400_000, deporte: .tenis,
                                           minutos: 60, pasos: 5210, distanciaM: 3900, kcal: 540, pulsoMedio: 131, pulsoMax: 175))
            c.cerrarResumen()
            c.ir(.historial)
            if args[i + 1] == "historial-detalle" { c.ir(.detalleHistorial(id: "ses-1")) }
        case "inicio-en":
            Idioma.forzar("en"); movil(c)
        case "encurso-en":
            Idioma.forzar("en")
            c.lanzar(demo.mias[0], minutos: nil)
            c.demo.avanzar(ms: 6_500)
        case "vision-guardando":
            movil(c)
            enviar(c, ["v": 1, "tipo": "catalogo", "ordenes": ["guardar_jugada", "vision_empezar", "vision_parar"]])
            enviar(c, ["v": 1, "tipo": "estado", "estado": "sin_entreno",
                       "vision": ["estado": "grabando", "jugadas": 5, "bateria": 64, "minutos": 98,
                                  "inicio": Int64(Date().timeIntervalSince1970 * 1000) - 1_254_000]])
            c.ir(.vision)
            c.guardarJugada()
            enviar(c, ["v": 1, "tipo": "confirmacion", "seq": 1, "orden": "guardar_jugada", "ok": true,
                       "jugada": ["segundos": 30, "pedidos": 30, "completo": true]])
        case "voz":
            movil(c)
            enviar(c, ["v": 1, "tipo": "estado", "estado": "en_marcha", "nombre": "Bandejas", "deporte": "padel",
                       "lado": "derecha", "jugador": "Marc", "bolaEnSerie": 2, "bolasPorSerie": 4, "repeticion": 1,
                       "repeticiones": 3, "restanteS": 840,
                       "golpe": ["zona": "Media pista · derecha", "efecto": "Slice", "velocidad": 5, "segundos": 3]])
            enviar(c, ["v": 1, "tipo": "voz", "n": 1, "texto": "Sube a la red", "vibra": "corta", "hablar": false])
        default:
            break
        }
    }

    /// Simula un 2train 0.7.0 conectado con el catálogo del contrato (o uno mínimo).
    private static func movil(_ c: ControlReloj) {
        c.cambioDeAlcance(true)
        enviar(c, ["v": 1, "tipo": "catalogo", "mias": [], "preparadas": [], "entreno": [],
                   "ordenes": ["lanzar", "lanzar_entreno", "pausar", "seguir", "parar", "siguiente", "ajustar_velocidad",
                               "ajustar_ritmo", "disparo_unico", "averia", "lanzar_partido", "marcar_punto",
                               "elegir_deporte", "elegir_lado", "real_punto", "real_deshacer", "real_terminar",
                               "real_propuesta", "vision_empezar", "vision_parar", "vision_jugada",
                               "vision_seguimiento", "resumen_guardar", "resumen_cerrar"],
                   "deporte": "padel", "lado": "derecha",
                   "partido": ["puntos": [5, 10, 15, 20], "pausaS": 15, "sinComprobar": true]])
        enviar(c, ["v": 1, "tipo": "maquina", "nombre": "Máquina 1", "conectada": true, "bloqueada": false, "bateria": 85])
    }

    private static func enviar(_ c: ControlReloj, _ j: [String: Any]) {
        if let d = try? JSONSerialization.data(withJSONObject: j) { c.recibir(d) }
    }
}
