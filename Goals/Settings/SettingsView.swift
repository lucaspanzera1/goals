import Engine
import SwiftUI

/// Ajustes: when the day changes, sound and vibration, and backup.
struct SettingsView: View {
    @Bindable var session: GameSession
    let settings: AppSettings
    @State private var playsSounds: Bool
    @State private var vibrates: Bool

    init(session: GameSession, settings: AppSettings) {
        self.session = session
        self.settings = settings
        _playsSounds = State(initialValue: settings.playsSounds)
        _vibrates = State(initialValue: settings.vibrates)
    }

    private var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "\(short) (\(build))"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Metrics.xl) {
                FormSection(title: "Virada do dia",
                            note: "Até esse horário, o que você registra ainda conta para o dia anterior. Registros já feitos não mudam de dia.") {
                    MenuField(label: "Virada do dia", options: Array(0...23), selection: $session.dayStartHour) { hour in
                        String(format: "%02d:00", hour)
                    }
                    .accessibilityIdentifier("settings.dayStart")
                }
                FormSection(title: "Sons e vibração") {
                    CheckRow(title: "Som nas celebrações", subtitle: "Segue a chave de silêncio do iPhone.", isOn: $playsSounds)
                        .accessibilityIdentifier("settings.sound")
                    CheckRow(title: "Vibração", subtitle: "Ao concluir uma missão e nas celebrações.", isOn: $vibrates)
                        .accessibilityIdentifier("settings.vibration")
                }
                .onChange(of: playsSounds) { _, on in settings.playsSounds = on }
                .onChange(of: vibrates) { _, on in settings.vibrates = on }
                BackupActionsView(store: session.store, safetyCopies: .standard()) { session.reload() }
                FormSection(title: "Sobre") {
                    Text("Goals \(version)").font(Typography.number)
                    Text("Tudo fica neste iPhone. Exporte um backup antes de apagar o app.")
                        .font(Typography.caption)
                        .foregroundStyle(Theme.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(Metrics.l)
        }
        .foregroundStyle(Theme.foreground)
        .screenStyle()
        .navigationTitle("Ajustes")
        .navigationBarTitleDisplayMode(.inline)
    }
}
