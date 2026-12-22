// swift-tools-version:6.0

import PackageDescription

// Graphviz comes prebuilt, one library per kind of platform. `#if os(...)` here asks
// about the machine running the build, which is enough to tell Apple from Linux.
#if os(Linux)
var graphviz = [Target.binaryTarget(name: "CGraphviz", path: "CGraphviz.artifactbundle")]
#else
var graphviz = [Target.binaryTarget(name: "CGraphviz", path: "Graphviz.xcframework")]
#endif
var graphvizForTarget: [Target.Dependency] = [
    .target(name: "CGraphviz", condition: .when(platforms: [.macOS, .iOS, .linux]))
]

// WebAssembly is always a cross-compile, so its library is chosen by target platform.
// Every build then reads its bundle, and SwiftPM before 6.2 rejects static libraries in one.
#if compiler(>=6.2)
graphviz.append(.binaryTarget(name: "CGraphvizWasm", path: "CGraphvizWasm.artifactbundle"))
graphvizForTarget.append(.target(name: "CGraphvizWasm", condition: .when(platforms: [.wasi])))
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
    targets: graphviz + [
        // C bridge: static plugin registration (builtins.c) + unflatten algorithm.
        // Wraps Graphviz macros (ND_coord, ED_label, etc.) as C functions callable from Swift.
        .target(
            name: "GraphvizBridge",
            dependencies: graphvizForTarget,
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
            // No Embedded setting: the `_wasm-embedded` SDKs turn it on for every module, and
            // setting it here would break the regular wasm SDK. No `unsafeFlags` either; they
            // would stop others from depending on a version of this package.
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
