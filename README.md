# Goals

App iOS pessoal de metas gamificado (nome provisório). iPhone, retrato, iOS 17+, tudo local e offline.

## Requisitos

- Xcode 27 (testado com 27.0, Swift 6.4)
- Simulador de iPhone (testado no iPhone 17, iOS 27.0)

## Estrutura

```
Goals.xcodeproj        projeto (pastas sincronizadas: arquivos novos entram sozinhos)
Goals/                 app SwiftUI (alvo e nome exibido "Goals")
GoalsTests/            testes do app (Swift Testing)
Packages/Engine/       pacote local com dois módulos em Swift puro, com testes:
                         Engine: regras do jogo
                         Backup: formato JSON versionado do backup (e forma dos dados salvos)
Goals/Persistence/     SwiftData: esquema versionado (SchemaV1), plano de migração, GameStore
Goals/DesignSystem/    tokens da marca (cores, tipografia, medidas) e componentes
Goals/Home/            Home (por enquanto estática)
Goals/Gallery/         galeria de componentes, só em DEBUG
goals-marca/           arquivos da marca (ícone, símbolo, SVGs)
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

## Dados e backup

Tudo fica no aparelho, em SwiftData. Por enquanto, a tela inicial provisória tem **Exportar backup** (salva `goals-backup-AAAA-MM-DD.json` em Arquivos) e **Importar backup** (valida o arquivo, mostra um resumo e só substitui os dados depois da confirmação). Arquivo inválido não altera nada.

Antes de apagar o app, exporte um backup. Backups nunca devem ser comitados (`goals-backup-*.json`, `goals-dados-brutos-*.json` e os antigos `cem-backup-*.json` estão no `.gitignore`).

Em DEBUG, o argumento de inicialização `-previewPendingImport` abre a confirmação com dados fictícios, para capturas de tela.

## Galeria (DEBUG)

Em Product › Scheme › Edit Scheme › Arguments, adicione `-gallery` seguido da página:

- `tokens` e `components`: cores, tipografia e componentes
- `launch`: a tela de abertura
- `home-low`, `home-medium`, `home-high`, `home-empty`: a Home com dados fictícios

Opcional: `-scroll attributes|missions|bottom` abre a Home já rolada até esse ponto. `-previewRecovery` abre a tela de recuperação com dados inválidos em memória.

## Testes

```sh
./scripts/test.sh
```

O script roda, nesta ordem: a checagem de que o motor não importa frameworks de interface ou persistência, os testes do motor no macOS (`swift test`, rápido) e todos os testes no simulador (`xcodebuild test`). Para outro simulador: `DESTINATION='platform=iOS Simulator,name=iPhone Air,OS=latest' ./scripts/test.sh`.

Só o pacote (motor e backup): `swift test --package-path Packages/Engine`.
