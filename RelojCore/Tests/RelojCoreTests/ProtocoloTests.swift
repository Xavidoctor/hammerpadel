import Foundation
import XCTest
@testable import RelojCore

/// Carpeta del contrato común (los mismos ejemplos que deben pasar 2train y el reloj Wear OS).
let contrato = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    .deletingLastPathComponent().appendingPathComponent("contrato")

func ejemplo(_ nombre: String, carpeta: String = "ejemplos") throws -> Data {
    try Data(contentsOf: contrato.appendingPathComponent(carpeta).appendingPathComponent(nombre))
}

func json(_ d: Data) -> NSDictionary {
    (try? JSONSerialization.jsonObject(with: d)) as? NSDictionary ?? [:]
}

final class ProtocoloTests: XCTestCase {

    /// Las órdenes del contrato, con el valor que el reloj debe construir para cada una.
    static let ordenes: [(String, Orden, Int)] = [
        ("lanzar", .lanzar(serieId: "r-41", minutos: nil), 1),
        ("lanzar_entreno", .lanzarEntreno([EnCola(serieId: "p-fondo-dr~padel~intermedio", minutos: 20), EnCola(serieId: "r-41")]), 2),
        ("pausar", .pausar, 3),
        ("seguir", .seguir, 4),
        ("parar", .parar, 5),
        ("siguiente", .siguiente, 6),
        ("ajustar_velocidad", .ajustarVelocidad(cambio: 1), 7),
        ("ajustar_ritmo", .ajustarRitmo(cambioS: -0.5), 8),
        ("disparo_unico", .disparoUnico(efecto: "Topspin", velocidad: 5, deporte: .padel, x: 0.3, y: 0.8), 9),
        ("averia", .averia(mensaje: "La bola sale muy baja", gravedad: "media"), 10),
        ("lanzar_partido", .lanzarPartido(deporte: .padel, nivel: .intermedio, lado: .toda, puntos: 10), 11),
        ("marcar_punto", .marcarPunto(ganado: true), 12),
        ("elegir_deporte", .elegirDeporte(.tenis), 13),
        ("elegir_lado", .elegirLado(.derecha), 14),
        ("real_punto", .realPunto(equipo: 0, id: "p-7f3a", t: 1767024000000), 15),
        ("real_deshacer", .realDeshacer(n: 5), 16),
        ("real_terminar", .realTerminar, 17),
        ("real_propuesta", .realPropuesta(accion: "aceptar"), 18),
        ("vision_empezar", .visionEmpezar, 19),
        ("vision_parar", .visionParar, 20),
        ("vision_jugada", .visionJugada(id: "j-91c2", t: 1767024000000, segundos: 30), 21),
        ("vision_seguimiento", .visionSeguimiento, 22),
        ("resumen_guardar", .resumenGuardar(id: "ses-1767020000000", modo: "sustituir"), 23),
        ("resumen_cerrar", .resumenCerrar(id: "ses-1767020000000"), 24),
        ("actividad", .actividad(Actividad(id: "a-5d1e", inicio: 1767021600000, fin: 1767024000000, deporte: .padel,
                                           minutos: 40, pasos: 3820, distanciaM: 2634, kcal: 412, pulsoMedio: 124,
                                           pulsoMax: 168, sesionId: "ses-1767020000000")), 25),
        ("guardar_jugada", .guardarJugada(segundos: 30), 26),
    ]

    // Cada orden que manda el reloj es exactamente la del contrato.
    func testOrdenesIgualesQueElContrato() throws {
        for (clave, orden, seq) in Self.ordenes {
            XCTAssertEqual(orden.clave, clave)
            XCTAssertEqual(json(Protocolo.orden(orden, seq: seq)), json(try ejemplo("orden-\(clave).json")), clave)
        }
    }

