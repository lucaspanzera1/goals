# Cem

App iOS pessoal de metas gamificado (nome provisório). iPhone, retrato, iOS 17+, tudo local e offline.

## Requisitos

- Xcode 27 (testado com 27.0, Swift 6.4)
- Simulador de iPhone (testado no iPhone 17, iOS 27.0)

## Estrutura

```
Goals.xcodeproj        projeto (pastas sincronizadas: arquivos novos entram sozinhos)
Goals/                 app SwiftUI (alvo "Goals", nome exibido "Cem")
GoalsTests/            testes do app (Swift Testing)
Packages/Engine/       motor do jogo em Swift puro (sem SwiftUI/SwiftData), com testes
Config/                xcconfig compartilhado; Local.xcconfig é pessoal e ignorado pelo git
scripts/               test.sh e checagem de pureza do motor
docs/DECISIONS.md      decisões não óbvias, uma linha cada
```

## Rodar no simulador

Abra `Goals.xcodeproj`, escolha o esquema **Goals** e um iPhone no simulador e rode (⌘R).

## Rodar no iPhone (Apple ID gratuito)

1. `cp Config/Local.xcconfig.example Config/Local.xcconfig`
2. Preencha `DEVELOPMENT_TEAM` e um `BUNDLE_ID_PREFIX` único (ex.: `com.seunome`).
3. Rode pelo Xcode no aparelho. A assinatura gratuita expira em 7 dias: basta rodar de novo pelo Xcode, e os dados são mantidos enquanto o app não for apagado.

`Config/Local.xcconfig` nunca é comitado.

## Testes

```sh
./scripts/test.sh
```

O script roda, nesta ordem: a checagem de que o motor não importa frameworks de interface ou persistência, os testes do motor no macOS (`swift test`, rápido) e todos os testes no simulador (`xcodebuild test`). Para outro simulador: `DESTINATION='platform=iOS Simulator,name=iPhone Air,OS=latest' ./scripts/test.sh`.

Só os testes do motor: `swift test --package-path Packages/Engine`.
