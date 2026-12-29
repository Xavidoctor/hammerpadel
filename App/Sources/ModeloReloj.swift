import AVFoundation
import Foundation
import SwiftUI
import WatchKit
import RelojCore

/// Une el núcleo (RelojCore) con SwiftUI: publica cambios, mueve el modo demo, hace vibrar
/// y dice en voz alta las frases del entrenador.
@MainActor
final class ModeloReloj: ObservableObject {
    let control: ControlReloj
    private let enlace = EnlaceWatch()
    private var temporizador: Timer?
    private let voz = AVSpeechSynthesizer()

    init() {
        control = ControlReloj(transporte: enlace)
        control.alCambiar = { [weak self] in self?.objectWillChange.send() }
        control.alAvisar = { aviso in ModeloReloj.vibrar(aviso) }
        control.alHablar = { [weak self] f in self?.decir(f.texto) }
        control.alCallar = { [weak self] in self?.voz.stopSpeaking(at: .immediate) }
        enlace.alCambiarAlcance = { [weak self] si in
            guard let self else { return }
            self.control.cambioDeAlcance(si)
            if si { self.control.contarInfo(Self.info()) }
        }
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

    private func decir(_ texto: String) {
        let frase = AVSpeechUtterance(string: texto)
        frase.voice = AVSpeechSynthesisVoice(language: "es-ES")
        if voz.isSpeaking { voz.stopSpeaking(at: .immediate) }
        voz.speak(frase)
    }

    /// Lo que 2train necesita para decidir si el entrenador suena en el reloj.
    static func info() -> InfoReloj {
        let d = WKInterfaceDevice.current()
        d.isBatteryMonitoringEnabled = true
        let bateria = d.batteryLevel >= 0 ? Int((d.batteryLevel * 100).rounded()) : nil
        return InfoReloj(vozDisponible: AVSpeechSynthesisVoice(language: "es-ES") != nil,
                         motor: "com.apple.speech", volumen: Double(AVAudioSession.sharedInstance().outputVolume),
                         bateria: bateria)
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
        case .error: d.play(.failure)
        case let .voz(vibra):
            switch vibra {
            case "doble": d.play(.directionUp)
            case "larga": d.play(.notification)
            default: d.play(.click)
            }
        }
    }
}
