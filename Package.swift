// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "sentry-ios-spm",
    platforms: [.iOS(.v13), .macOS(.v10_15), .tvOS(.v13), .watchOS(.v6)],
    products: [
        .library(name: "Sentry", targets: ["Sentry", "SentryCppHelper"]),
        .library(name: "Sentry-Dynamic", targets: ["Sentry-Dynamic"])
    ],
    targets: [
        .binaryTarget(
            name: "Sentry",
            url: "https://github.com/getsentry/sentry-cocoa/releases/download/9.11.0/Sentry.xcframework.zip",
            checksum: "438de2c5afb7dde20b640af35dd841961aa2aa4d2719e40c92d48bd2aa5dca56"
        ),
        .binaryTarget(
            name: "Sentry-Dynamic",
            url: "https://github.com/whopio/sentry-ios-spm/releases/download/9.11.0-dynamic-stripped.2/Sentry-Dynamic.xcframework.zip",
            checksum: "407b063956af2aad9464d339c02a9733d7e764abf5d678f78c8c221fe2f8b5d1"
        ),
        .target(
            name: "SentryCppHelper",
            path: "Sources/SentryCppHelper",
            linkerSettings: [
                .linkedLibrary("c++")
            ]
        )
    ]
)
