import Foundation
import XCTest
@testable import RelojCore

final class ControlTests: XCTestCase {

    func movil(_ t: TransporteDePrueba, _ archivo: String) throws {
        t.alRecibir?(try ejemplo(archivo))
    }

    /// Un entreno en marcha mandado por 2train.
    static let enMarcha: [String: Any] = [
        "v": 1, "tipo": "estado", "estado": "en_marcha", "nombre": "Bandejas", "deporte": "padel",
        "bolaEnSerie": 1, "bolasPorSerie": 1, "repeticion": 1, "repeticiones": 3,
        "golpe": ["zona": "Media pista · revés", "efecto": "Slice", "velocidad": 5, "segundos": 3],
    ]

    func testSinMovilVaEnDemo() {
        let c = ControlReloj(transporte: TransporteDePrueba(hayMovil: false))
        XCTAssertFalse(c.conMovil)
        XCTAssertEqual(c.catalogo, CatalogoDemo.catalogo)
        let serie = c.catalogo.preparadas[0]
        c.lanzar(serie, minutos: c.minutos(de: serie))
        XCTAssertEqual(c.estado.estado, .enMarcha)
        XCTAssertEqual(c.estado.origen, .demo)
        XCTAssertEqual(c.pantalla, .enCurso)
    }

    func testMinutosPorDefecto15() {
        let c = ControlReloj(transporte: nil)
        let s = c.catalogo.preparadas[0]
        XCTAssertEqual(c.minutos(de: s), 15)
        c.elegirMinutos(s, 30)
        XCTAssertEqual(c.minutos(de: s), 30)
        XCTAssertNil(c.minutos(de: c.catalogo.mias[0]))
    }

    func testConMovilMandaOrdenesConSeqCreciente() throws {
        let t = TransporteDePrueba()
        let c = ControlReloj(transporte: t)
        c.saludar()
        XCTAssertEqual(t.enviados.first?.ruta, Protocolo.rutaHola)
        try movil(t, "catalogo.json")
        XCTAssertTrue(c.conMovil)
        XCTAssertEqual(c.cola.count, 0, "El «Mi entreno» del ejemplo viene vacío")
        c.anadirACola(c.catalogo.mias[0], minutos: nil)
        c.lanzar(c.catalogo.preparadas[0], minutos: 20)
        c.lanzarEntreno()
        let ordenes = t.enviados.filter { $0.ruta == Protocolo.rutaOrden }
        XCTAssertEqual(ordenes.map { $0.json["orden"] as? String }, ["lanzar", "lanzar_entreno"])
        XCTAssertEqual(ordenes.map { $0.json["seq"] as? Int }, [1, 2])
        XCTAssertEqual(c.estado.estado, .sinEntreno, "Con móvil, el reloj no simula nada")
    }

    func testEntrenoLanzadoDesdeElMovilAbreLaPantalla() throws {
        let t = TransporteDePrueba()
        let c = ControlReloj(transporte: t)
        try movil(t, "catalogo.json")
        t.recibir(Self.enMarcha)
        XCTAssertEqual(c.pantalla, .enCurso)
        XCTAssertEqual(c.estado.origen, .movil)
    }

    // Parar: la máquina para al primer toque y después pregunta seguir o terminar.
    func testPararPausaAlPrimerToqueYPregunta() throws {
        let t = TransporteDePrueba()
        let c = ControlReloj(transporte: t)
        try movil(t, "catalogo.json")
        t.recibir(Self.enMarcha)
        c.parar()
        XCTAssertEqual(t.enviados.last?.json["orden"] as? String, "pausar")
        XCTAssertEqual(c.pantalla, .confirmarParar)
        c.terminar()
        XCTAssertEqual(t.enviados.last?.json["orden"] as? String, "parar")
    }

    // Lo que no anuncia el 2train del móvil no se ofrece; en demo, solo lo que el demo sabe hacer.
    func testFuncionesSegunLoQueAnuncia2train() throws {
        let t = TransporteDePrueba()
        let c = ControlReloj(transporte: t)
        XCTAssertFalse(c.admite("vision_empezar"))
        XCTAssertTrue(c.admite("disparo_unico"))
        try movil(t, "catalogo.json")
        XCTAssertTrue(c.admite("vision_empezar"))
        t.recibir(["v": 1, "tipo": "catalogo", "ordenes": ["lanzar", "pausar"]])
        XCTAssertFalse(c.admite("lanzar_partido"))
        XCTAssertTrue(c.admite("pausar"))
    }

