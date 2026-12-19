// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "sentry-ios-spm",
    platforms: [.iOS(.v13), .macOS(.v10_15), .tvOS(.v13), .watchOS(.v6)],
    products: [
        .library(name: "Sentry", targets: ["Sentry", "SentryCppHelper"])
    ],
    targets: [
        .binaryTarget(
            name: "Sentry",
            url: "https://github.com/getsentry/sentry-cocoa/releases/download/9.37.1/Sentry.xcframework.zip",
            checksum: "22174ed89b687008810ccdd19a9c717eb960eefe5a1796deea90dcae08d448d8"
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
