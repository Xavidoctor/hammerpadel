import Foundation
import SwiftUI
import WatchKit
import RelojCore

/// Une el núcleo (RelojCore) con SwiftUI: publica cambios, mueve el modo demo y hace vibrar.
@MainActor
final class ModeloReloj: ObservableObject {
    let control: ControlReloj
    private let enlace = EnlaceWatch()
    private var temporizador: Timer?

    init() {
        control = ControlReloj(transporte: enlace)
        control.alCambiar = { [weak self] in self?.objectWillChange.send() }
        control.alAvisar = { aviso in ModeloReloj.vibrar(aviso) }
        enlace.activar()
        control.saludar()
        temporizador = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.control.demo.avanzar(ms: 250) }
        }
        Capturas.preparar(control)
    }

    var camino: Binding<[Pantalla]> {
        Binding(
            get: { Array(self.control.pila.dropFirst()) },
            set: { self.control.caminoDelSistema($0) }
        )
    }

    /// Corta al pausar o seguir, doble al cambiar de repetición o de serie, larga al terminar.
    static func vibrar(_ aviso: Aviso) {
        let d = WKInterfaceDevice.current()
        switch aviso {
        case .pausa: d.play(.stop)
        case .sigue: d.play(.start)
        case .otraRepeticion: d.play(.click)
        case .otraSerie: d.play(.directionUp)
        case .fin: d.play(.success)
        case .disparo: d.play(.click)
        }
    }
}
