<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/logo-dark.png">
    <img src="docs/images/logo-light.png" alt="Goals" width="280">
  </picture>
</p>

<p align="center">
  <strong>Suas metas do ano, em missões pequenas de cada dia.</strong><br>
  Um app iOS de metas gamificado: atributos, níveis e respeito, sem conta, sem nuvem, sem anúncio.
</p>

<p align="center">
  <img alt="iOS 17+" src="https://img.shields.io/badge/iOS-17%2B-000000?logo=apple&logoColor=white">
  <img alt="Swift 6" src="https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white">
  <img alt="SwiftUI" src="https://img.shields.io/badge/UI-SwiftUI-0A0A0A">
  <img alt="SwiftData" src="https://img.shields.io/badge/dados-SwiftData-5C5C5C">
  <img alt="Offline" src="https://img.shields.io/badge/100%25-offline-D9D9D9">
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/home-dark.png">
    <img src="docs/images/home-light.png" alt="A Home do Goals em três momentos do ano: 8,4%, 46,2% e 91,7%" width="840">
  </picture>
</p>

---

## Por que Goals

Metas de ano novo costumam morrer em fevereiro. O Goals quebra cada meta em **missões do dia** e transforma constância em progresso visível, no estilo de um jogo:

- **O ano em um número.** O percentual do topo só anda com meta real cumprida.
- **Atributos por categoria.** Faculdade, Trabalho, Academia, Leitura… cada uma tem uma barra de 0 a 10 que sobe com constância e cai devagar quando você some. Um dia ruim não apaga semanas.
- **Níveis e respeito.** Cada missão rende respeito; o nível sobe e ganha um título, como *Arco emprestado* ou *Arquiteto do horizonte*.
- **Um toque conclui, outro desfaz.** Metas diárias, semanais, mensais, por quantidade ou com prazo, além de pesagem.
- **Tudo no seu iPhone.** Nada sai do aparelho. Backup em JSON quando você quiser.

## Telas

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/start-dark.png">
    <img src="docs/images/start-light.png" alt="Boas-vindas, Home e tokens do design system" width="840">
  </picture>
</p>

<p align="center"><sub>Boas-vindas · Home · tokens do design system (paleta em quatro tons, SF Pro e SF Mono)</sub></p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/dynamic-type-dark.png">
    <img src="docs/images/dynamic-type-light.png" alt="A Home com letras grandes (Dynamic Type)" width="840">
  </picture>
</p>

<p align="center"><sub>Dynamic Type: com letras grandes o layout se reorganiza em vez de cortar o texto</sub></p>

<p align="center">
  <img src="docs/images/app-icons.png" alt="Ícone do app nas versões clara, escura e tingida" width="420"><br>
  <sub>Ícone claro, escuro e tingido</sub>
</p>

## Como funciona

| | |
|---|---|
| **Home** | Um toque conclui a missão, outro desfaz. Em quantidade, um toque completa o que falta; em pesagem, pede o valor. Segurar abre *Informar valor*, *Trocar por* e *Editar*. |
| **Barras** | O segmento atual enche aos poucos: cada missão média soma 0,2 de segmento quando o atributo está baixo. |
| **Categorias** | O app começa vazio. Toque numa sugestão (Faculdade, Investimento, Sono…) ou crie a sua, com nome e ícone. Até 12 ativas; a Home mostra até 6. |
| **Metas** | O **+** no cabeçalho cria uma meta: categoria, frequência e detalhes. Valores em R$ aparecem como R$ 1.500 (centavos só quando houver). |
| **Aquecimento** | Meta recorrente criada nos últimos 30 dias do ano conta no 100% só a partir de 1º de janeiro; até lá a Home mostra quantos dias faltam. |
| **Celebração** | Completar o dia, uma etapa ou uma meta, ou subir de nível abre uma tela cheia; toque para fechar ou espere 2,5 s. Desfazer e refazer não repete. |
| **Ajustes** | Hora da virada do dia, som e vibração, exportar e importar backup. O som segue a chave de silêncio. |

## Começando

**Requisitos:** Xcode 27 (testado com 27.0, Swift 6.4) e um simulador de iPhone (testado no iPhone 17, iOS 27.0).

```sh
git clone https://github.com/lucaspanzera1/goals.git
cd goals
open Goals.xcodeproj
```

Escolha o esquema **Goals**, um iPhone no simulador e rode (⌘R). Não há dependências externas.

<details>
<summary><strong>Instalar no seu iPhone com Apple ID gratuito</strong></summary>

<br>

Uma vez só:

1. No Xcode: **Settings › Accounts › +**, entre com seu Apple ID. Aparece um time "(Personal Team)".
2. Na pasta do projeto: `cp Config/Local.xcconfig.example Config/Local.xcconfig`.
3. Edite `Config/Local.xcconfig`:
   - `DEVELOPMENT_TEAM`: o Team ID do Personal Team (10 letras e números; aparece em Settings › Accounts ao selecionar o time).
   - `BUNDLE_ID_PREFIX`: algo seu e único, ex.: `com.seunome`. **Escolha uma vez e nunca mais mude**: outro prefixo vira outro app, com outro banco de dados.
   - Esse arquivo é pessoal e está no `.gitignore`.
   - **Não escolha o time pela tela Signing & Capabilities do Xcode.** O Xcode grava o Team ID em `Goals.xcodeproj/project.pbxproj`, que é versionado. Se isso já aconteceu, descarte com `git checkout -- Goals.xcodeproj` e use só o `Local.xcconfig`.
