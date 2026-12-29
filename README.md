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
GoalsUITests/          teste de interface do uso diário (XCTest), com banco separado
Packages/Engine/       pacote local com dois módulos em Swift puro, com testes:
                         Engine: regras do jogo
                         Backup: formato JSON versionado do backup (e forma dos dados salvos)
Goals/Persistence/     SwiftData: esquema versionado (SchemaV1, SchemaV2), migração V1→V2, GameStore
Goals/Categories/      categorias: gerenciar, editor, seletor de ícones, sugestões
Goals/DesignSystem/    tokens da marca (cores, tipografia, medidas) e componentes
Goals/Home/            Home e montagem do modelo da Home (HomeBuilder)
Goals/Gallery/         galeria de componentes, só em DEBUG
goals-marca/           arquivos da marca (ícone, símbolo, SVGs)
Config/                xcconfig compartilhado; Local.xcconfig é pessoal e ignorado pelo git
scripts/               test.sh e checagem de pureza do motor
docs/DECISIONS.md      decisões não óbvias, uma linha cada
```

## Rodar no simulador

Abra `Goals.xcodeproj`, escolha o esquema **Goals** e um iPhone no simulador e rode (⌘R).

## Instalar no iPhone (Apple ID gratuito)

Uma vez só:

1. No Xcode: **Settings › Accounts › +**, entre com seu Apple ID. Aparece um time "(Personal Team)".
2. No terminal, na pasta do projeto: `cp Config/Local.xcconfig.example Config/Local.xcconfig`.
3. Edite `Config/Local.xcconfig`:
   - `DEVELOPMENT_TEAM`: o Team ID do Personal Team (10 letras e números; aparece em Settings › Accounts ao selecionar o time, ou em Signing & Capabilities, só para consultar).
   - `BUNDLE_ID_PREFIX`: algo seu e único, ex.: `com.seunome`. **Escolha uma vez e nunca mais mude**: outro prefixo vira outro app, com outro banco de dados.
   - Esse arquivo é pessoal e está no `.gitignore`; nunca é comitado (conferido: não aparece em nenhum commit).
   - **Não escolha o time pela tela Signing & Capabilities do Xcode.** O Xcode grava o Team ID dentro de `Goals.xcodeproj/project.pbxproj`, que é versionado. Se isso já aconteceu, descarte com `git checkout -- Goals.xcodeproj` e use só o `Local.xcconfig`.
4. Ligue o iPhone no Mac pelo cabo e toque em **Confiar**.
5. No iPhone: **Ajustes › Privacidade e Segurança › Modo de Desenvolvedor**, ative e reinicie.
6. No Xcode, escolha o esquema **Goals** e o seu iPhone como destino e rode (⌘R).
7. Na primeira vez o iPhone bloqueia o app: **Ajustes › Geral › VPN e Gerenciamento de Dispositivos**, toque no seu Apple ID e em **Confiar**. Abra o Goals de novo.

## Atualizar sem perder os dados

Os dados ficam no iPhone enquanto o app não for apagado. Instalar por cima mantém tudo.

1. Antes de cada atualização, por garantia: **Ajustes › Exportar backup** e salve o arquivo em Arquivos (ou no Mac).
2. Ligue o iPhone, abra o projeto atualizado no Xcode e rode (⌘R) no aparelho, com o **mesmo** `Config/Local.xcconfig` (mesmo Team ID e mesmo prefixo).
3. **Não apague o app** antes de instalar. Apagar o app apaga os dados.

A assinatura gratuita vale 7 dias: depois disso o app não abre. Os dados continuam lá; basta ligar o iPhone e rodar de novo pelo Xcode (passo 2).

Se um dia precisar reinstalar do zero (outro iPhone, app apagado): instale (passos acima), toque em **Importar backup** na primeira abertura ou em Ajustes, escolha o arquivo e confirme.

## Dados e backup

Tudo fica no aparelho, em SwiftData. Em **Ajustes**: **Exportar backup** salva `goals-backup-AAAA-MM-DD.json` em Arquivos; **Importar backup** valida o arquivo, mostra um resumo e só substitui os dados depois da confirmação. Arquivo inválido não altera nada. Antes de cada importação, o app guarda sozinho uma cópia do que existia (as 3 últimas ficam em Ajustes, para restaurar).

Backups nunca devem ser comitados (`goals-backup-*.json`, `goals-dados-brutos-*.json` e os antigos `cem-backup-*.json` estão no `.gitignore`).

Em DEBUG, o argumento de inicialização `-previewPendingImport` abre a confirmação com dados fictícios, para capturas de tela.

## Uso diário

- **Home:** um toque conclui a missão, outro desfaz. Quantidade: um toque completa o que falta. Pesagem: um toque pede o valor. Segurar abre "Informar valor", "Trocar por" e "Editar" (e, numa semana ou mês curto, explica o alvo reduzido).
- **Aquecimento:** meta recorrente criada nos últimos 30 dias do ano conta no 100% só a partir de 1º de janeiro; até lá a Home mostra "Aquecimento para 2027" e quantos dias faltam. Os registros já sobem atributos e nível.
- **Barras:** o segmento atual enche aos poucos (cada missão média soma 0,2 de segmento quando o atributo está baixo).
- **Categorias:** o app começa vazio. Toque numa sugestão (Faculdade, Investimento, Sono…) ou crie a sua, com nome e ícone. Até 12 não arquivadas; a Home mostra até 6 (com mais, 5 e "Ver todas"). Em **Categorias**, no fim da Home: renomear, trocar o ícone, reordenar, pausar, arquivar e excluir (só sem histórico).
- **+** no cabeçalho cria uma meta: categoria (ou "Nova categoria"), frequência e detalhes. Valores em R$ aparecem como R$ 1.500,00.
- No fim da Home: **Metas e missões** (editar, arquivar, tirar do ano, criar missões avulsas), **Categorias** e **Ajustes** (virada do dia e backup).
- **Atualizando da versão com áreas:** as seis áreas viram categorias, com tudo o que tinham. Antes de migrar, o app guarda `goals-before-v2.json` ao lado do banco. Backups antigos (formato 1) continuam importando.

## Galeria (DEBUG)

Em Product › Scheme › Edit Scheme › Arguments, adicione `-gallery` seguido da página:

- `tokens` e `components`: cores, tipografia e componentes
- `launch`: a tela de abertura
- `home-low`, `home-medium`, `home-high`, `home-empty`: a Home com dados fictícios

Opcional: `-scroll attributes|missions|bottom` abre a Home já rolada até esse ponto e `-extras open` abre os extras. `-previewRecovery` abre a tela de recuperação com dados inválidos em memória.

## Testes

```sh
./scripts/test.sh
```

O script roda, nesta ordem: a checagem de que o motor não importa frameworks de interface ou persistência, os testes do motor no macOS (`swift test`, rápido) e todos os testes no simulador (`xcodebuild test`). Para outro simulador: `DESTINATION='platform=iOS Simulator,name=iPhone Air,OS=latest' ./scripts/test.sh`.

Só o pacote (motor e backup): `swift test --package-path Packages/Engine`.

O teste de interface (`GoalsUITests`) usa um banco e preferências próprios (argumento `-uiTestStore`), nunca os dados reais, e leva cerca de 1 minuto e meio. Para salvar as capturas de cada passo:

```sh
TEST_RUNNER_SCREENSHOT_DIR=/caminho/da/pasta xcodebuild test -project Goals.xcodeproj -scheme Goals \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=latest' -only-testing:GoalsUITests
```
