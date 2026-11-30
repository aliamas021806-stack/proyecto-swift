// swift-tools-version: 5.9
import PackageDescription

/// Núcleo multiplataforma de «Citas Médicas».
///
/// Contiene las capas Core, Domain y Data (mapeo puro) tal y como exige el
/// documento (§2), pero **sin SwiftUI, sin UIKit y sin SwiftData**, de modo que
/// puede compilarse y testearse también fuera de un Mac (`swift test` en Linux).
///
/// La app iOS (`CitasMedicas/`) consume este paquete como dependencia local y
/// añade las capas específicas de Apple: SwiftData (`Data/Local`), Keychain
/// (`Core/Session`) y toda la capa `Presentation` en SwiftUI.
let package = Package(
    name: "CitasMedicasCore",
    platforms: [
        .iOS(.v17),
        .macOS(.v13)
    ],
    products: [
        .library(name: "CitasMedicasCore", targets: ["CitasMedicasCore"]),
        .executable(name: "FirebaseCheck", targets: ["FirebaseCheck"])
    ],
    targets: [
        .target(
            name: "CitasMedicasCore",
            path: "Sources/CitasMedicasCore"
        ),
        // Verificador de la conexión a Firebase por REST: SOLO LECTURA.
        // `swift run FirebaseCheck --config Firebase.xcconfig`
        .executableTarget(
            name: "FirebaseCheck",
            dependencies: ["CitasMedicasCore"],
            path: "Sources/FirebaseCheck"
        ),
        .testTarget(
            name: "CitasMedicasCoreTests",
            dependencies: ["CitasMedicasCore"],
            path: "Tests/CitasMedicasCoreTests"
        )
    ]
)