    // Todas las órdenes del contrato tienen su caso en el reloj (si 2train añade una, esta prueba avisa).
    func testNingunaOrdenDelContratoSinCubrir() throws {
        let archivos = try FileManager.default.contentsOfDirectory(atPath: contrato.appendingPathComponent("ejemplos").path)
        let claves = Set(archivos.filter { $0.hasPrefix("orden-") }.map { String($0.dropFirst(6).dropLast(5)) })
        XCTAssertEqual(claves.subtracting(Self.ordenes.map(\.0)), [], "Órdenes nuevas en el contrato que el reloj aún no manda")
    }

    // Cada mensaje del móvil del contrato se entiende (ninguno cae en «desconocido»).
    func testTodosLosMensajesDelMovilSeEntienden() throws {
        let archivos = try FileManager.default.contentsOfDirectory(atPath: contrato.appendingPathComponent("ejemplos").path)
        let delReloj: Set<String> = ["hola.json", "info.json"]
        for a in archivos where a.hasSuffix(".json") && !a.hasPrefix("orden-") && !delReloj.contains(a) {
            let m = try XCTUnwrap(Protocolo.leer(try ejemplo(a)), a)
            if case let .desconocido(tipo, _) = m { XCTFail("\(a): tipo \(tipo) sin leer") }
        }
    }

    func testHolaVaVacio() throws {
        XCTAssertEqual(json(try ejemplo("hola.json"))["datos"] as? String, "")
        XCTAssertTrue(Protocolo.hola().isEmpty)
    }

    func testInfoIgualQueElContrato() throws {
        let i = InfoReloj(vozDisponible: true, motor: "com.samsung.SMT", volumen: 0.6, bateria: 72)
        XCTAssertEqual(json(Protocolo.info(i)), json(try ejemplo("info.json")))
    }

    func testLeeCatalogo() throws {
        guard case let .catalogo(c)? = Protocolo.leer(try ejemplo("catalogo.json")) else { return XCTFail() }
        XCTAssertEqual(c.mias.count, 1)
        XCTAssertEqual(c.mias[0].id, "r-41")
        XCTAssertEqual(c.mias[0].repeticiones, 3)
        XCTAssertEqual(c.mias[0].tipo, .mia)
        XCTAssertEqual(c.mias[0].golpes.first?.efecto, "Slice")
        XCTAssertEqual(c.preparadas.count, 78)
        XCTAssertEqual(c.preparadas[0].id, "p-fondo-alterno~padel~iniciacion")
        XCTAssertEqual(c.preparadas[0].nivel, .iniciacion)
        XCTAssertEqual(c.preparadas[0].categoria, "Fondo de pista")
        XCTAssertEqual(c.preparadas[0].duraciones, [5, 10, 15, 20, 30, 45, 60])
        XCTAssertEqual(c.preparadas[0].golpes.count, 4)
        XCTAssertEqual(c.entreno, [])
        XCTAssertEqual(c.ordenes?.count, 25)
        XCTAssertTrue(c.admite("lanzar_partido"))
        XCTAssertFalse(c.admite("orden_que_no_existe"))
        XCTAssertEqual(c.deporte, .padel)
        XCTAssertEqual(c.lado, .toda)
        XCTAssertEqual(c.partido, OpcionesPartido(puntos: [5, 10, 15, 20], pausaS: 15, sinComprobar: true))
    }

    func testCatalogoAntiguoSinOrdenesLoAdmiteTodo() {
        XCTAssertTrue(Catalogo().admite("vision_empezar"))
    }

    func testLeeMaquina() throws {
        guard case let .maquina(m)? = Protocolo.leer(try ejemplo("maquina.json")) else { return XCTFail() }
        XCTAssertEqual(m, Maquina(nombre: "Máquina 1", conectada: true, bateria: 85, bloqueada: false))
    }

