import SwiftData
import SwiftUI

@main
struct GoalsApp: App {
    @State private var startup = Startup.make()

    var body: some Scene {
        WindowGroup {
            switch startup {
            case .ready(let store):
                RootView(store: store)
                    .modelContainer(store.container)
            case .failed(let message):
                StartupErrorView(message: message)
            }
        }
    }
}

enum Startup {
    case ready(GameStore)
    case failed(String)

    @MainActor
    static func make() -> Startup {
        do {
            return .ready(GameStore(container: try Persistence.makeContainer()))
        } catch {
            return .failed(String(describing: error))
        }
    }
}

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
                .foregroundStyle(.secondary)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}
