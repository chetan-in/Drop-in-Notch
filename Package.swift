// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "NotchShelf",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(
            name: "NotchShelf",
            targets: ["NotchShelf"]
        )
    ],
    targets: [
        .executableTarget(
            name: "NotchShelf",
            path: "NotchShelf",
            exclude: ["Info.plist", "Resources"],
            linkerSettings: [
                .unsafeFlags([
                    "-Xlinker", "-sectcreate",
                    "-Xlinker", "__TEXT",
                    "-Xlinker", "__info_plist",
                    "-Xlinker", "NotchShelf/Info.plist"
                ])
            ]
        )
    ]
)
