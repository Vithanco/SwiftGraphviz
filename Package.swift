// swift-tools-version:6.0

import PackageDescription

// `os()` here is the machine running the build, not the target platform.
#if os(Linux)
let nativeLibrary = "CGraphviz.artifactbundle"
#else
let nativeLibrary = "Graphviz.xcframework"
#endif
var graphvizBinaries: [Target] = [.binaryTarget(name: "CGraphviz", path: nativeLibrary)]
var bridgeDependencies: [Target.Dependency] = [
    .target(name: "CGraphviz", condition: .when(platforms: [.macOS, .iOS, .linux]))
]

// SwiftPM before 6.2 can't load a bundle with a static library, even when not building for wasm.
#if compiler(>=6.2)
graphvizBinaries.append(.binaryTarget(name: "CGraphvizWasm", path: "CGraphvizWasm.artifactbundle"))
bridgeDependencies.append(.target(name: "CGraphvizWasm", condition: .when(platforms: [.wasi])))
#endif

let package = Package(
    name: "SwiftGraphviz",
    platforms: [
        .macOS(.v15),
        .iOS(.v18)
    ],
    products: [
        .library(name: "SwiftGraphviz", targets: ["SwiftGraphviz"]),
    ],
    targets: graphvizBinaries + [
        // C bridge: static plugin registration (builtins.c) + unflatten algorithm.
        // Wraps Graphviz macros (ND_coord, ED_label, etc.) as C functions callable from Swift.
        .target(
            name: "GraphvizBridge",
            dependencies: bridgeDependencies,
            path: "Sources/GraphvizBridge",
            publicHeadersPath: "include",
            cSettings: [
                .headerSearchPath("include"),
            ]
        ),

        // Swift API for Graphviz layout computation.
        .target(
            name: "SwiftGraphviz",
            dependencies: ["GraphvizBridge"],
            path: "Sources/SwiftGraphviz",
            // The `_wasm-embedded` SDKs turn Embedded Swift on; doing it here breaks the regular one.
            linkerSettings: [
                // Graphviz has C++ objects (e.g. neato layout) on every platform. The Linux
                // bundle is built with gcc, so it needs libstdc++, not libc++.
                .linkedLibrary("c++", .when(platforms: [.macOS, .iOS, .wasi])),
                .linkedLibrary("stdc++", .when(platforms: [.linux])),
                // wasm: the Graphviz lib was compiled with setjmp/longjmp SjLj and
                // wasi-libc signal emulation; pull the runtime support at final link.
                // (.linkedLibrary is a *safe* setting — unlike unsafeFlags it does not
                // block version-based SwiftPM consumption.)
                .linkedLibrary("setjmp", .when(platforms: [.wasi])),
                .linkedLibrary("wasi-emulated-signal", .when(platforms: [.wasi])),
            ]
        ),

        .testTarget(
            name: "SwiftGraphvizTests",
            dependencies: ["SwiftGraphviz", "GraphvizBridge"],
            path: "Tests/SwiftGraphvizTests"
        ),
    ]
)
