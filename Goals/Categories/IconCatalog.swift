import UIKit

/// The icons a category can use: SF Symbols available on iOS 17, all outlined
/// (no `.fill`) so the stroke matches. Grouped and searchable in Portuguese.
enum IconCatalog {
    struct Icon: Identifiable, Hashable {
        let symbol: String
        /// Read by VoiceOver and matched by the search.
        let name: String
        let keywords: [String]
        var id: String { symbol }
    }

    struct Group: Identifiable {
        let title: String
        let icons: [Icon]
        var id: String { title }
    }

    /// Shown for an icon the app does not know (from a backup, for example).
    static let fallback = "square.grid.2x2"

    static let groups: [Group] = [
        Group(title: "Estudo", icons: [
            Icon(symbol: "graduationcap", name: "Formatura", keywords: ["faculdade", "curso", "estudo"]),
            Icon(symbol: "book", name: "Livro", keywords: ["leitura", "ler"]),
            Icon(symbol: "books.vertical", name: "Livros", keywords: ["biblioteca", "leitura"]),
            Icon(symbol: "pencil", name: "Lápis", keywords: ["escrever", "anotar"]),
            Icon(symbol: "highlighter", name: "Marca-texto", keywords: ["estudo", "revisar"]),
            Icon(symbol: "brain.head.profile", name: "Mente", keywords: ["pensar", "aprender", "foco"]),
            Icon(symbol: "globe", name: "Globo", keywords: ["idioma", "mundo", "viagem"]),
            Icon(symbol: "character.book.closed", name: "Dicionário", keywords: ["idioma", "palavras"]),
        ]),
        Group(title: "Trabalho", icons: [
            Icon(symbol: "briefcase", name: "Pasta", keywords: ["trabalho", "emprego"]),
            Icon(symbol: "laptopcomputer", name: "Notebook", keywords: ["computador", "programar"]),
            Icon(symbol: "chevron.left.forwardslash.chevron.right", name: "Código", keywords: ["programar", "projeto"]),
            Icon(symbol: "hammer", name: "Martelo", keywords: ["projeto", "construir", "ferramenta"]),
            Icon(symbol: "wrench.and.screwdriver", name: "Ferramentas", keywords: ["consertar", "projeto"]),
            Icon(symbol: "calendar", name: "Calendário", keywords: ["agenda", "prazo"]),
            Icon(symbol: "checklist", name: "Lista", keywords: ["tarefas", "afazeres"]),
            Icon(symbol: "lightbulb", name: "Lâmpada", keywords: ["ideia", "projeto", "criar"]),
        ]),
        Group(title: "Corpo", icons: [
            Icon(symbol: "dumbbell", name: "Haltere", keywords: ["academia", "treino", "musculação"]),
            Icon(symbol: "figure.run", name: "Corrida", keywords: ["correr", "cardio"]),
            Icon(symbol: "figure.walk", name: "Caminhada", keywords: ["andar", "passos"]),
            Icon(symbol: "bicycle", name: "Bicicleta", keywords: ["pedalar", "ciclismo"]),
            Icon(symbol: "figure.pool.swim", name: "Natação", keywords: ["nadar", "piscina"]),
            Icon(symbol: "heart", name: "Coração", keywords: ["saúde", "cardio"]),
            Icon(symbol: "scalemass", name: "Balança", keywords: ["peso", "pesar"]),
            Icon(symbol: "bed.double", name: "Cama", keywords: ["sono", "dormir", "descanso"]),
            Icon(symbol: "moon", name: "Lua", keywords: ["sono", "noite", "dormir"]),
            Icon(symbol: "pills", name: "Remédio", keywords: ["saúde", "vitamina"]),
        ]),
        Group(title: "Comida", icons: [
            Icon(symbol: "fork.knife", name: "Talheres", keywords: ["comida", "refeição", "marmita"]),
            Icon(symbol: "cup.and.saucer", name: "Xícara", keywords: ["café", "chá"]),
            Icon(symbol: "drop", name: "Gota", keywords: ["água", "beber", "hidratação"]),
            Icon(symbol: "carrot", name: "Cenoura", keywords: ["vegetais", "dieta", "salada"]),
            Icon(symbol: "takeoutbag.and.cup.and.straw", name: "Para viagem", keywords: ["lanche", "delivery"]),
            Icon(symbol: "frying.pan", name: "Frigideira", keywords: ["cozinhar", "receita"]),
        ]),
        Group(title: "Dinheiro", icons: [
            Icon(symbol: "chart.line.uptrend.xyaxis", name: "Gráfico subindo", keywords: ["investimento", "ações", "dinheiro"]),
            Icon(symbol: "banknote", name: "Cédula", keywords: ["dinheiro", "reais", "economia"]),
            Icon(symbol: "creditcard", name: "Cartão", keywords: ["gastos", "compras", "dinheiro"]),
            Icon(symbol: "dollarsign.circle", name: "Cifrão", keywords: ["dinheiro", "investimento"]),
            Icon(symbol: "chart.pie", name: "Gráfico de pizza", keywords: ["orçamento", "carteira"]),
            Icon(symbol: "building.columns", name: "Banco", keywords: ["dinheiro", "poupança"]),
            Icon(symbol: "cart", name: "Carrinho", keywords: ["compras", "mercado"]),
        ]),
        Group(title: "Casa", icons: [
            Icon(symbol: "house", name: "Casa", keywords: ["lar", "família"]),
            Icon(symbol: "sparkles", name: "Brilho", keywords: ["limpeza", "faxina", "organizar"]),
            Icon(symbol: "washer", name: "Máquina de lavar", keywords: ["roupa", "lavar"]),
            Icon(symbol: "leaf", name: "Folha", keywords: ["planta", "natureza", "jardim"]),
            Icon(symbol: "pawprint", name: "Pegada", keywords: ["pet", "cachorro", "gato"]),
            Icon(symbol: "car", name: "Carro", keywords: ["dirigir", "transporte"]),
        ]),
        Group(title: "Lazer", icons: [
            Icon(symbol: "gamecontroller", name: "Controle", keywords: ["jogo", "videogame"]),
            Icon(symbol: "music.note", name: "Nota musical", keywords: ["música", "instrumento", "tocar"]),
            Icon(symbol: "guitars", name: "Guitarras", keywords: ["música", "instrumento", "violão"]),
            Icon(symbol: "paintbrush", name: "Pincel", keywords: ["arte", "pintar", "desenho"]),
            Icon(symbol: "camera", name: "Câmera", keywords: ["foto", "fotografia"]),
            Icon(symbol: "film", name: "Filme", keywords: ["cinema", "série"]),
            Icon(symbol: "airplane", name: "Avião", keywords: ["viagem", "viajar"]),
            Icon(symbol: "mountain.2", name: "Montanhas", keywords: ["trilha", "natureza", "aventura"]),
        ]),
        Group(title: "Pessoas", icons: [
            Icon(symbol: "person", name: "Pessoa", keywords: ["eu", "pessoal"]),
            Icon(symbol: "person.2", name: "Duas pessoas", keywords: ["amigos", "relacionamento", "social"]),
            Icon(symbol: "figure.2.and.child.holdinghands", name: "Família", keywords: ["filhos", "família"]),
            Icon(symbol: "bubble.left.and.bubble.right", name: "Conversa", keywords: ["falar", "social", "contato"]),
            Icon(symbol: "phone", name: "Telefone", keywords: ["ligar", "contato"]),
            Icon(symbol: "gift", name: "Presente", keywords: ["aniversário", "datas"]),
            Icon(symbol: "hands.sparkles", name: "Mãos", keywords: ["cuidado", "voluntariado", "ajudar"]),
        ]),
    ]

    static let all: [Icon] = groups.flatMap(\.icons)

    /// The symbol to draw: the stored one if known, otherwise the fallback.
    static func symbol(_ stored: String) -> String {
        all.contains { $0.symbol == stored } ? stored : fallback
    }

    static func name(_ stored: String) -> String {
        all.first { $0.symbol == stored }?.name ?? "Ícone padrão"
    }

    /// Groups filtered by a Portuguese search, accents and case ignored.
    static func search(_ query: String) -> [Group] {
        let key = fold(query.trimmingCharacters(in: .whitespacesAndNewlines))
        guard !key.isEmpty else { return groups }
        return groups.compactMap { group in
            let icons = group.icons.filter { icon in
                ([icon.name, group.title] + icon.keywords).contains { fold($0).contains(key) }
            }
            return icons.isEmpty ? nil : Group(title: group.title, icons: icons)
        }
    }

    static func fold(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "pt_BR"))
    }
}
