import Foundation

public enum GoalValidationError: Hashable, Sendable {
    case emptyTitle
    case endBeforeStart
    case importanceOutOfRange
    case nonPositiveTarget
    case noWeekdays
    case nonPositiveTotal
    case targetEqualsInitial
    case noMilestones
    case nonPositiveMilestoneWeight
}

extension RecurrenceRule {
    public var validationErrors: [GoalValidationError] {
        var errors: [GoalValidationError] = []
        if case .weekdays(let days) = period, days.isEmpty { errors.append(.noWeekdays) }
        if target.amount <= 0 { errors.append(.nonPositiveTarget) }
        return errors
    }
}

extension Goal {
    public var validationErrors: [GoalValidationError] {
        var errors: [GoalValidationError] = []
        if title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { errors.append(.emptyTitle) }
        if end < start { errors.append(.endBeforeStart) }
        if !(1...3).contains(importance) { errors.append(.importanceOutOfRange) }
        switch kind {
        case .recurring(let recurrence, _):
            for version in recurrence.versions { errors += version.rule.validationErrors }
        case .cumulative(let total, _):
            if total <= 0 { errors.append(.nonPositiveTotal) }
        case .targetValue(let spec):
            if !spec.isValid { errors.append(.targetEqualsInitial) }
            if let checkIn = spec.checkIn {
                for version in checkIn.versions { errors += version.rule.validationErrors }
            }
        case .milestones(let milestones):
            if milestones.isEmpty { errors.append(.noMilestones) }
            if milestones.contains(where: { $0.weight <= 0 }) { errors.append(.nonPositiveMilestoneWeight) }
        }
        var seen = Set<GoalValidationError>()
        return errors.filter { seen.insert($0).inserted }
    }

    public var isValid: Bool { validationErrors.isEmpty }
}