    func testLeeEstado() throws {
        guard case let .estado(e)? = Protocolo.leer(try ejemplo("estado.json")) else { return XCTFail() }
        XCTAssertEqual(e.estado, .sinEntreno)
        XCTAssertEqual(e.origen, .movil)
        XCTAssertNil(e.resumen)
        XCTAssertNil(e.real)
        XCTAssertEqual(e.lado, .toda)
    }

    func testLeeResumen() throws {
        guard case let .estado(e)? = Protocolo.leer(try ejemplo("estado-con-resumen.json")) else { return XCTFail() }
        let r = try XCTUnwrap(e.resumen)
        XCTAssertEqual(r.id, "ses-1767020000000")
        XCTAssertEqual([r.series, r.hechas, r.sinAcabar, r.bolas, r.minutos], [3, 2, 1, 115, 40])
        XCTAssertFalse(r.hayProximo)
        XCTAssertTrue(r.guardable)
        XCTAssertNil(r.aciertos)
    }

    func testLeeConfirmaciones() throws {
        guard case let .confirmacion(ok)? = Protocolo.leer(try ejemplo("confirmacion-ok.json")) else { return XCTFail() }
        XCTAssertEqual(ok, Confirmacion(seq: 3, orden: "pausar", ok: true, motivo: nil, mensaje: ""))
        guard case let .confirmacion(no)? = Protocolo.leer(try ejemplo("confirmacion-sin-grabar.json")) else { return XCTFail() }
        XCTAssertFalse(no.ok)
        XCTAssertEqual(no.seq, 21)
        XCTAssertEqual(no.motivo, "sin_grabar")
        XCTAssertTrue(no.mensaje.hasPrefix("Vision solo sigue la pelota"))
    }

    func testLeeConfirmacionDeJugada() throws {
        guard case let .confirmacion(c)? = Protocolo.leer(try ejemplo("confirmacion-jugada.json")) else { return XCTFail() }
        XCTAssertEqual(c.jugada, JugadaGuardada(segundos: 8.4, pedidos: 30, completo: false))
        XCTAssertEqual(c.orden, "guardar_jugada")
    }

    func testVozConIdiomaDelEntrenador() throws {
        let j = #"{"v":1,"tipo":"voz","n":3,"texto":"Go to the net","idioma":"en-GB"}"#
        guard case let .voz(v)? = Protocolo.leer(Data(j.utf8)) else { return XCTFail() }
        XCTAssertEqual(v.idioma, "en-GB")
        XCTAssertTrue(v.hablar)
    }

    func testLeeEnlaceYVoz() throws {
        guard case let .enlace(cerrada)? = Protocolo.leer(try ejemplo("enlace.json")) else { return XCTFail() }
        XCTAssertTrue(cerrada)
        guard case let .voz(v)? = Protocolo.leer(try ejemplo("voz.json")) else { return XCTFail() }
        XCTAssertEqual(v, FraseVoz(n: 12, texto: "Bien, más pronto la pala", vibra: "corta", hablar: true))
        guard case .vozParar? = Protocolo.leer(try ejemplo("voz-parar.json")) else { return XCTFail() }
    }

