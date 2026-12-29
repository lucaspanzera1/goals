import Foundation

/// Source of the current instant. Logic receives a clock instead of calling `Date()`.
public protocol GameClock: Sendable {
    var now: Date { get }
}

/// The real clock. The only place in the engine that reads the system time.
public struct SystemClock: GameClock {
    public init() {}
    public var now: Date { Date() }
}

/// A clock frozen at a given instant, for tests and previews.
public struct FixedClock: GameClock {
    public var now: Date
    public init(_ now: Date) { self.now = now }
}
