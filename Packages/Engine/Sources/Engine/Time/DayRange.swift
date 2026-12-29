/// An inclusive range of days; `end == nil` means it is still open (e.g. an ongoing pause).
public struct DayRange: Hashable, Sendable {
    public var start: DayKey
    public var end: DayKey?

    public init(start: DayKey, end: DayKey? = nil) {
        self.start = start
        self.end = end
    }

    public func contains(_ day: DayKey) -> Bool {
        day >= start && (end.map { day <= $0 } ?? true)
    }
}

extension Array where Element == DayRange {
    public func covers(_ day: DayKey) -> Bool {
        contains { $0.contains(day) }
    }
}