    // Partido, partido real y Vision, con los nombres de campo que usa 2train 0.7.0.
    func testLeePartidoRealYVision() throws {
        let j = """
        {"v":1,"tipo":"estado","estado":"en_marcha","lado":"reves","jugador":"Marc","sinPasillos":true,
         "espera":{"tipo":"turno","segundos":8},
         "partido":{"punto":4,"total":10,"tu":2,"maquina":1,"porMarcar":1,"retenida":"vision"},
         "real":{"id":"pr-1","deporte":"padel","equipos":["Xavi y Marc","Rivales"],"sets":[[6,4]],"juegos":[2,3],
                 "puntos":["40","AD"],"n":57,"tieBreak":"normal","saca":1,"sacaNombre":"Rivales","puntoOro":true,"propuesta":0},
         "vision":{"estado":"grabando","jugadas":3,"inicio":1767024000000,"bateria":78,"minutos":153,"jugadaS":[15,30,60]}}
        """
        guard case let .estado(e)? = Protocolo.leer(Data(j.utf8)) else { return XCTFail() }
        XCTAssertEqual(e.lado, .reves)
        XCTAssertEqual(e.jugador, "Marc")
        XCTAssertTrue(e.sinPasillos)
        XCTAssertEqual(e.espera?.texto, "Cambio de jugador")
        XCTAssertEqual(e.partido?.punto, 4)
        XCTAssertEqual(e.partido?.retenida, "vision")
        XCTAssertEqual(e.real?.puntos, ["40", "AD"])
        XCTAssertEqual(e.real?.sets, [[6, 4]])
        XCTAssertEqual(e.real?.nombre(1), "Rivales")
        XCTAssertEqual(e.real?.propuesta, 0)
        XCTAssertNil(e.real?.ganador)
        XCTAssertTrue(e.vision?.grabando ?? false)
        XCTAssertEqual(e.vision?.inicio, 1767024000000)
        XCTAssertEqual(e.vision?.jugadaS, [15, 30, 60])
        XCTAssertTrue(e.vision?.enPantalla ?? false)
    }

    // Lo que 2train añada después no rompe el reloj: se leen los campos conocidos y el resto se guarda.
    func testToleraVersionNuevaYCamposDesconocidos() throws {
        guard case let .estado(e)? = Protocolo.leer(try ejemplo("estado-v2-con-campos-nuevos.json", carpeta: "futuro"))
        else { return XCTFail() }
        XCTAssertEqual(e.estado, .enMarcha)
        XCTAssertEqual(e.deporte, .tenis)
        XCTAssertEqual(e.golpe?.crudo["tipoGolpe"] as? String, "volea")
    }

    func testTipoDesconocidoNoFalla() throws {
        guard case let .desconocido(tipo, _)? = Protocolo.leer(try ejemplo("tipo-desconocido.json", carpeta: "futuro"))
        else { return XCTFail() }
        XCTAssertEqual(tipo, "ranking_club")
    }

    func testEstadoDesconocidoEsSinEntreno() throws {
        guard case let .estado(e)? = Protocolo.leer(try ejemplo("estado-desconocido.json", carpeta: "futuro"))
        else { return XCTFail() }
        XCTAssertEqual(e.estado, .sinEntreno)
    }

    func testNoEsJSON() {
        XCTAssertNil(Protocolo.leer(Data("hola".utf8)))
    }

    func testBotePorNombreDeZona() {
        XCTAssertEqual(Golpe(zona: "Esquina · revés", efecto: "", velocidad: 1, segundos: 1).bote().x, 0.1)
        XCTAssertEqual(Golpe(zona: "Red · derecha", efecto: "", velocidad: 1, segundos: 1).bote().y, 0.2)
        let conPunto = Golpe(zona: "Red", efecto: "", velocidad: 1, segundos: 1, x: 1.4, y: 0.3)
        XCTAssertEqual(conPunto.bote().x, 1)
    }

    func testSobreDeWatchConnectivity() throws {
        let datos = Protocolo.orden(.pausar, seq: 3)
        let sobre = Sobre.empaquetar(ruta: Protocolo.rutaOrden, datos: datos)
        let abierto = try XCTUnwrap(Sobre.desempaquetar(sobre))
        XCTAssertEqual(abierto.ruta, Protocolo.rutaOrden)
        XCTAssertEqual(json(abierto.datos), json(datos))
        // También vale si 2train manda el JSON ya abierto en el diccionario.
        let directo = try XCTUnwrap(Sobre.desempaquetar(["ruta": Protocolo.rutaMaquina, "tipo": "maquina", "conectada": true]))
        guard case let .maquina(m)? = Protocolo.leer(directo.datos) else { return XCTFail() }
        XCTAssertTrue(m.conectada)
    }
}
