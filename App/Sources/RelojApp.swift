import SwiftUI
import RelojCore

@main
struct RelojApp: App {
    @StateObject private var modelo = ModeloReloj()

    var body: some Scene {
        WindowGroup {
            Raiz()
                .environmentObject(modelo)
                .tint(Tema.acento)
        }
    }
}
