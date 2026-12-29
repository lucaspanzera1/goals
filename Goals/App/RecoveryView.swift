import SwiftUI

/// Shown when stored data fails validation. The database is never erased or
/// replaced here without the user importing a backup and confirming.
struct RecoveryView: View {
    let store: GameStore
    let reason: String
    let onRecovered: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("RECUPERAÇÃO")
                    .font(.system(.footnote, design: .monospaced).weight(.semibold))
                Text("Os dados salvos não passaram na verificação.")
                    .font(.title3.weight(.semibold))
                Text("Nada foi apagado. Você pode exportar os dados como estão, para guardar ou revisar, ou importar um backup. Antes de importar, o app guarda uma cópia automática do que existe agora.")
                Text(reason)
                    .font(.system(.footnote, design: .monospaced))
                    .foregroundStyle(Theme.secondary)
                BackupActionsView(store: store, safetyCopies: .standard(), mode: .recovery, onReplaced: onRecovered)
                    .padding(.top, 16)
            }
            .padding(Metrics.l)
        }
        .foregroundStyle(Theme.foreground)
        .screenStyle()
    }
}