    func testEstadoDeLaConexion() throws {
        let t = TransporteDePrueba(hayMovil: false)
        let c = ControlReloj(transporte: t)
        XCTAssertEqual(c.conexion, .buscando)
        t.hayMovil = true
        try movil(t, "catalogo.json")
        XCTAssertEqual(c.conexion, .conectado)
        try movil(t, "enlace.json")
        XCTAssertEqual(c.conexion, .appCerrada)
        try movil(t, "estado.json")
        XCTAssertEqual(c.conexion, .conectado)
        t.hayMovil = false
        XCTAssertEqual(c.conexion, .sinConexion)
        c.entrarEnDemo()
        XCTAssertEqual(c.conexion, .demo)
        XCTAssertFalse(c.conMovil)
    }

    func testVuelveElMovilYSaluda() {
        let t = TransporteDePrueba(hayMovil: false)
        let c = ControlReloj(transporte: t)
        t.hayMovil = true
        XCTAssertEqual(t.enviados.last?.ruta, Protocolo.rutaHola)
        withExtendedLifetime(c) {}
    }

    func testElegirDeporteYLadoSeMandanAlMovil() throws {
        let t = TransporteDePrueba()
        let c = ControlReloj(transporte: t)
        try movil(t, "catalogo.json")
        c.ir(.elegirLado)
        c.elegirLado(.derecha)
        c.elegirDeporte(.tenis)
        XCTAssertEqual(t.enviados.suffix(2).map { $0.json["orden"] as? String }, ["elegir_lado", "elegir_deporte"])
        XCTAssertEqual(t.enviados.last?.json["deporte"] as? String, "tenis")
        XCTAssertEqual(c.pantalla, .inicio)
    }

    // Una orden que 2train no pudo hacer se explica en el reloj.
    func testConfirmacionFallidaDejaNota() throws {
        let t = TransporteDePrueba()
        var avisos: [Aviso] = []
        let c = ControlReloj(transporte: t)
        c.alAvisar = { avisos.append($0) }
        try movil(t, "catalogo.json")
        try movil(t, "confirmacion-sin-grabar.json")
        XCTAssertEqual(c.nota, "Vision solo sigue la pelota: no hay vídeo que guardar.")
        XCTAssertEqual(avisos, [.error])
        try movil(t, "confirmacion-ok.json")
        XCTAssertNil(c.nota)
    }

    func testFraseDelEntrenador() throws {
        let t = TransporteDePrueba()
        var dichas: [String] = []
        var avisos: [Aviso] = []
        let c = ControlReloj(transporte: t)
        c.alHablar = { dichas.append($0.texto) }
        c.alAvisar = { avisos.append($0) }
        try movil(t, "voz.json")
        XCTAssertEqual(dichas, ["Bien, más pronto la pala"])
        XCTAssertEqual(avisos, [.voz(vibra: "corta")])
        XCTAssertEqual(c.frase?.n, 12)
        try movil(t, "voz-parar.json")
        XCTAssertNil(c.frase)
    }

    // Partido real: un punto sin conexión se guarda y se reenvía (con el mismo id) al volver el móvil.
    func testPuntoRealSinConexionSeReenvia() throws {
        let t = TransporteDePrueba()
        let c = ControlReloj(transporte: t)
        c.usarReloj { 1767024000000 }
        try movil(t, "catalogo.json")
        t.recibir(["v": 1, "tipo": "estado", "estado": "sin_entreno",
                   "real": ["id": "pr-1", "equipos": ["Nosotros", "Ellos"], "n": 4]])
        XCTAssertEqual(c.pantalla, .partidoReal, "El marcador se abre solo")
        t.hayMovil = false
        c.realPunto(1)
        XCTAssertEqual(c.realPorEnviar.count, 1)
        t.hayMovil = true
        XCTAssertEqual(c.realPorEnviar.count, 0)
        let punto = try XCTUnwrap(t.enviados.last { $0.json["orden"] as? String == "real_punto" })
        XCTAssertEqual(punto.json["equipo"] as? Int, 1)
        XCTAssertEqual(punto.json["id"] as? String, "p-" + String(Int64(1767024000000), radix: 16))
        c.realDeshacer()
        XCTAssertEqual(t.enviados.last?.json["n"] as? Int, 4)
    }