4. Ligue o iPhone no Mac pelo cabo e toque em **Confiar**.
5. No iPhone: **Ajustes › Privacidade e Segurança › Modo de Desenvolvedor**, ative e reinicie.
6. No Xcode, escolha o esquema **Goals** e o seu iPhone como destino e rode (⌘R).
7. Na primeira vez o iPhone bloqueia o app: **Ajustes › Geral › VPN e Gerenciamento de Dispositivos**, toque no seu Apple ID e em **Confiar**.

</details>

<details>
<summary><strong>Atualizar sem perder os dados</strong></summary>

<br>

Os dados ficam no iPhone enquanto o app não for apagado. Instalar por cima mantém tudo.

1. Antes de cada atualização, por garantia: **Ajustes › Exportar backup** e salve o arquivo em Arquivos (ou no Mac).
2. Ligue o iPhone, abra o projeto atualizado e rode (⌘R) no aparelho, com o **mesmo** `Config/Local.xcconfig`.
3. **Não apague o app** antes de instalar. Apagar o app apaga os dados.

A assinatura gratuita vale 7 dias: depois disso o app não abre, mas os dados continuam lá. Basta rodar de novo pelo Xcode.

Para reinstalar do zero (outro iPhone, app apagado): instale, toque em **Importar backup** na primeira abertura ou em Ajustes, escolha o arquivo e confirme.

</details>

## Seus dados

Tudo fica no aparelho, em SwiftData. Nenhuma conta, nenhum servidor.

- **Exportar backup** salva `goals-backup-AAAA-MM-DD.json` em Arquivos.
- **Importar backup** valida o arquivo, mostra um resumo e só substitui os dados depois da confirmação. Arquivo inválido não altera nada.
- Antes de cada importação o app guarda sozinho uma cópia do que existia; as 3 últimas ficam em Ajustes para restaurar.
- Quem vem da versão com áreas fixas: as seis áreas viram categorias, com todo o histórico. Antes de migrar, o app guarda `goals-before-v2.json` ao lado do banco, e backups antigos (formato 1) continuam importando.

> Backups nunca devem ser comitados: `goals-backup-*.json` e afins já estão no `.gitignore`.

## Arquitetura

As regras do jogo vivem num pacote Swift puro, separado da interface e da persistência. Um script garante que o motor nunca importe SwiftUI, SwiftData ou UIKit, e os testes dele rodam no macOS em segundos.

```
Goals/                 app SwiftUI
├── Home/              Home e montagem do modelo (HomeBuilder)
├── Categories/        gerenciar, editor, seletor de ícones, sugestões
├── Persistence/       SwiftData: esquemas V1 e V2, migração, GameStore
├── DesignSystem/      tokens da marca e componentes
└── Gallery/           galeria de componentes (só DEBUG)
Packages/Engine/       pacote local em Swift puro, com testes
├── Engine             regras do jogo
└── Backup             formato JSON versionado
GoalsTests/            testes do app (Swift Testing)
GoalsUITests/          teste de interface do uso diário (XCTest)
goals-marca/           ícone, símbolo e SVGs
Config/                xcconfig compartilhado (Local.xcconfig é pessoal)
scripts/               test.sh e checagem de pureza do motor
docs/DECISIONS.md      decisões não óbvias, uma linha cada
```

Destaques: Swift 6 com concorrência estrita, testes em Swift Testing, projeto Xcode sem XcodeGen nem Tuist e nenhuma dependência de terceiros. O porquê de cada escolha está em [docs/DECISIONS.md](docs/DECISIONS.md).

## Testes

```sh
./scripts/test.sh
```

Roda, nesta ordem: a checagem de pureza do motor, os testes do motor no macOS (`swift test`) e todos os testes no simulador (`xcodebuild test`).

- Outro simulador: `DESTINATION='platform=iOS Simulator,name=iPhone Air,OS=latest' ./scripts/test.sh`
- Só o motor e o backup: `swift test --package-path Packages/Engine`

O teste de interface usa banco e preferências próprios (argumento `-uiTestStore`), nunca os dados reais, e leva cerca de 1 minuto e meio. Para salvar as capturas de cada passo:

```sh
TEST_RUNNER_SCREENSHOT_DIR=/caminho/da/pasta xcodebuild test -project Goals.xcodeproj -scheme Goals \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=latest' -only-testing:GoalsUITests
```

<details>
<summary><strong>Galeria e argumentos de DEBUG</strong></summary>

<br>

Em **Product › Scheme › Edit Scheme › Arguments**, adicione `-gallery` seguido da página:

- `tokens` e `components`: cores, tipografia e componentes
- `launch`: a tela de abertura
- `home-low`, `home-medium`, `home-high`, `home-empty`: a Home com dados fictícios
- `celebration-day`, `celebration-milestone`, `celebration-goal`, `celebration-level`, `celebration-many`: cada celebração

Opcionais:

- `-scroll attributes|missions|bottom` abre a Home já rolada até esse ponto
- `-extras open` abre os extras
- `-previewRecovery` abre a tela de recuperação com dados inválidos em memória
- `-previewPendingImport` abre a confirmação de importação com dados fictícios

</details>
