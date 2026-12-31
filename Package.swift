// swift-tools-version: 6.2
// SPDX-License-Identifier: GPL-3.0-or-later

import PackageDescription

// only the parts without UI, so they can be tested without a simulator.
let package = Package(
    name: "Echoes",
    platforms: [.macOS(.v26)],
    targets: [
        .target(name: "EchoesCore", path: "Echoes/Core"),
        .testTarget(
            name: "EchoesCoreTests",
            dependencies: ["EchoesCore"],
            path: "Tests",
            resources: [.copy("Fixtures")]
        ),
    ]
)
