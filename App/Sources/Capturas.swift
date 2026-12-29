import Foundation
import RelojCore

/// Abre la app directamente en una pantalla para hacer capturas en el simulador:
/// `xcrun simctl launch booted com.hammertechsports.reloj.watch -captura encurso`.
/// Sin ese argumento no hace nada.
enum Capturas {
    static func preparar(_ c: ControlReloj) {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-captura"), i + 1 < args.count else { return }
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
        default:
            break
        }
    }
}
