import Backup
import Engine
import SwiftData
import SwiftUI

@main
struct GoalsApp: App {
    @State private var startup = Startup.make()

    var body: some Scene {
        WindowGroup {
            #if DEBUG
            if let gallery = GalleryView.fromLaunchArguments() {
                gallery
            } else {
                content
            }
            #else
            content
            #endif
        }
    }

    @ViewBuilder
    private var content: some View {
        switch startup {
        case .ready(let session, let settings):
            MainView(session: session, settings: settings)
                .modelContainer(session.store.container)
        case .recovery(let store, let reason):
            RecoveryView(store: store, reason: reason) {
                startup = Startup.evaluate(store)
            }
            .modelContainer(store.container)
        case .failed(let message):
            StartupErrorView(message: message)
        }
    }
}

enum Startup {
    case ready(GameSession, AppSettings)
    /// The database opened but its data failed validation. Nothing is changed.
    case recovery(GameStore, reason: String)
    case failed(String)

    @MainActor
    static func make() -> Startup {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-previewRecovery") { return previewRecovery() }
        #endif
        let options = LaunchOptions.current()
        do {
            let store = GameStore(container: try Persistence.makeContainer(url: options.storeURL))
            #if DEBUG
            if let count = UITestSeed.count(), store.isEmpty {
                let now = options.clock.now
                let today = DayCalendar(timeZone: .current, dayStartHour: AppSettings(defaults: options.defaults).dayStartHour).dayKey(for: now)
                try store.replaceAll(with: UITestSeed.state(categories: count, today: today, now: now))
            }
            #endif
            return evaluate(store, options: options)
        } catch {
            return .failed(String(describing: error))
        }
    }

    /// Validates the stored data without modifying it.
    @MainActor
    static func evaluate(_ store: GameStore, options: LaunchOptions = .current()) -> Startup {
        do {
            let state = try store.loadState()
            let settings = AppSettings(defaults: options.defaults)
            return .ready(GameSession(store: store, state: state, clock: options.clock, settings: settings), settings)
        } catch let error as BackupError {
            return .recovery(store, reason: "Problema encontrado: \(error.detail).")
        } catch {
            return .recovery(store, reason: "Uma parte dos dados salvos está ilegível.")
        }
    }
}

#if DEBUG
extension Startup {
    /// DEBUG: recovery screen over an in-memory store with invalid data. The real store is not touched.
    @MainActor
    static func previewRecovery() -> Startup {
        guard let container = try? Persistence.makeContainer(inMemory: true) else { return .failed("preview") }
        let record = GoalRecord(id: UUID(), category: UUID(), title: "Meta estranha", start: "2027-01-01",
                                end: "2027-12-31", importance: 2, kind: "cumulative", total: 3, unit: "x")
        container.mainContext.insert(GoalModel(record: record))
        try? container.mainContext.save()
        return evaluate(GameStore(container: container))
    }
}
#endif

/// Shown if the database cannot be opened. Data on disk is left untouched.
struct StartupErrorView: View {
    let message: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("NÃO FOI POSSÍVEL ABRIR OS DADOS")
                .font(.system(.footnote, design: .monospaced).weight(.semibold))
            Text("Nada foi apagado. Feche o app e abra de novo; se continuar, reinstale pelo Xcode e importe seu último backup.")
            Text(message)
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(Theme.secondary)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .foregroundStyle(Theme.foreground)
        .screenStyle()
    }
}
