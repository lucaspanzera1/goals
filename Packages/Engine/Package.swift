// swift-tools-version: 6.0
import PackageDescription

// Engine: pure Swift game logic. Backup: the versioned JSON backup format.
// Neither may import SwiftUI, SwiftData, UIKit or WidgetKit
// (checked by scripts/check-engine-purity.sh).
let package = Package(
    name: "Engine",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "Engine", targets: ["Engine"]),
        .library(name: "Backup", targets: ["Backup"]),
    ],
    targets: [
        .target(name: "Engine"),
        .target(name: "Backup", dependencies: ["Engine"]),
        .testTarget(name: "EngineTests", dependencies: ["Engine"]),
        .testTarget(name: "BackupTests", dependencies: ["Backup", "Engine"]),
    ]
)
