import Foundation

/// Bench-only: counts how often a view's body is evaluated. Removed again after the speed pass.
enum ViewCount {
    nonisolated(unsafe) static var hits: [String: Int] = [:]
    @discardableResult static func hit(_ name: String) -> Int { hits[name, default: 0] += 1; return 0 }
}
