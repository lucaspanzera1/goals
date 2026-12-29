import Foundation

public enum BackupError: Error, Hashable, Sendable {
    case notReadable
    case wrongFormat
    case unsupportedVersion(Int)
    case invalidDay(String)
    case invalidValue(field: String)
    case duplicateID(UUID)
    case duplicateDayPlan(String)
}
