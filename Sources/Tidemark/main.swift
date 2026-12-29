import AppKit
import Foundation
import TidemarkCore

MainActor.assumeIsolated {
    let arguments = CommandLine.arguments
    if let flag = arguments.firstIndex(of: "--render"), flag + 1 < arguments.count {
        NSApplication.shared.setActivationPolicy(.prohibited)
        // `--only theme,notch` draws those screens alone.
        let only = arguments.firstIndex(of: "--only").flatMap { $0 + 1 < arguments.count ? arguments[$0 + 1].split(separator: ",").map(String.init) : nil }
        Renderer.render(to: URL(fileURLWithPath: arguments[flag + 1]), only: only)
        exit(0)
    }
    // `--check-menus tokyo,orbit` checks those themes alone.
    if let flag = arguments.firstIndex(of: "--check-menus") {
        NSApplication.shared.setActivationPolicy(.prohibited)
        let named = flag + 1 < arguments.count ? arguments[flag + 1].split(separator: ",").compactMap { WidgetTheme(rawValue: String($0)) } : []
        exit(MenuCheck.run(named.isEmpty ? WidgetTheme.allCases : named) ? 0 : 1)
    }
    // A flag this copy doesn't know must not start the app beside a running one.
    if let unknown = arguments.dropFirst().first(where: { $0.hasPrefix("--") }) {
        FileHandle.standardError.write(Data("Unknown option \(unknown)\n".utf8))
        exit(2)
    }
    // A second copy hands over to the first and quits. After --render, so a render never touches a running copy.
    if SingleInstance.handOver() { exit(0) }
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.setActivationPolicy(.accessory)
    app.run()
}
