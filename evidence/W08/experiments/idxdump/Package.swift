// swift-tools-version: 6.0
import PackageDescription
let package = Package(name: "idxdump", platforms: [.macOS("27.0")],
  targets: [.target(name: "CIndexStore"), .executableTarget(name: "idxdump", dependencies: ["CIndexStore"])])
