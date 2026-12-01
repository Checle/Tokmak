// swift-tools-version:6.0

import PackageDescription

let package = Package(
  name: "Tokmak",
  platforms: [
    .macOS(.v14),
    .iOS(.v16),
  ],
  products: [
    .library(
      name: "SwiftUI",
      targets: ["SwiftUI"]
    ),
    .library(
      name: "TokmakStaticHTML",
      targets: ["TokmakStaticHTML"]
    ),
    .library(
      name: "TokmakDOM",
      targets: ["TokmakDOM"]
    ),
  ],
  dependencies: [.package(path: "../../JS"), .package(path: "../../FS")],
  targets: [
    .target(
      name: "SwiftUI",
      dependencies: [.product(name: "Foundation", package: "FS", condition: .when(platforms: [.wasi]))]
    ),
    .target(
      name: "TokmakStaticHTML",
      dependencies: ["SwiftUI"]
    ),
    .target(
      name: "TokmakDOM",
      dependencies: ["SwiftUI", .product(name: "JavaScript", package: "JS")]
    ),
    .executableTarget(
      name: "TokmakWebDemo",
      dependencies: ["SwiftUI", "TokmakStaticHTML", "TokmakWebRuntime"]
    ),
    .target(
      name: "TokmakWebRuntime",
      path: "Sources/TokmakWebRuntime",
      publicHeadersPath: "include"
    ),
    .testTarget(
      name: "SwiftUITests",
      dependencies: ["SwiftUI"]
    ),
    .testTarget(
      name: "TokmakStaticHTMLTests",
      dependencies: ["SwiftUI", .product(name: "JavaScript", package: "JS")]
    ),
  ]
)
