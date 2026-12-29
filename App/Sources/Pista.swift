import SwiftUI
import RelojCore

/// Pista vista desde arriba, con la máquina arriba y el jugador abajo (revés a la izquierda),
/// como en 2TRAIN y el reloj Wear OS. La bola actual vuela desde la máquina hasta su bote;
/// la siguiente se marca con un círculo discontinuo. El bote es aproximado hasta calibrar.
struct MiniPista: View {
    let deporte: Deporte
    let golpe: Golpe?
    let siguiente: Golpe?
    let numeroBola: Int
    let enMarcha: Bool

    @State private var vuelo: CGFloat = 1

    var body: some View {
        DibujoPista(deporte: deporte, golpe: golpe, siguiente: siguiente, vuelo: vuelo)
            .onChange(of: numeroBola) { _, _ in volar() }
            .onAppear { volar() }
            .accessibilityLabel(golpe.map { tr("Bola a %@", $0.zona) } ?? tr("Pista"))
    }

    private func volar() {
        guard enMarcha, let g = golpe else { vuelo = 1; return }
        vuelo = 0
        withAnimation(.easeOut(duration: min(max(g.segundos * 0.55, 0.35), 0.9))) { vuelo = 1 }
    }
}

/// El dibujo en sí. Es `Animatable` para que el vuelo de la bola se anime fotograma a fotograma.
private struct DibujoPista: View, Animatable {
    let deporte: Deporte
    let golpe: Golpe?
    let siguiente: Golpe?
    var vuelo: CGFloat

    var animatableData: CGFloat {
        get { vuelo }
        set { vuelo = newValue }
    }

    var body: some View {
        Canvas { ctx, size in
            let margen = size.width * 0.08
            let campo = CGRect(x: margen, y: margen, width: size.width - margen * 2, height: size.height - margen * 2)
            let tenis = deporte == .tenis
            ctx.fill(Path(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: size.width * 0.1),
                     with: .color(tenis ? Tema.tenisOscuro : Tema.pistaOscura))
            ctx.fill(Path(campo), with: .color(tenis ? Tema.tenis : Tema.pista))
            lineas(ctx, campo, grosor: size.width * 0.018)

            let maquina = CGPoint(x: campo.midX, y: campo.minY + campo.height * 0.035)
            let lado = size.width * 0.13
            ctx.fill(Path(roundedRect: CGRect(x: maquina.x - lado / 2, y: maquina.y - lado / 2, width: lado, height: lado),
                          cornerRadius: lado * 0.25), with: .color(Tema.fondo))
            ctx.fill(circulo(maquina, lado * 0.18), with: .color(Tema.acento))

            func enPista(_ g: Golpe) -> CGPoint {
                let b = g.bote()
                return CGPoint(x: campo.minX + campo.width * b.x, y: campo.minY + campo.height * (0.5 + 0.5 * b.y))
            }
            let radio = size.width * 0.075

            if let s = siguiente {
                ctx.stroke(circulo(enPista(s), radio), with: .color(Tema.acento),
                           style: StrokeStyle(lineWidth: radio * 0.3, dash: [radio * 0.5, radio * 0.4]))
            }
            if let g = golpe {
                let destino = enPista(g)
                var linea = Path(); linea.move(to: maquina); linea.addLine(to: destino)
                ctx.stroke(linea, with: .color(Tema.acento.opacity(0.35)), lineWidth: size.width * 0.015)
                if vuelo < 1 {
                    let p = vuelo
                    let suelo = CGPoint(x: maquina.x + (destino.x - maquina.x) * p, y: maquina.y + (destino.y - maquina.y) * p)
                    let altura = sin(.pi * p)
                    ctx.fill(circulo(suelo, radio * 0.8), with: .color(.black.opacity(0.35)))
                    ctx.fill(circulo(CGPoint(x: suelo.x, y: suelo.y - altura * campo.height * 0.06), radio * (1 + 0.55 * altura)),
                             with: .color(Tema.acento))
                } else {
                    ctx.fill(circulo(destino, radio), with: .color(Tema.acento))
                    ctx.stroke(circulo(destino, radio), with: .color(Tema.fondo), lineWidth: radio * 0.22)
                }
            }
        }
    }

    private func circulo(_ c: CGPoint, _ r: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
    }

    private func lineas(_ ctx: GraphicsContext, _ c: CGRect, grosor g: CGFloat) {
        func linea(_ a: CGPoint, _ b: CGPoint, _ ancho: CGFloat = g) {
            var p = Path(); p.move(to: a); p.addLine(to: b)
            ctx.stroke(p, with: .color(Tema.linea), lineWidth: ancho)
        }
        ctx.stroke(Path(c), with: .color(Tema.linea), lineWidth: g)
        let red = c.midY
        switch deporte {
        case .padel: // 10 x 20 m: líneas de saque a 6,95 m de la red
            let saque = c.height / 2 * 0.695
            linea(CGPoint(x: c.minX, y: red - saque), CGPoint(x: c.maxX, y: red - saque))
            linea(CGPoint(x: c.minX, y: red + saque), CGPoint(x: c.maxX, y: red + saque))
            linea(CGPoint(x: c.midX, y: red - saque), CGPoint(x: c.midX, y: red + saque))
        case .tenis: // 10,97 x 23,77 m: pasillos de 1,37 m y saque a 6,40 m
            let pasillo = c.width * 0.125
            linea(CGPoint(x: c.minX + pasillo, y: c.minY), CGPoint(x: c.minX + pasillo, y: c.maxY))
            linea(CGPoint(x: c.maxX - pasillo, y: c.minY), CGPoint(x: c.maxX - pasillo, y: c.maxY))
            let saque = c.height / 2 * 0.538
            linea(CGPoint(x: c.minX + pasillo, y: red - saque), CGPoint(x: c.maxX - pasillo, y: red - saque))
            linea(CGPoint(x: c.minX + pasillo, y: red + saque), CGPoint(x: c.maxX - pasillo, y: red + saque))
            linea(CGPoint(x: c.midX, y: red - saque), CGPoint(x: c.midX, y: red + saque))
        }
        linea(CGPoint(x: c.minX - g * 2, y: red), CGPoint(x: c.maxX + g * 2, y: red), g * 1.8)
    }
}
