import Foundation

public enum BackupError: Error, Hashable, Sendable {
    case notReadable
    case wrongFormat
    case unsupportedVersion(Int)
    case invalidDay(String)
    case invalidValue(field: String)
    case duplicateID(UUID)
    case duplicateDayPlan(String)
    /// A goal, mission or record points to a category the file does not have.
    case unknownCategory
}
