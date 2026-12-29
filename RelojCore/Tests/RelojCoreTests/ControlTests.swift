import Foundation
import XCTest
@testable import RelojCore

final class ControlTests: XCTestCase {

    func movil(_ t: TransporteDePrueba, _ archivo: String) throws {
        t.alRecibir?(try ejemplo(archivo))
    }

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
        XCTAssertEqual(c.cola.count, 2, "Usa «Mi entreno» del móvil como cola de partida")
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
        try movil(t, "estado.json")
        XCTAssertEqual(c.pantalla, .enCurso)
        XCTAssertEqual(c.estado.origen, .movil)
    }

    // Parar: la máquina para al primer toque y después pregunta seguir o terminar.
    func testPararPausaAlPrimerToqueYPregunta() throws {
        let t = TransporteDePrueba()
        let c = ControlReloj(transporte: t)
        try movil(t, "catalogo.json")
        try movil(t, "estado.json")
        c.parar()
        XCTAssertEqual(t.enviados.last?.json["orden"] as? String, "pausar")
        XCTAssertEqual(c.pantalla, .confirmarParar)
        c.terminar()
        XCTAssertEqual(t.enviados.last?.json["orden"] as? String, "parar")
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
