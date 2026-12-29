// swift-tools-version:5.9
// Núcleo del reloj 2TRAIN para Apple Watch: mensajes con 2train, control del entreno y modo demo.
// Sin SwiftUI ni WatchConnectivity, para probarlo en cualquier equipo (también Linux) con `swift test`.
import PackageDescription

let package = Package(
    name: "RelojCore",
    platforms: [.watchOS(.v9), .iOS(.v15), .macOS(.v13)],
    products: [.library(name: "RelojCore", targets: ["RelojCore"])],
    targets: [
        .target(name: "RelojCore"),
        // Las pruebas leen los ejemplos del contrato común en ../contrato/ejemplos.
        .testTarget(name: "RelojCoreTests", dependencies: ["RelojCore"]),
    ]
)
