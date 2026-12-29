/// Levels from total respect. Reaching level n takes `factor * n * (n - 1)` respect.
public enum Levels {
    public static func respectRequired(forLevel level: Int, balance: GameBalance = .standard) -> Int {
        balance.levelRespectFactor * level * (level - 1)
    }

    public static func level(forRespect respect: Int, balance: GameBalance = .standard) -> Int {
        let r = Double(max(0, respect)) / Double(balance.levelRespectFactor)
        var level = max(1, Int(((1 + (1 + 4 * r).squareRoot()) / 2).rounded(.down)))
        while respectRequired(forLevel: level + 1, balance: balance) <= respect { level += 1 }
        while level > 1 && respectRequired(forLevel: level, balance: balance) > respect { level -= 1 }
        return level
    }

    /// Share of the way to the next level, 0...1.
    public static func progressToNextLevel(respect: Int, balance: GameBalance = .standard) -> Double {
        let level = level(forRespect: respect, balance: balance)
        let floor = respectRequired(forLevel: level, balance: balance)
        let next = respectRequired(forLevel: level + 1, balance: balance)
        return Double(respect - floor) / Double(next - floor)
    }

    public static let titles: [String] = [
        "Recém-chegado na cidade",
        "Inquilino de quitinete",
        "Freguês da padaria",
        "Cumprimentado pelo porteiro",
        "Conhecido no quarteirão",
        "Síndico em ascensão",
        "Dono da esquina",
        "Nome na placa da praça",
        "Prefeito de bairro",
        "Lenda da avenida",
        "Arquiteto do horizonte",
        "Dono do skyline",
    ]

    /// Beyond the last title, it repeats with a counter ("Dono do skyline 2").
    public static func title(forLevel level: Int) -> String {
        let index = max(1, level) - 1
        guard index >= titles.count else { return titles[index] }
        return "\(titles[titles.count - 1]) \(index - titles.count + 2)"
    }
}
