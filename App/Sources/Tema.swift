import SwiftUI

/// Colores de 2TRAIN (los mismos que la app del móvil y el reloj Wear OS).
enum Tema {
    static let fondo = Color(red: 0x0B / 255, green: 0x0D / 255, blue: 0x10 / 255)
    static let superficie = Color(red: 0x1B / 255, green: 0x1F / 255, blue: 0x26 / 255)
    static let acento = Color(red: 0xD7 / 255, green: 0xFF / 255, blue: 0x1E / 255)
    static let tinta = Color(red: 0xF3 / 255, green: 0xF4 / 255, blue: 0xF1 / 255)
    static let tintaSuave = Color(red: 0xA5 / 255, green: 0xAD / 255, blue: 0xBB / 255)
    static let rojo = Color(red: 1, green: 0x5A / 255, blue: 0x5A / 255)
    static let pista = Color(red: 0x1D / 255, green: 0x4F / 255, blue: 0xBF / 255)
    static let pistaOscura = Color(red: 0x0F / 255, green: 0x2A / 255, blue: 0x66 / 255)
    static let tenis = Color(red: 0x2E / 255, green: 0x6B / 255, blue: 0x47 / 255)
    static let tenisOscuro = Color(red: 0x1A / 255, green: 0x3F / 255, blue: 0x2A / 255)
    static let linea = Color(red: 0xE9 / 255, green: 0xEE / 255, blue: 0xFC / 255)
}

/// Botón de lista con texto y detalle, como «Opcion» en Wear OS.
struct Opcion: View {
    let texto: String
    var detalle: String? = nil
    var principal = false
    var activa = true
    let accion: () -> Void

    var body: some View {
        Button(action: accion) {
            VStack(alignment: .leading, spacing: 2) {
                Text(texto).font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(principal ? Tema.fondo : Tema.tinta)
                if let detalle {
                    Text(detalle).font(.system(size: 12))
                        .foregroundStyle(principal ? Tema.fondo.opacity(0.75) : Tema.tintaSuave)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .listRowBackground(
            RoundedRectangle(cornerRadius: 14).fill(principal ? Tema.acento : Tema.superficie)
        )
        .disabled(!activa)
        .opacity(activa ? 1 : 0.55)
    }
}

/// Botón redondo con símbolo (pausa, seguir, parar...).
struct Redondo: View {
    let simbolo: String
    var tamano: CGFloat = 40
    var descripcion: String
    var principal = false
    var borde = false
    var fondo: Color? = nil
    let accion: () -> Void

    var body: some View {
        Button(action: accion) {
            Image(systemName: simbolo)
                .font(.system(size: tamano * 0.4, weight: .bold))
                .foregroundStyle(principal || fondo != nil ? Tema.fondo : Tema.tinta)
                .frame(width: tamano, height: tamano)
                .background(Circle().fill(fondo ?? (principal ? Tema.acento : (borde ? Tema.fondo : Tema.superficie))))
                .overlay(Circle().stroke(borde ? Tema.tintaSuave : .clear, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(descripcion)
    }
}

let formatoES: NumberFormatter = {
    let f = NumberFormatter()
    f.locale = Locale(identifier: "es_ES")
    f.minimumFractionDigits = 1
    f.maximumFractionDigits = 1
    return f
}()

func textoSegundos(_ s: Double) -> String { "\(formatoES.string(from: NSNumber(value: s)) ?? "\(s)") s" }

func textoMinutos(_ s: Int) -> String {
    s < 60 ? "\(s) s" : "\(s / 60) min"
}
