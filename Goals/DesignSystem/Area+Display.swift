import Engine

/// Areas are told apart by name and icon, never by color.
extension Area {
    var displayName: String {
        switch self {
        case .college: "Faculdade"
        case .work: "Trabalho"
        case .gym: "Academia"
        case .reading: "Leitura"
        case .food: "Comida"
        case .weight: "Peso"
        }
    }

    /// SF Symbol, drawn in the foreground color.
    var symbolName: String {
        switch self {
        case .college: "graduationcap"
        case .work: "briefcase"
        case .gym: "dumbbell"
        case .reading: "book"
        case .food: "fork.knife"
        case .weight: "scalemass"
        }
    }
}
