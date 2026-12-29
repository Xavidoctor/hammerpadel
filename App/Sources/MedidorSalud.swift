import Foundation
import HealthKit
import RelojCore

/// Mide pulso, pasos, distancia y calorías durante el entreno con un entreno de HealthKit.
/// Solo funciona si el jugador lo permite en el reloj (apagado por defecto) y en Salud.
/// No guarda nada en la app Salud: al terminar lee los totales y descarta el entreno.
@MainActor
final class MedidorSalud: NSObject, HKLiveWorkoutBuilderDelegate, HKWorkoutSessionDelegate {
    private let salud = HKHealthStore()
    private var sesion: HKWorkoutSession?
    private var constructor: HKLiveWorkoutBuilder?
    private var inicio = Date()
    private var deporte: Deporte = .padel
    var alMedir: ((MedidaEnVivo) -> Void)?

    static var disponible: Bool { HKHealthStore.isHealthDataAvailable() }

    private let pulso = HKQuantityType(.heartRate)
    private let kcal = HKQuantityType(.activeEnergyBurned)
    private let pasos = HKQuantityType(.stepCount)
    private let distancia = HKQuantityType(.distanceWalkingRunning)

    /// Pide permiso a Salud. Devuelve false si no se puede medir en este reloj.
    func pedirPermiso(_ listo: @escaping (Bool) -> Void) {
        guard Self.disponible else { return listo(false) }
        salud.requestAuthorization(toShare: [HKObjectType.workoutType()], read: [pulso, kcal, pasos, distancia]) { ok, _ in
            DispatchQueue.main.async { listo(ok) }
        }
    }

    func empezar(_ d: Deporte) {
        guard Self.disponible, sesion == nil else { return }
        let conf = HKWorkoutConfiguration()
        // HealthKit no tiene pádel: se mide como tenis, que se mueve de forma parecida.
        conf.activityType = .tennis
        conf.locationType = .outdoor
        do {
            let s = try HKWorkoutSession(healthStore: salud, configuration: conf)
            let b = s.associatedWorkoutBuilder()
            let fuente = HKLiveWorkoutDataSource(healthStore: salud, workoutConfiguration: conf)
            fuente.enableCollection(for: pasos, predicate: nil)
            b.dataSource = fuente
            s.delegate = self
            b.delegate = self
            sesion = s
            constructor = b
            deporte = d
            inicio = Date()
            s.startActivity(with: inicio)
            b.beginCollection(withStart: inicio) { _, _ in }
        } catch {
            sesion = nil
        }
    }

    /// Termina y devuelve la actividad con los totales (nil si no se estaba midiendo).
    func terminar(sesionId: String?, _ listo: @escaping (Actividad?) -> Void) {
        guard let s = sesion, let b = constructor else { return listo(nil) }
        let fin = Date()
        let a = actividad(b, fin: fin, sesionId: sesionId)
        s.end()
        b.endCollection(withEnd: fin) { _, _ in
            b.discardWorkout()
        }
        sesion = nil
        constructor = nil
        listo(a)
    }

    private func actividad(_ b: HKLiveWorkoutBuilder, fin: Date, sesionId: String?) -> Actividad {
        func suma(_ t: HKQuantityType, _ u: HKUnit) -> Int? {
            b.statistics(for: t)?.sumQuantity().map { Int($0.doubleValue(for: u).rounded()) }
        }
        let ppm = HKUnit.count().unitDivided(by: .minute())
        let st = b.statistics(for: pulso)
        let ms = Int64(fin.timeIntervalSince1970 * 1000)
        return Actividad(
            id: "a-" + String(ms, radix: 16), inicio: Int64(inicio.timeIntervalSince1970 * 1000), fin: ms,
            deporte: deporte, minutos: max(Int((fin.timeIntervalSince(inicio) / 60).rounded()), 1),
            pasos: suma(pasos, .count()), distanciaM: suma(distancia, .meter()), kcal: suma(kcal, .kilocalorie()),
            pulsoMedio: st?.averageQuantity().map { Int($0.doubleValue(for: ppm).rounded()) },
            pulsoMax: st?.maximumQuantity().map { Int($0.doubleValue(for: ppm).rounded()) },
            sesionId: sesionId)
    }

    // MARK: Delegados

    nonisolated func workoutBuilder(_ b: HKLiveWorkoutBuilder, didCollectDataOf tipos: Set<HKSampleType>) {
        let ppm = HKUnit.count().unitDivided(by: .minute())
        let medida = MedidaEnVivo(
            pulso: b.statistics(for: HKQuantityType(.heartRate))?.mostRecentQuantity().map { Int($0.doubleValue(for: ppm).rounded()) },
            kcal: b.statistics(for: HKQuantityType(.activeEnergyBurned))?.sumQuantity().map { Int($0.doubleValue(for: .kilocalorie()).rounded()) },
            pasos: b.statistics(for: HKQuantityType(.stepCount))?.sumQuantity().map { Int($0.doubleValue(for: .count()).rounded()) },
            distanciaM: b.statistics(for: HKQuantityType(.distanceWalkingRunning))?.sumQuantity().map { Int($0.doubleValue(for: .meter()).rounded()) })
        Task { @MainActor in self.alMedir?(medida) }
    }

    nonisolated func workoutBuilderDidCollectEvent(_ b: HKLiveWorkoutBuilder) {}

    nonisolated func workoutSession(_ s: HKWorkoutSession, didChangeTo nuevo: HKWorkoutSessionState,
                                    from viejo: HKWorkoutSessionState, date: Date) {}

    nonisolated func workoutSession(_ s: HKWorkoutSession, didFailWithError error: Error) {}
}

/// El almacén del núcleo sobre UserDefaults.
final class AlmacenDefaults: Almacen {
    private let d = UserDefaults.standard
    func texto(_ clave: String) -> String? { d.string(forKey: "reloj." + clave) }
    func guardar(_ valor: String?, _ clave: String) { d.set(valor, forKey: "reloj." + clave) }
}
