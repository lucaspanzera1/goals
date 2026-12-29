import Backup
import Engine
import SwiftUI

/// Temporary root screen. Replaced by the Home in stage 4; backup moves to Settings.
struct RootView: View {
    let store: GameStore

    @State private var exportFile: BackupFile?
    @State private var isExporting = false
    @State private var isPickingImport = false
    @State private var pendingImport: PendingImport?
    @State private var alert: RootAlert?

    private var service: BackupService { BackupService(store: store) }
    private var today: DayKey { DayCalendar(timeZone: .current).dayKey(for: SystemClock().now) }

    var body: some View {
        VStack(spacing: 32) {
            Spacer()
            VStack(spacing: 12) {
                Text("CEM")
                    .font(.system(.largeTitle, design: .monospaced).weight(.bold))
                Text("Em construção")
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
            Spacer()
            VStack(alignment: .leading, spacing: 12) {
                Text("BACKUP")
                    .font(.system(.footnote, design: .monospaced).weight(.semibold))
                    .foregroundStyle(.secondary)
                Button("Exportar backup", action: startExport)
                    .buttonStyle(OutlineButtonStyle())
                Button("Importar backup") { isPickingImport = true }
                    .buttonStyle(OutlineButtonStyle())
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
        .fileExporter(isPresented: $isExporting, document: exportFile, contentType: .json,
                      defaultFilename: BackupService.fileName(for: today)) { result in
            if case .failure(let error) = result { alert = .failure(title: "Backup não exportado", message: error.localizedDescription) }
        }
        .fileImporter(isPresented: $isPickingImport, allowedContentTypes: [.json]) { result in
            handlePicked(result)
        }
        .alert("Substituir todos os dados?", isPresented: Binding(
            get: { pendingImport != nil }, set: { if !$0 { pendingImport = nil } }
        ), presenting: pendingImport) { pending in
            Button("Substituir", role: .destructive) { confirm(pending) }
            Button("Cancelar", role: .cancel) {}
        } message: { pending in
            Text(pending.confirmationMessage)
        }
        .alert(alert?.title ?? "", isPresented: Binding(get: { alert != nil }, set: { if !$0 { alert = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(alert?.message ?? "")
        }
        .onAppear(perform: showDebugPendingImportIfRequested)
    }

    private func startExport() {
        do {
            exportFile = BackupFile(data: try service.export(at: Timestamps.normalized(SystemClock().now)))
            isExporting = true
        } catch {
            alert = .failure(title: "Backup não exportado", message: "Os dados salvos não puderam ser lidos.")
        }
    }

    private func handlePicked(_ result: Result<URL, Error>) {
        guard case .success(let url) = result else { return }
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        do {
            pendingImport = try service.prepareImport(try Data(contentsOf: url))
        } catch let error as BackupError {
            alert = .failure(title: "Backup não importado", message: error.message + " Nada foi alterado.")
        } catch {
            alert = .failure(title: "Backup não importado", message: "O arquivo não pôde ser aberto. Nada foi alterado.")
        }
    }

    private func confirm(_ pending: PendingImport) {
        do {
            try service.confirm(pending)
            alert = .failure(title: "Backup importado", message: "Seus dados foram restaurados.")
        } catch {
            alert = .failure(title: "Backup não importado", message: "Não foi possível salvar. Nada foi alterado.")
        }
    }

    /// DEBUG: `-previewPendingImport` shows the confirmation with sample data, for screenshots.
    private func showDebugPendingImportIfRequested() {
        #if DEBUG
        guard ProcessInfo.processInfo.arguments.contains("-previewPendingImport") else { return }
        let data = BackupCodec.encode(BackupDocument(state: SampleState.rich(), exportedAt: Timestamps.date(milliseconds: 1_798_000_000_000)))
        pendingImport = try? service.prepareImport(data)
        #endif
    }
}

private struct RootAlert {
    let title: String
    let message: String

    static func failure(title: String, message: String) -> RootAlert {
        RootAlert(title: title, message: message)
    }
}

/// Square, 1 pt outline. Temporary; replaced by design tokens in stage 3.
private struct OutlineButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.body, design: .monospaced))
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .padding(.horizontal, 16)
            .overlay(Rectangle().stroke(.primary, lineWidth: 1))
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.5 : 1)
    }
}
