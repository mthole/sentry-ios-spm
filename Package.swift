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
            url: "https://github.com/whopio/sentry-ios-spm/releases/download/9.11.0-dynamic-stripped.1/Sentry-Dynamic.xcframework.zip",
            checksum: "2e6a6e3e40277b9cc99e7a04759a0eca93119f5d21844bb10c022af67a3f70fd"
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