    func testResumenSeAbreYSeGuarda() throws {
        let t = TransporteDePrueba()
        let c = ControlReloj(transporte: t)
        try movil(t, "catalogo.json")
        try movil(t, "estado-con-resumen.json")
        XCTAssertEqual(c.pantalla, .resumen)
        c.guardarResumen()
        XCTAssertEqual(t.enviados.last?.json["orden"] as? String, "resumen_guardar")
        XCTAssertEqual(t.enviados.last?.json["modo"] as? String, "sustituir")
        XCTAssertEqual(c.pantalla, .resumenGuardado(juntado: false))
        try movil(t, "estado-con-resumen.json")
        XCTAssertEqual(c.pantalla, .resumenGuardado(juntado: false), "El mismo resumen no se abre dos veces")
    }

    func testVisionGuardaJugadaConLosSegundosElegidos() throws {
        let t = TransporteDePrueba()
        let c = ControlReloj(transporte: t)
        c.usarReloj { 1767024000000 }
        try movil(t, "catalogo.json")
        t.recibir(["v": 1, "tipo": "estado", "estado": "sin_entreno",
                   "vision": ["estado": "grabando", "jugadaS": [15, 30, 60]]])
        c.otrosSegundos()
        c.guardarJugada()
        XCTAssertEqual(t.enviados.last?.json["orden"] as? String, "vision_jugada")
        XCTAssertEqual(t.enviados.last?.json["segundos"] as? Int, 60)
    }

    // Vision dentro de 2train: «guardar_jugada» se repite con el mismo número hasta la respuesta.
    func testGuardarJugadaSeRepiteConElMismoNumero() throws {
        let t = TransporteDePrueba()
        var ahora: Int64 = 1_000_000
        let c = ControlReloj(transporte: t)
        c.usarReloj { ahora }
        try movil(t, "catalogo.json")
        t.recibir(["v": 1, "tipo": "catalogo", "ordenes": ["guardar_jugada", "vision_empezar"]])
        c.guardarJugada()
        XCTAssertTrue(c.guardandoJugada)
        ahora += 3_000; c.latido()
        let jugadas = t.enviados.filter { $0.json["orden"] as? String == "guardar_jugada" }
        XCTAssertEqual(jugadas.count, 2)
        XCTAssertEqual(Set(jugadas.map { $0.json["seq"] as? Int }).count, 1, "Mismo número: el móvil la guarda una vez")
        XCTAssertEqual(jugadas.last?.json["segundos"] as? Int, 30)
        let seq = try XCTUnwrap(jugadas.last?.json["seq"] as? Int)
        t.recibir(["v": 1, "tipo": "confirmacion", "seq": seq, "orden": "guardar_jugada", "ok": true,
                   "jugada": ["segundos": 30, "pedidos": 30, "completo": true]])
        XCTAssertFalse(c.guardandoJugada)
        XCTAssertEqual(c.nota, "Jugada guardada · 30 s")
        XCTAssertFalse(c.notaEsError)
    }

    func testGuardarJugadaSinRespuestaSeRindeA24s() throws {
        let t = TransporteDePrueba()
        var ahora: Int64 = 0
        let c = ControlReloj(transporte: t)
        c.usarReloj { ahora }
        t.recibir(["v": 1, "tipo": "catalogo", "ordenes": ["guardar_jugada"]])
        c.guardarJugada()
        for _ in 0..<100 { ahora += 250; c.latido() }
        XCTAssertFalse(c.guardandoJugada)
        XCTAssertTrue(c.notaEsError)
        XCTAssertLessThanOrEqual(t.enviados.filter { $0.json["orden"] as? String == "guardar_jugada" }.count, 9)
    }

    // Sin permiso no se mide nada; con permiso se mide el entreno y la actividad va a 2train con la sesión.
    func testActividadDelEntreno() throws {
        let t = TransporteDePrueba()
        let almacen = AlmacenEnMemoria()
        var empezadas: [Deporte] = []
        var sesiones: [String?] = []
        let c = ControlReloj(transporte: t, almacen: almacen)
        c.alEmpezarMedicion = { empezadas.append($0) }
        c.alTerminarMedicion = { sesiones.append($0) }
        try movil(t, "catalogo.json")
        t.recibir(Self.enMarcha)
        XCTAssertEqual(empezadas, [], "Apagado por defecto")
        t.recibir(["v": 1, "tipo": "estado", "estado": "sin_entreno"])
        c.permitirActividad(true)
        t.recibir(Self.enMarcha)
        XCTAssertEqual(empezadas, [.padel])
        XCTAssertTrue(c.midiendo)
        try movil(t, "estado-con-resumen.json")
        XCTAssertEqual(sesiones, ["ses-1767020000000"])
        XCTAssertFalse(c.midiendo)
        let a = Actividad(id: "a-1", inicio: 1, fin: 2, deporte: .padel, minutos: 40, pasos: 3820, pulsoMedio: 124,
                          sesionId: "ses-1767020000000")
        c.registrarActividad(a)
        XCTAssertEqual(t.enviados.last?.json["orden"] as? String, "actividad")
        XCTAssertEqual(c.actividadPorEnviar, [])
        XCTAssertEqual(c.historial.count, 1, "Resumen y actividad en la misma línea")
        XCTAssertEqual(c.historial[0].resumen?.hechas, 2)
        XCTAssertEqual(c.historial[0].actividad?.pasos, 3820)
        // Se conserva al reabrir la app.
        let otra = ControlReloj(transporte: nil, almacen: almacen)
        XCTAssertTrue(otra.medirActividad)
        XCTAssertEqual(otra.historial, c.historial)
    }

