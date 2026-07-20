// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "OpenFortiVPNTray",
    platforms: [.macOS("26.0")],
    products: [
        .executable(name: "OpenFortiVPNTray", targets: ["OpenFortiVPNTray"]),
    ],
    targets: [
        .executableTarget(
            name: "OpenFortiVPNTray",
            path: "Sources/OpenFortiVPNTray"
        ),
        .testTarget(
            name: "OpenFortiVPNTrayTests",
            dependencies: ["OpenFortiVPNTray"],
            path: "Tests/OpenFortiVPNTrayTests"
        ),
    ]
)
