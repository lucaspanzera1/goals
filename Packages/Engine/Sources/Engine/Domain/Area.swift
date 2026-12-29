/// The six fixed life areas. Display names and icons live in the app.
public enum Area: String, CaseIterable, Hashable, Sendable, Comparable {
    case college, work, gym, reading, food, weight

    public static func < (lhs: Area, rhs: Area) -> Bool {
        allCases.firstIndex(of: lhs)! < allCases.firstIndex(of: rhs)!
    }
}

public enum Difficulty: String, CaseIterable, Hashable, Sendable {
    case easy, medium, hard
}