    func testActividadSinMovilEsperaYSeMandaAlVolver() throws {
        let t = TransporteDePrueba()
        let c = ControlReloj(transporte: t, almacen: AlmacenEnMemoria())
        try movil(t, "catalogo.json")
        t.hayMovil = false
        c.registrarActividad(Actividad(id: "a-2", inicio: 1, fin: 2, deporte: .tenis, minutos: 10))
        XCTAssertEqual(c.actividadPorEnviar.count, 1)
        t.hayMovil = true
        XCTAssertEqual(c.actividadPorEnviar.count, 0)
        XCTAssertEqual(t.enviados.filter { $0.json["orden"] as? String == "actividad" }.count, 1)
    }

    func testActividadSeCierraTras20MinutosSinEntreno() throws {
        let t = TransporteDePrueba()
        var ahora: Int64 = 0
        var cerradas = 0
        let c = ControlReloj(transporte: t)
        c.usarReloj { ahora }
        c.alTerminarMedicion = { _ in cerradas += 1 }
        try movil(t, "catalogo.json")
        c.permitirActividad(true)
        t.recibir(Self.enMarcha)
        t.recibir(["v": 1, "tipo": "estado", "estado": "sin_entreno"])
        c.latido()
        ahora += 19 * 60_000; c.latido()
        XCTAssertEqual(cerradas, 0)
        ahora += 60_000; c.latido()
        XCTAssertEqual(cerradas, 1)
    }

    func testHistorialGuardaDiezComoMucho() {
        var h: [EntradaHistorial] = []
        for i in 0..<15 { h = ReglasActividad.apuntar(h, EntradaHistorial(id: "s\(i)", fecha: Int64(i))) }
        XCTAssertEqual(h.count, 10)
        XCTAssertEqual(h.first?.id, "s14")
    }

    func testPararEnDemo() {
        var avisos: [Aviso] = []
        let c = ControlReloj(transporte: nil)
        c.alAvisar = { avisos.append($0) }
        c.lanzar(c.catalogo.mias[1], minutos: nil)
        c.parar()
        XCTAssertEqual(c.estado.estado, .enPausa)
        c.seguirTrasParar()
        XCTAssertEqual(c.estado.estado, .enMarcha)
        c.parar()
        c.terminar()
        XCTAssertEqual(c.estado.estado, .terminado)
        XCTAssertEqual(c.pantalla, .fin)
        XCTAssertEqual(avisos, [.pausa, .sigue, .pausa, .fin])
    }

    func testMaquinaBloqueadaLlegaDelMovil() throws {
        let t = TransporteDePrueba()
        let c = ControlReloj(transporte: t)
        t.recibir(["v": 1, "tipo": "maquina", "nombre": "Hammer 1", "conectada": true, "bloqueada": true])
        XCTAssertTrue(c.maquina.bloqueada)
    }

    func testMensajeDesconocidoNoCambiaNada() throws {
        let t = TransporteDePrueba()
        let c = ControlReloj(transporte: t)
        t.alRecibir?(try ejemplo("tipo-desconocido.json", carpeta: "futuro"))
        XCTAssertFalse(c.conMovil)
        XCTAssertEqual(c.pantalla, .inicio)
    }

    func testColaMiEntreno() {
        let c = ControlReloj(transporte: nil)
        let a = c.catalogo.preparadas[0], b = c.catalogo.mias[0]
        c.anadirACola(a, minutos: 5)
        c.anadirACola(b, minutos: nil)
        c.subirEnCola(1)
        XCTAssertEqual(c.cola.map(\.serieId), [b.id, a.id])
        c.lanzarEntreno()
        XCTAssertEqual(c.estado.seriesEnCola, 2)
        c.quitarDeCola(0)
        XCTAssertEqual(c.cola.count, 1)
    }

