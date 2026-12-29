import SwiftUI

/// Temporary root screen. Replaced by the Home in stage 4; backup moves to Settings.
struct RootView: View {
    let store: GameStore

    var body: some View {
        ScrollView {
            VStack(spacing: 32) {
                VStack(spacing: 12) {
                    Text("GOALS")
                        .font(.system(.largeTitle, design: .monospaced).weight(.bold))
                    Text("Em construção")
                        .foregroundStyle(Theme.secondary)
                }
                .accessibilityElement(children: .combine)
                .frame(maxWidth: .infinity, minHeight: 320)
                BackupActionsView(store: store, safetyCopies: .standard())
            }
            .padding(Metrics.l)
        }
        .foregroundStyle(Theme.foreground)
        .screenStyle()
    }
}
