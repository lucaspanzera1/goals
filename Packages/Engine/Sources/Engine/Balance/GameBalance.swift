/// Every tunable number of the game, in one place.
public struct GameBalance: Hashable, Sendable {
    // MARK: Attributes
    /// Internal scale of an attribute (0...attributeMax).
    public var attributeMax: Double = 100
    /// Scale shown on screen (0...attributeDisplayMax), rounded to nearest.
    public var attributeDisplayMax: Int = 10
    public var gainEasy: Double = 1
    public var gainMedium: Double = 2
    public var gainHard: Double = 3
    /// Lost per day once the inactivity tolerance is exceeded.
    public var decayPerDay: Double = 0.5
    /// Minimum days without records before decay starts.
    public var minimumDecayToleranceDays: Int = 3
    /// Longest expected interval for a monthly recurrence, in days.
    public var monthlyIntervalDays: Int = 31
    /// An attribute never decays below this share of its peak.
    public var floorRatio: Double = 0.5

    // MARK: Respect
    public var respectEasy: Int = 10
    public var respectMedium: Int = 20
    public var respectHard: Int = 35
    public var respectDayComplete: Int = 15
    public var respectMilestone: Int = 100
    public var respectGoalCompleted: Int = 500
    /// Respect needed for level n is `levelRespectFactor * n * (n - 1)`.
    public var levelRespectFactor: Int = 50

    // MARK: Recurring goals
    /// Fulfillment that completes a recurring goal and fills its share of the year.
    public var recurringCompletionThreshold: Double = 0.8

    // MARK: Measurements (e.g. weight)
    public var measurementDifficulty: Difficulty = .easy
    /// Measurements of one goal that yield gain and respect per day.
    public var measurementGainsPerDay: Int = 1
    /// Window for the "current" value of a smoothed target-value goal.
    public var smoothingWindowDays: Int = 7

    // MARK: Day
    /// Hour (local) at which a new game day begins.
    public var dayStartHour: Int = 3
    public var maxMainMissions: Int = 3
    /// Categories: at most this many not archived, names up to this many characters.
    public var maxActiveCategories: Int = 12
    public var categoryNameMaxLength: Int = 20
    /// Times targets are at risk when times left ÷ days left reaches this ratio.
    public var riskThreshold: Double = 1.0
    /// Quantity targets are at risk when (share still needed ÷ share of time left)
    /// reaches this ratio.
    public var quantityRiskThreshold: Double = 1.5
    /// Band (in progress units, 0...1) within which pace counts as on track.
    public var paceTolerance: Double = 0.05

    // MARK: Defaults for new goals and missions
    public var defaultMissionDifficulty: Difficulty = .medium
    public var defaultImportance: Int = 2
    /// In the last N days of the year, new goals default to the next year.
    public var endOfYearWindowDays: Int = 30

    /// Tolerance for floating point comparisons of quantities.
    public var epsilon: Double = 1e-9

    public init() {}

    public static let standard = GameBalance()

    public func gain(for difficulty: Difficulty) -> Double {
        switch difficulty {
        case .easy: gainEasy
        case .medium: gainMedium
        case .hard: gainHard
        }
    }

    public func respect(for difficulty: Difficulty) -> Int {
        switch difficulty {
        case .easy: respectEasy
        case .medium: respectMedium
        case .hard: respectHard
        }
    }
}
