// swift-tools-version: 5.9
import PackageDescription
var targets: [Target] = [
    .target(name: "Quota"),
    .testTarget(name: "QuotaTests", dependencies: ["Quota"])
]
#if os(macOS)
targets.append(.executableTarget(name: "SkydiveMeter", dependencies: ["Quota"], resources: [.process("assets")]))
#endif
let package = Package(name: "SkydiveMeter", platforms: [.macOS(.v14)], targets: targets)
