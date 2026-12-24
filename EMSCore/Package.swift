// swift-tools-version:5.9
import PackageDescription

// Datenschicht der iOS- und Uhren-App: Modelle, API-Client, reine Logik (Port von ems-android data/).
// Ohne UIKit/SwiftUI, damit `swift test` auch auf dem Mac läuft.
let package = Package(
    name: "EMSCore",
    defaultLocalization: "de",
    platforms: [.iOS(.v17), .macOS(.v14), .watchOS(.v10)],
    products: [
        .library(name: "EMSCore", targets: ["EMSCore"]),
    ],
    targets: [
        .target(name: "EMSCore"),
        .testTarget(name: "EMSCoreTests", dependencies: ["EMSCore"]),
    ]
)
