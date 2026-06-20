// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "JarvisCore",
    platforms: [
        .iOS(.v17) // Target minimo iPhone 14 / iOS 17+
    ],
    products: [
        .library(name: "JarvisCore", targets: ["JarvisCore"])
    ],
    dependencies: [
        // Agganciamo direttamente il repository ufficiale di llama.cpp
        .package(url: "https://github.com/ggerganov/llama.cpp", branch: "master")
    ],
    targets: [
        .target(
            name: "JarvisCore",
            dependencies: [
                .product(name: "llama", package: "llama.cpp")
            ],
            path: "JarvisCore"
        )
    ]
)