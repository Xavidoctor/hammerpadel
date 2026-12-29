import Foundation

/// Entreno simulado, sin máquina ni móvil. Hace lo mismo que la versión Wear OS.
/// Avanza con `avanzar(ms:)`: la app llama cada 250 ms y las pruebas lo hacen al instante.
public final class SesionDemo {
    public private(set) var estado = EstadoSesion()
    public var alCambiar: ((EstadoSesion) -> Void)?

    private var cola: [(Serie, Int?)] = []
    private var posicion = 0
    private var serie: Serie?
    private var golpes: [Golpe] = []
    private var repeticiones = 1
    private var repeticion = 0      // desde 0
    private var bola = 0            // desde 0
    private var lanzadas = 0
    private var desdeBolaMs = 0
    private var transcurridoMs = 0

    public init() {}

    public func lanzar(_ s: Serie, minutos: Int?) { lanzarEntreno([(s, minutos)]) }

    public func lanzarEntreno(_ series: [(Serie, Int?)]) {
        guard !series.isEmpty else { return }
        cola = series
        posicion = 0
        transcurridoMs = 0
        lanzadas = 0
        empezarSerie()
        publicar(.enMarcha)
    }

    public func ejecutar(_ orden: Orden) {
        let actual = estado.estado
        switch orden {
        case .pausar where actual == .enMarcha: publicar(.enPausa)
        case .seguir where actual == .enPausa: publicar(.enMarcha)
        case .siguiente where actual.activo:
            if repeticion + 1 >= repeticiones {
                if siguienteDeLaCola() { publicar(actual) } else { publicar(.terminado) }
            } else {
                repeticion += 1; bola = 0; desdeBolaMs = 0
                if actual == .enMarcha { lanzadas += 1 }
                publicar(actual)
            }
        case .parar where actual.activo: publicar(.terminado)
        case let .ajustarVelocidad(cambio) where actual.activo:
            golpes = golpes.map { var g = $0; g.velocidad = min(max(g.velocidad + cambio, 1), 10); return g }
            publicar(actual)
        case let .ajustarRitmo(cambioS) where actual.activo:
            golpes = golpes.map {
                var g = $0
                g.segundos = min(max(((g.segundos + cambioS) * 10).rounded() / 10, 1.5), 8.0)
                return g
            }
            publicar(actual)
        default: break // lanzar, disparo único y avería los lleva el control
        }
    }

    /// Avanza el reloj simulado. Solo cuenta en marcha.
    public func avanzar(ms: Int) {
        guard estado.estado == .enMarcha, !golpes.isEmpty else { return }
        var queda = ms
        while queda > 0, estado.estado == .enMarcha {
            let paso = min(queda, 250)
            queda -= paso
            transcurridoMs += paso
            desdeBolaMs += paso
            if desdeBolaMs >= Int(golpes[bola].segundos * 1000) {
                desdeBolaMs = 0
                bola += 1
                if bola >= golpes.count {
                    bola = 0
                    repeticion += 1
                    if repeticion >= repeticiones {
                        if siguienteDeLaCola() { publicar(.enMarcha); continue }
                        repeticion = repeticiones - 1
                        bola = golpes.count - 1
                        publicar(.terminado)
                        return
                    }
                }
                lanzadas += 1
            }
        }
        publicar(.enMarcha)
    }

    public func cerrar() {
        cola = []; serie = nil
        estado = EstadoSesion()
        alCambiar?(estado)
    }

    private func empezarSerie() {
        let (s, minutos) = cola[posicion]
        serie = s
        golpes = s.golpes.isEmpty ? [Golpe(zona: "Fondo · derecha", efecto: "Plano", velocidad: 4, segundos: 3)] : s.golpes
        if let minutos {
            let porRepeticion = max(golpes.reduce(0) { $0 + $1.segundos }, 1)
            repeticiones = max(Int((Double(minutos) * 60 / porRepeticion).rounded(.up)), 1)
        } else {
            repeticiones = max(s.repeticiones, 1)
        }
        repeticion = 0; bola = 0; desdeBolaMs = 0
        lanzadas += 1 // la primera bola sale al empezar
    }

    private func siguienteDeLaCola() -> Bool {
        guard posicion + 1 < cola.count else { return false }
        posicion += 1
        empezarSerie()
        return true
    }

    private func publicar(_ nuevo: Estado) {
        guard let s = serie else { return }
        let porRep = golpes.reduce(0) { $0 + $1.segundos }
        let quedanEnRep = golpes.dropFirst(bola + 1).reduce(0) { $0 + $1.segundos }
        let quedanReps = Double(repeticiones - repeticion - 1) * porRep
        let quedanEnCola = cola.dropFirst(posicion + 1).reduce(0.0) { acc, par in
            acc + (par.1.map { Double($0) * 60 } ?? par.0.golpes.reduce(0) { $0 + $1.segundos } * Double(par.0.repeticiones))
        }
        let restante = quedanEnRep + quedanReps + quedanEnCola + golpes[bola].segundos - Double(desdeBolaMs) / 1000
        var e = EstadoSesion()
        e.estado = nuevo
        e.nombre = s.nombre
        e.deporte = s.deporte
        e.bolaEnSerie = bola + 1
        e.bolasPorSerie = golpes.count
        e.repeticion = repeticion + 1
        e.repeticiones = repeticiones
        e.serieEnCola = posicion + 1
        e.seriesEnCola = cola.count
        e.bolasLanzadas = lanzadas
        e.golpe = golpes[bola]
        if bola + 1 < golpes.count { e.siguiente = golpes[bola + 1] }
        else if repeticion + 1 < repeticiones { e.siguiente = golpes.first }
        else if posicion + 1 < cola.count { e.siguiente = cola[posicion + 1].0.golpes.first }
        e.transcurridoS = transcurridoMs / 1000
        e.restanteS = nuevo == .terminado ? 0 : max(Int(restante.rounded()), 0)
        e.origen = .demo
        estado = e
        alCambiar?(e)
    }
}
