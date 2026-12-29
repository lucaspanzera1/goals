import SwiftUI

/// First launch: what the app does, then create the first goal or import a backup.
struct WelcomeView: View {
    let session: GameSession
    let onCreateGoal: () -> Void
    let onFinish: () -> Void
    @State private var importing = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Metrics.xl) {
                GoalsMarkView(size: 72)
                    .padding(.top, Metrics.xl)
                VStack(alignment: .leading, spacing: Metrics.s) {
                    Text("Goals")
                        .font(.system(.largeTitle).weight(.bold))
                        .accessibilityAddTraits(.isHeader)
                    Text("Suas metas do ano, em missões pequenas de cada dia.")
                        .font(Typography.title)
                        .fixedSize(horizontal: false, vertical: true)
                }
                VStack(alignment: .leading, spacing: Metrics.m) {
                    point("01", "Crie metas nas seis áreas: todo dia, toda semana, todo mês ou com prazo.")
                    point("02", "As missões aparecem sozinhas. Um toque conclui, outro desfaz.")
                    point("03", "Atributos sobem com constância. Um dia ruim não apaga semanas.")
                    point("04", "O 100% do ano só anda com meta real. Tudo fica neste iPhone.")
                }
                VStack(spacing: Metrics.s) {
                    Button("Criar primeira meta", action: onCreateGoal)
                        .buttonStyle(PrimaryButtonStyle())
                    Button("Importar backup") { importing = true }
                        .buttonStyle(SecondaryButtonStyle())
                    Button("Agora não", action: onFinish)
                        .font(Typography.body)
                        .foregroundStyle(Theme.secondary)
                        .frame(maxWidth: .infinity, minHeight: Metrics.minTouch)
                }
            }
            .padding(Metrics.l)
        }
        .foregroundStyle(Theme.foreground)
        .screenStyle()
        .sheet(isPresented: $importing) {
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: Metrics.m) {
                        Text("Escolha um arquivo de backup do Goals. O app mostra um resumo antes de substituir os dados.")
                            .fixedSize(horizontal: false, vertical: true)
                        BackupActionsView(store: session.store, safetyCopies: .standard()) {
                            session.reload()
                            importing = false
                            onFinish()
                        }
                    }
                    .padding(Metrics.l)
                }
                .foregroundStyle(Theme.foreground)
                .screenStyle()
                .navigationTitle("Importar backup")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { importing = false } } }
            }
            .tint(Theme.foreground)
        }
    }

    private func point(_ number: String, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Metrics.s) {
            Text(number).font(Typography.label).foregroundStyle(Theme.secondary)
            Text(text).font(Typography.body).fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}
