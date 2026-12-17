// swift-tools-version:5.9
import Foundation
import PackageDescription

// Free or Pro build?
//
// The paid "myTunes Pro" features live in a separate, private package. If it is
// checked out next to this repo (../myTunes-Pro), the app links it and compiles
// with the PREMIUM flag, so code inside `#if PREMIUM` is included. Without it
// (anyone who clones this repo) you get the free, open-source app; nothing breaks.
// Set MYTUNES_FREE=1 to build the free app even when the Pro package is present.
let proPath = "../myTunes-Pro"
let includePro = Context.environment["MYTUNES_FREE"] == nil
    && FileManager.default.fileExists(atPath: Context.packageDirectory + "/" + proPath + "/Package.swift")

let package = Package(
    name: "myTunes",
    platforms: [.macOS(.v13)],
    dependencies: includePro ? [.package(path: proPath)] : [],
    targets: [
        .executableTarget(
            name: "myTunes",
            dependencies: includePro ? [.product(name: "MyTunesPro", package: "myTunes-Pro")] : [],
            swiftSettings: includePro ? [.define("PREMIUM")] : []
        )
    ]
)
