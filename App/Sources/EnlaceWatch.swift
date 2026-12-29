import Foundation
import WatchConnectivity
import RelojCore

/// Transporte con la app 2TRAIN del iPhone por WatchConnectivity.
/// Los mensajes van en el sobre de RelojCore: { "ruta", "json" }, con el mismo JSON que en Wear OS.
/// Mientras 2TRAIN para iPhone no exista, no llega nada y el reloj va en modo demo.
final class EnlaceWatch: NSObject, Transporte, WCSessionDelegate {
    var alRecibir: ((Data) -> Void)?
    var alCambiarAlcance: ((Bool) -> Void)?
    var alcanzable: Bool {
        WCSession.isSupported() && WCSession.default.activationState == .activated && WCSession.default.isReachable
    }

    func activar() {
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    /// Las órdenes solo salen si el iPhone está al alcance: una orden vieja (por ejemplo «seguir»)
    /// nunca debe llegar tarde a la máquina, así que no se dejan en cola.
    func enviar(ruta: String, datos: Data, alTerminar: @escaping (Bool) -> Void) {
        guard WCSession.isSupported(), WCSession.default.activationState == .activated,
              WCSession.default.isReachable else { return alTerminar(false) }
        WCSession.default.sendMessage(Sobre.empaquetar(ruta: ruta, datos: datos),
                                      replyHandler: { _ in alTerminar(true) },
                                      errorHandler: { _ in alTerminar(false) })
    }

    private func entregar(_ d: [String: Any]) {
        guard let abierto = Sobre.desempaquetar(d) else { return }
        DispatchQueue.main.async { self.alRecibir?(abierto.datos) }
    }

    // MARK: WCSessionDelegate

    func session(_ s: WCSession, activationDidCompleteWith estado: WCSessionActivationState, error: Error?) {
        if !s.receivedApplicationContext.isEmpty { entregar(s.receivedApplicationContext) }
        avisarAlcance(s)
    }

    /// El iPhone aparece o desaparece (2TRAIN abierta y al alcance).
    func sessionReachabilityDidChange(_ s: WCSession) { avisarAlcance(s) }

    private func avisarAlcance(_ s: WCSession) {
        let si = s.activationState == .activated && s.isReachable
        DispatchQueue.main.async { self.alCambiarAlcance?(si) }
    }

    func session(_ s: WCSession, didReceiveMessage m: [String: Any]) { entregar(m) }

    func session(_ s: WCSession, didReceiveMessage m: [String: Any], replyHandler: @escaping ([String: Any]) -> Void) {
        entregar(m)
        replyHandler([:])
    }

    /// El catálogo y la máquina pueden llegar como «contexto» (el último vale aunque el reloj estuviera cerrado).
    func session(_ s: WCSession, didReceiveApplicationContext c: [String: Any]) { entregar(c) }

    func session(_ s: WCSession, didReceiveUserInfo u: [String: Any]) { entregar(u) }
}