    func testVolverConGesto() {
        let c = ControlReloj(transporte: nil)
        XCTAssertFalse(c.volverConGesto())
        c.ir(.entrenar)
        XCTAssertTrue(c.volverConGesto())
        XCTAssertEqual(c.pantalla, .inicio)
    }

    func testAveriaEnDemoNoSeEnvia() {
        let t = TransporteDePrueba(hayMovil: false)
        let c = ControlReloj(transporte: t)
        c.avisarAveria(mensaje: "No lanza bolas", gravedad: "alta")
        XCTAssertEqual(c.pantalla, .averiaEnviada(alMovil: false))
    }
}

final class SesionDemoTests: XCTestCase {
    let serie = Serie(id: "s", tipo: .mia, nombre: "Prueba", deporte: .padel,
                      golpes: [Golpe(zona: "Fondo · derecha", efecto: "Plano", velocidad: 4, segundos: 2),
                               Golpe(zona: "Fondo · revés", efecto: "Plano", velocidad: 4, segundos: 2)],
                      repeticiones: 2)

    func testRecorreBolasYRepeticionesYTermina() {
        let d = SesionDemo()
        d.lanzar(serie, minutos: nil)
        XCTAssertEqual(d.estado.bolaEnSerie, 1)
        XCTAssertEqual(d.estado.restanteS, 8)
        d.avanzar(ms: 2000)
        XCTAssertEqual(d.estado.bolaEnSerie, 2)
        d.avanzar(ms: 2000)
        XCTAssertEqual(d.estado.repeticion, 2)
        XCTAssertEqual(d.estado.bolasLanzadas, 3)
        d.avanzar(ms: 5000)
        XCTAssertEqual(d.estado.estado, .terminado)
        XCTAssertEqual(d.estado.bolasLanzadas, 4)
        XCTAssertEqual(d.estado.restanteS, 0)
    }

    func testMinutosDecidenRepeticiones() {
        let d = SesionDemo()
        d.lanzar(serie, minutos: 1) // 60 s / 4 s por repetición
        XCTAssertEqual(d.estado.repeticiones, 15)
    }

    func testAjustesConLimites() {
        let d = SesionDemo()
        d.lanzar(serie, minutos: nil)
        for _ in 0..<20 { d.ejecutar(.ajustarVelocidad(cambio: 1)) }
        XCTAssertEqual(d.estado.golpe?.velocidad, 10)
        for _ in 0..<20 { d.ejecutar(.ajustarRitmo(cambioS: -0.5)) }
        XCTAssertEqual(d.estado.golpe?.segundos, 1.5)
    }

    func testEnPausaNoAvanza() {
        let d = SesionDemo()
        d.lanzar(serie, minutos: nil)
        d.ejecutar(.pausar)
        d.avanzar(ms: 10_000)
        XCTAssertEqual(d.estado.bolaEnSerie, 1)
        XCTAssertEqual(d.estado.estado, .enPausa)
    }

    func testSiguientePasaDeSerieEnLaCola() {
        let d = SesionDemo()
        d.lanzarEntreno([(serie, nil), (serie, nil)])
        d.ejecutar(.siguiente)
        d.ejecutar(.siguiente)
        XCTAssertEqual(d.estado.serieEnCola, 2)
    }
}

final class NavegacionTests: XCTestCase {
    func testAtrasDelSistemaEnLaPreguntaDePararEsSeguir() {
        let c = ControlReloj(transporte: nil)
        c.lanzar(c.catalogo.mias[1], minutos: nil)
        c.parar()
        XCTAssertEqual(c.estado.estado, .enPausa)
        c.caminoDelSistema([.enCurso])
        XCTAssertEqual(c.estado.estado, .enMarcha)
        XCTAssertEqual(c.pantalla, .enCurso)
    }

    func testAtrasDelSistemaEnElResumenCierra() {
        let c = ControlReloj(transporte: nil)
        c.lanzar(c.catalogo.mias[1], minutos: nil)
        c.ordenar(.parar)
        XCTAssertEqual(c.pantalla, .fin)
        c.caminoDelSistema([])
        XCTAssertEqual(c.pila, [.inicio])
        XCTAssertEqual(c.estado.estado, .sinEntreno)
    }
}
