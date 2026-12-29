# Decisões

Uma linha por decisão não óbvia. Mais recentes no fim.

- 2026-12-29: Alvo e pasta se chamam `Goals`; "Cem" é só o nome exibido (`CFBundleDisplayName`), para trocar o nome sem renomear alvos.
- 2026-12-29: Projeto escrito à mão com pastas sincronizadas (objectVersion 77), sem XcodeGen/Tuist, para não ter dependência externa.
- 2026-12-29: Motor do jogo é um pacote Swift local (`Packages/Engine`): a fronteira do módulo garante que fica isolado, e os testes rodam no macOS em segundos.
- 2026-12-29: `scripts/check-engine-purity.sh` falha se o motor importar SwiftUI, SwiftData, UIKit, WidgetKit, AppIntents, Combine ou CoreData.
- 2026-12-29: Swift 6 language mode (concorrência estrita) no app e no motor.
- 2026-12-29: Testes em Swift Testing (`import Testing`), não em XCTest.
- 2026-12-29: Team ID e prefixo do bundle ficam em `Config/Local.xcconfig` (gitignored); o padrão comitado é `dev.example`.
- 2026-12-29: Região de desenvolvimento `pt-BR`; textos da interface direto em português, com String Catalog quando houver mais telas.
- 2026-12-29: Só há simuladores iOS 26.1 e 27.0; o alvo mínimo iOS 17 compila, mas não foi testado em um runtime iOS 17.
