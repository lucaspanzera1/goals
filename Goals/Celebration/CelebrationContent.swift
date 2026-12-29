import Engine
import Foundation

/// The words of a celebration: a small label, a big line, an optional detail
/// and one line for each other moment that happened at the same time.
/// No respect points: only the level, its title and what was done.
struct CelebrationContent: Equatable {
    var label: String
    var headline: String
    var detail: String?
    var others: [String]

    /// Everything VoiceOver reads, in order.
    var spoken: String {
        ([label.capitalizedFirst, headline, detail].compactMap { $0 } + others).joined(separator: ". ")
    }

    static func make(_ celebration: Celebration, in state: GameState) -> CelebrationContent {
        let main = parts(celebration.main, in: state)
        return CelebrationContent(label: main.label, headline: main.headline, detail: main.detail,
                                  others: celebration.others.map { line($0, in: state) })
    }

    private static func parts(_ moment: CelebrationMoment, in state: GameState) -> (label: String, headline: String, detail: String?) {
        switch moment {
        case .levelUp(let level):
            return ("NOVO NÍVEL", "Nível \(level)", Levels.title(forLevel: level))
        case .goalCompleted(let id):
            return ("META CONCLUÍDA", goalTitle(id, in: state), nil)
        case .milestone(let goalID, let milestoneID):
            return ("ETAPA CONCLUÍDA", milestoneTitle(goalID, milestoneID, in: state), goalTitle(goalID, in: state))
        case .dayComplete:
            return ("DIA COMPLETO", "Missões de hoje feitas", nil)
        }
    }

    /// One short line for a moment listed under the main one.
    private static func line(_ moment: CelebrationMoment, in state: GameState) -> String {
        switch moment {
        case .levelUp(let level): "Nível \(level) · \(Levels.title(forLevel: level))"
        case .goalCompleted(let id): "Meta concluída: \(goalTitle(id, in: state))"
        case .milestone(let goalID, let milestoneID): "Etapa concluída: \(milestoneTitle(goalID, milestoneID, in: state))"
        case .dayComplete: "Dia completo"
        }
    }

    private static func goalTitle(_ id: UUID, in state: GameState) -> String {
        state.goals.first { $0.id == id }?.title ?? "Meta"
    }

    private static func milestoneTitle(_ goalID: UUID, _ milestoneID: UUID, in state: GameState) -> String {
        guard let goal = state.goals.first(where: { $0.id == goalID }), case .milestones(let list) = goal.kind else { return "Etapa" }
        return list.first { $0.id == milestoneID }?.title ?? "Etapa"
    }
}

private extension String {
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst().lowercased() }
}
