import Backup
import Engine
import SwiftUI

/// Export, import and restore, each import behind a confirmation and an
/// automatic safety copy. Used by the temporary root screen and by recovery.
struct BackupActionsView: View {
    enum Mode {
        /// Normal use: exports a validated backup.
        case normal
        /// Stored data failed validation: exports the raw records.
        case recovery
    }

    let store: GameStore
    let safetyCopies: SafetyCopyStore
    var mode: Mode = .normal
    /// Called after data was replaced.
    var onReplaced: () -> Void = {}

    @State private var exportFile: BackupFile?
    @State private var exportName = ""
    @State private var isExporting = false
    @State private var isPickingImport = false
    @State private var pendingImport: PendingImport?
    @State private var copies: [SafetyCopy] = []
    @State private var notice: Notice?

    private var service: BackupService { BackupService(store: store, safetyCopies: safetyCopies) }
    private var now: Date { Timestamps.normalized(SystemClock().now) }
    private var today: DayKey { DayCalendar(timeZone: .current).dayKey(for: now) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("BACKUP")
                .font(.system(.footnote, design: .monospaced).weight(.semibold))
                .foregroundStyle(.secondary)
            Button(mode == .recovery ? "Exportar dados brutos" : "Exportar backup", action: startExport)
                .buttonStyle(OutlineButtonStyle())
            Button("Importar backup") { isPickingImport = true }
                .buttonStyle(OutlineButtonStyle())
            if !copies.isEmpty {
                Text("CÓPIAS AUTOMÁTICAS")
                    .font(.system(.footnote, design: .monospaced).weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.top, 8)
                ForEach(copies) { copy in
                    Button("Restaurar cópia de \(copy.createdAt.formatted(date: .abbreviated, time: .shortened))") {
                        prepareRestore(copy)
                    }
                    .buttonStyle(OutlineButtonStyle())
                }
            }
        }
        .onAppear(perform: reloadCopies)
        .fileExporter(isPresented: $isExporting, document: exportFile, contentType: .json, defaultFilename: exportName) { result in
            if case .failure(let error) = result { notice = Notice("Backup não exportado", error.localizedDescription) }
        }
        .fileImporter(isPresented: $isPickingImport, allowedContentTypes: [.json], onCompletion: handlePicked)
        .alert("Substituir todos os dados?", isPresented: Binding(
            get: { pendingImport != nil }, set: { if !$0 { pendingImport = nil } }
        ), presenting: pendingImport) { pending in
            Button("Substituir", role: .destructive) { confirm(pending) }
            Button("Cancelar", role: .cancel) {}
        } message: { pending in
            Text(pending.confirmationMessage)
        }
        .alert(notice?.title ?? "", isPresented: Binding(get: { notice != nil }, set: { if !$0 { notice = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(notice?.message ?? "")
        }
        .onAppear(perform: showDebugPendingImportIfRequested)
    }

    private func reloadCopies() {
        copies = safetyCopies.list()
    }

    private func startExport() {
        switch mode {
        case .normal:
            do {
                exportFile = BackupFile(data: try service.export(at: now))
                exportName = BackupService.fileName(for: today)
            } catch {
                notice = Notice("Backup não exportado", "Os dados salvos não puderam ser lidos.")
                return
            }
        case .recovery:
            exportFile = BackupFile(data: store.rawData(at: now))
            exportName = BackupService.rawFileName(for: today)
        }
        isExporting = true
    }

    private func handlePicked(_ result: Result<URL, Error>) {
        guard case .success(let url) = result else { return }
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        do {
            pendingImport = try service.prepareImport(try Data(contentsOf: url))
        } catch {
            notice = Notice("Backup não importado", Self.message(for: error))
        }
    }

    private func prepareRestore(_ copy: SafetyCopy) {
        do {
            pendingImport = try service.prepareRestore(copy)
        } catch {
            notice = Notice("Cópia não restaurada", Self.message(for: error))
        }
    }

    private func confirm(_ pending: PendingImport) {
        do {
            try service.confirm(pending, at: now)
            reloadCopies()
            notice = Notice("Dados restaurados", "Uma cópia automática dos dados anteriores foi guardada.")
            onReplaced()
        } catch {
            reloadCopies()
            notice = Notice("Backup não importado", "Não foi possível guardar a cópia de segurança ou salvar os dados. Nada foi alterado.")
        }
    }

    static func message(for error: Error) -> String {
        if let error = error as? BackupError { return error.message + " Nada foi alterado." }
        return "O arquivo não pôde ser aberto. Nada foi alterado."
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

private struct Notice {
    let title: String
    let message: String
    init(_ title: String, _ message: String) {
        self.title = title
        self.message = message
    }
}

/// Square, 1 pt outline. Temporary; replaced by design tokens in stage 3.
struct OutlineButtonStyle: ButtonStyle {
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
