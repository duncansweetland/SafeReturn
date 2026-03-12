// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "SafeReturn",
    platforms: [
        .iOS(.v17)
    ],
    products: [
        .library(name: "SafeReturn", targets: ["SafeReturn"])
    ],
    dependencies: [
        // Google Maps SDK — pedestrian routing (SR-4)
        .package(
            url: "https://github.com/googlemaps/ios-maps-sdk",
            from: "9.0.0"
        ),
    ],
    targets: [
        .target(
            name: "SafeReturn",
            dependencies: [
                .product(name: "GoogleMaps", package: "ios-maps-sdk"),
                .product(name: "GooglePlaces", package: "ios-maps-sdk"),
            ],
            path: "SafeReturn",
            resources: [
                .process("Resources")
            ]
        ),
        .testTarget(
            name: "SafeReturnTests",
            dependencies: ["SafeReturn"],
            path: "SafeReturnTests"
        ),
        .testTarget(
            name: "SafeReturnUITests",
            dependencies: ["SafeReturn"],
            path: "SafeReturnUITests"
        )
    ]
)
