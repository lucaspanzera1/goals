import Engine
import Foundation

/// Where the app keeps its data and which clock it reads. Release builds always
/// use the real store, the real clock and the standard defaults.
struct LaunchOptions {
    var storeURL: URL?
    var clock: any GameClock = SystemClock()
    var defaults: UserDefaults = .standard

    static func current() -> LaunchOptions {
        var options = LaunchOptions()
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        func value(_ flag: String) -> String? {
            guard let i = args.firstIndex(of: flag), args.indices.contains(i + 1) else { return nil }
            return args[i + 1]
        }
        // UI tests: a separate store and defaults, never the real ones.
        if let name = value("-uiTestStore") {
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(name).store")
            let suite = "goals-ui-tests-\(name)"
            if args.contains("-uiTestReset") {
                for suffix in ["", "-wal", "-shm"] {
                    try? FileManager.default.removeItem(at: URL(fileURLWithPath: url.path + suffix))
                }
                UserDefaults().removePersistentDomain(forName: suite)
            }
            options.storeURL = url
            options.defaults = UserDefaults(suiteName: suite) ?? .standard
        }
        // `-now 2026-12-29T10:00`: a fixed local time.
        if let text = value("-now") {
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.dateFormat = "yyyy-MM-dd'T'HH:mm"
            if let date = formatter.date(from: text) { options.clock = FixedClock(date) }
        }
        #endif
        return options
    }
}
