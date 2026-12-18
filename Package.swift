// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "WiseDollar",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "WiseDollar", path: "Sources/WiseDollar",
                          swiftSettings: [.enableUpcomingFeature("BareSlashRegexLiterals")])
    ]
)
