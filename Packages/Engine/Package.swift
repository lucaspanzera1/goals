// swift-tools-version: 6.0
import PackageDescription

// Pure Swift game logic. Must not import SwiftUI, SwiftData, UIKit or WidgetKit
// (checked by scripts/check-engine-purity.sh).
let package = Package(
    name: "Engine",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "Engine", targets: ["Engine"]),
    ],
    targets: [
        .target(name: "Engine"),
        .testTarget(name: "EngineTests", dependencies: ["Engine"]),
    ]
)
