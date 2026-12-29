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
- 2026-12-29: `PROMPT.md` guarda a especificação viva; regras mudadas na revisão da Etapa 0 ficam marcadas com [E0] e listadas na seção 11.
- 2026-12-29: [E0] Datas padrão de meta: nos últimos 30 dias do ano (2 a 31/12), início em 1º/01 e fim em 31/12 do ano seguinte; senão, hoje até 31/12.
- 2026-12-29: [E0] 100% do ano: `recurring` conta só os períodos de cada ano; os demais tipos contam só no ano do prazo, com o progresso total.
- 2026-12-29: [E0] `recurring` é concluída (+500) se o prazo termina com cumprimento ≥ 80%; encerrar antes arquiva sem bônus.
- 2026-12-29: [E0] Progresso de `recurring` no 100% = min(1, cumprimento / 0,8); o ritmo compara com 80% dos períodos já passados.
- 2026-12-29: [E0] Missão gerada por meta `recurring` tem dificuldade média por padrão.
- 2026-12-29: [E0] Respeito não tem queda; desfazer devolve o respeito e pode baixar o nível; refazer não repete a celebração.
- 2026-12-29: [E0] Atributo na tela é arredondado para o inteiro mais próximo (10/10 a partir de 95).
- 2026-12-29: [E0] Tolerância da queda = maior intervalo previsto da meta `recurring` mais frequente da área, mínimo de 3 dias (semanal 7, mensal 31); sem meta, 3. A perda começa no dia seguinte.
- 2026-12-29: [E0] Pesagem é missão fácil, com ganho no máximo 1x por dia e independente do valor; padrão sugerido semanal.
- 2026-12-29: [E0] Bônus de dia completo exige todas as principais, quantas forem; não vale com zero.
- 2026-12-29: [E0] Os 80% e as tolerâncias ficam no `GameBalance`.
