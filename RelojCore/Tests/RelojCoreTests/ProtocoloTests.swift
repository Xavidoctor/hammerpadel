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

    // Cada orden que manda el reloj es exactamente la del contrato.
    func testOrdenesIgualesQueElContrato() throws {
        let casos: [(String, Orden, Int)] = [
            ("orden-lanzar.json", .lanzar(serieId: "p-fondo-dr", minutos: 20), 1),
            ("orden-lanzar_entreno.json", .lanzarEntreno([EnCola(serieId: "p-fondo-dr", minutos: 20), EnCola(serieId: "r-41")]), 2),
            ("orden-pausar.json", .pausar, 3),
            ("orden-seguir.json", .seguir, 4),
            ("orden-parar.json", .parar, 5),
            ("orden-siguiente.json", .siguiente, 6),
            ("orden-ajustar_velocidad.json", .ajustarVelocidad(cambio: 1), 7),
            ("orden-ajustar_ritmo.json", .ajustarRitmo(cambioS: -0.5), 8),
            ("orden-disparo_unico.json", .disparoUnico(efecto: "Cortado", velocidad: 6), 9),
            ("orden-averia.json", .averia(mensaje: "No lanza bolas", gravedad: "alta"), 10),
        ]
        for (archivo, orden, seq) in casos {
            XCTAssertEqual(json(Protocolo.orden(orden, seq: seq)), json(try ejemplo(archivo)), archivo)
        }
    }

    // Todas las órdenes del contrato tienen su caso en el reloj (si 2train añade una, esta prueba avisa).
    func testNingunaOrdenDelContratoSinCubrir() throws {
        let archivos = try FileManager.default.contentsOfDirectory(atPath: contrato.appendingPathComponent("ejemplos").path)
        let claves = Set(archivos.filter { $0.hasPrefix("orden-") }.map { String($0.dropFirst(6).dropLast(5)) })
        let conocidas: Set<String> = ["lanzar", "lanzar_entreno", "pausar", "seguir", "parar", "siguiente",
                                      "ajustar_velocidad", "ajustar_ritmo", "disparo_unico", "averia"]
        XCTAssertEqual(claves.subtracting(conocidas), [], "Órdenes nuevas en el contrato que el reloj aún no manda")
    }

    func testLeeCatalogo() throws {
        guard case let .catalogo(c)? = Protocolo.leer(try ejemplo("catalogo.json")) else { return XCTFail() }
        XCTAssertEqual(c.mias.count, 1)
        XCTAssertEqual(c.mias[0].repeticiones, 2)
        XCTAssertEqual(c.mias[0].tipo, .mia)
        XCTAssertEqual(c.preparadas[0].nivel, .intermedio)
        XCTAssertEqual(c.preparadas[0].duraciones, [5, 10, 15, 20, 30, 45, 60])
        XCTAssertEqual(c.preparadas[0].golpes.count, 2)
        XCTAssertEqual(c.entreno, [EnCola(serieId: "p-fondo-dr", minutos: 20), EnCola(serieId: "r-41")])
    }

    func testLeeMaquina() throws {
        guard case let .maquina(m)? = Protocolo.leer(try ejemplo("maquina.json")) else { return XCTFail() }
        XCTAssertEqual(m, Maquina(nombre: "Hammer 3", conectada: true, bateria: 80, bloqueada: false))
    }

    func testLeeEstado() throws {
        guard case let .estado(e)? = Protocolo.leer(try ejemplo("estado.json")) else { return XCTFail() }
        XCTAssertEqual(e.estado, .enMarcha)
        XCTAssertEqual(e.bolaEnSerie, 4)
        XCTAssertEqual(e.serieEnCola, 1)
        XCTAssertEqual(e.seriesEnCola, 3)
        XCTAssertEqual(e.golpe?.x, 0.74)
        XCTAssertEqual(e.siguiente?.zona, "Fondo · revés")
        XCTAssertEqual(e.restanteS, 1105)
        XCTAssertEqual(e.origen, .movil)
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
        XCTAssertEqual(tipo, "resumen")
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
