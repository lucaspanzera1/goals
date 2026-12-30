# Projeto: app iOS de metas pessoais gamificado "Goals"

Especificação viva do projeto. Regras alteradas nas revisões estão marcadas com **[E0]** (Etapa 0), **[E1]** (Etapa 1), **[E2]** (Etapa 2), **[E3]** (Etapa 3) **[E4]** (Etapa 4), **[E4.1]** (Etapa 4.1) e **[E5]** (Etapa 5); o histórico fica nas seções 11 a 17 e em `docs/DECISIONS.md`.

Você vai construir, por etapas, um app iOS nativo para iPhone. É de uso pessoal, para um único usuário: eu. Não vai para a App Store, não tem login, não tem backend.

Leia este documento inteiro antes de escrever código.

## 1. O que o app faz

Centraliza minhas metas, das diárias às do ano inteiro, em categorias que eu mesmo crio. **[E4.1]** O app começa vazio e sugere, com um toque: Faculdade, Trabalho, Academia, Leitura, Comida, Peso, Investimento, Sono e Projetos. Transforma cada meta em missões pequenas e devolve um feedback que dá vontade de voltar no dia seguinte.

A sensação de referência é a progressão de um jogo de mundo aberto como GTA: atributos que sobem, missão cumprida com impacto, nível que avança e um "100% completo" no fim. É referência de **sensação**. Não use nome, logo, fonte, som, personagem, texto ou layout de nenhum jogo existente.

Critérios que decidem qualquer dúvida de produto:

1. Registrar o dia inteiro leva no máximo 10 segundos.
2. Um dia ruim nunca destrói semanas de progresso.
3. O número de 100% do ano é honesto: só anda com meta real.

## 2. Minhas metas

Para cada uma, indicar a frequência: diária, dias específicos, semanal, mensal ou única com prazo. Pode haver várias por categoria.

Preenchidas por mim. **Se algo estiver em branco, não invente**: o app deve permitir cadastrar pela interface. Use dados fictícios só em previews, testes e modo demo de DEBUG.

- Faculdade:
- Trabalho:
- Academia:
- Leitura:
- Comida:
- Peso (atual, alvo, prazo):

## 3. Stack e restrições

- Swift, SwiftUI, SwiftData, Swift Charts, WidgetKit, App Intents. Alvo mínimo: iOS 17. Somente iPhone, retrato.
- Sem dependências de terceiros. Se achar que uma é indispensável, pare e pergunte.
- Tudo local e funcionando offline.
- Assumo Apple ID gratuito: a assinatura expira em 7 dias. Não use iCloud nem push remoto. Notificações são locais. Antes de usar App Groups ou HealthKit, confirme que a assinatura disponível aceita a capability; se não aceitar, me avise e siga sem ela.
- Interface em português do Brasil. Código, nomes de tipos e commits em inglês.
- Lógica de jogo em Swift puro, sem importar SwiftUI nem SwiftData, para ser testável isoladamente.
- Meu outro app, `github.com/lucaspanzera1/ai-canvas`, serve de referência para estrutura, hábitos de código e linguagem visual, se você tiver acesso.

## 4. Modelo de domínio

- **[E4.1] Category** (categoria): id estável, nome (até 20 caracteres, único), ícone, ordem e estado (ativa, pausada, arquivada). No máximo 12 não arquivadas. Criar, renomear, trocar o ícone, reordenar, pausar (ex.: Faculdade nas férias) e arquivar. Excluir só sem metas, missões nem registros; arquivar só sem metas ou missões ativas, e a tela explica o motivo. Nenhuma regra depende do nome da categoria.
- **Goal** (meta): categoria, título, início, fim, importância de 1 a 3, estado (ativa, pausada, concluída, arquivada, tirada do ano) e um tipo:
  - **[E0]** Datas padrão: início hoje e fim em 31 de dezembro do ano corrente. Nos últimos 30 dias do ano, o padrão passa a ser de 1º de janeiro a 31 de dezembro do ano seguinte, mas posso escolher começar hoje.
  - `recurring`: atingir um alvo a cada período. Ex.: ler 15 páginas por dia, treinar 4 vezes por semana, terminar 1 livro por mês. Detalhes logo abaixo.
  - `cumulative`: somar até um total. Ex.: 12 livros.
  - `targetValue`: ir de um valor inicial a um alvo. Ex.: peso.
  - `milestones`: etapas com pesos. Ex.: um processo da faculdade.
- **Frequência da meta `recurring`**, escolhida por mim ao criar:
  - Período: **diária**, **dias específicos da semana**, **semanal** ou **mensal**. A semana começa na segunda-feira.
  - Alvo por período: um simples "fiz / não fiz", um número de vezes ou uma quantidade com unidade (páginas, minutos, litros).
  - Registro parcial é aceito: 10 de 15 páginas aparece como 10/15 e pode ser completado depois, no mesmo período.
  - Cada período começa do zero, sem apagar o histórico e sem acumular dívida do anterior.
  - Mudar o alvo ou a frequência vale a partir do próximo período; os anteriores mantêm a regra da época.
  - Ela **gera a própria missão automaticamente**. Nunca preciso cadastrar a mesma coisa duas vezes. **[E0]** A missão gerada tem dificuldade média por padrão, editável na meta.
- **Mission**: ação repetível ou única, ligada a uma categoria e opcionalmente a uma meta. Tem dificuldade (fácil, média, difícil), quantidade com que contribui para a meta. Vem de uma meta `recurring` ou é criada à mão, avulsa ou ligada a uma meta de outro tipo, com a mesma escolha de frequência ou como única.
- **LogEntry**: registro do que aconteceu (missão concluída, valor medido, etapa concluída), com data, `dayKey` e um retrato da dificuldade e da quantidade naquele momento, para que editar uma missão não altere o passado.
- **DayPlan**: as até 3 missões principais escolhidas para um dia. É persistido, para a lista não mudar sozinha durante o dia.

**O histórico de registros é a fonte da verdade.** Atributos, respeito (interno), nível e porcentagem são calculados a partir dele, por funções puras. Assim, desfazer é só remover o registro, e nada fica dessincronizado. Cache é permitido, desde que reconstruível.

O dia vira às 03:00 no horário local (configurável). O relógio é injetado, nunca `Date()` direto na lógica.

## 5. Regras do jogo

Reúna todas as constantes em um único `GameBalance`, inclusive os 80% e as tolerâncias abaixo.

**Atributos** (um por categoria, 0 a 100 por dentro, 0 a 10 na tela)
- Ganho por missão: fácil 1, média 2, difícil 3, multiplicado por `(1 - atual/100)`. No topo fica mais difícil subir.
- **[E0]** Na tela, o valor é arredondado para o inteiro mais próximo: 10/10 aparece a partir de 95.
- **[E0]** Queda: depois de uma tolerância de dias seguidos sem registro na categoria, perde 0,5 por dia. Os dias dentro da tolerância não custam nada; a perda começa no dia seguinte a ela.
- **[E0]** A tolerância é o maior intervalo previsto entre registros da meta `recurring` mais frequente da categoria, com mínimo de 3 dias. Ex.: 1x por semana = 7 dias; 1x por mês = 31. Sem meta `recurring` na categoria, 3 dias.
- Piso: nunca cai abaixo de 50% do maior valor já atingido.
- Categoria pausada não cai.

**Quando uma missão conta como cumprida**
- "Fiz / não fiz" e número de vezes: cada vez registrada é uma missão cumprida, até o alvo do período.
- Quantidade: conta uma única vez, quando o alvo do período é atingido. Registro parcial não dá ganho nem respeito, mas evita a queda do atributo.
- O que passar do alvo fica no histórico, sem ganho extra.
- **[E0]** Registrar um valor (ex.: o peso) conta como missão fácil da categoria da meta, com ganho no máximo uma vez por dia e sem depender do valor registrado. O padrão sugerido é pesagem semanal.

**Respeito** (não tem queda nem penalidade; é bônus e não entra no 100%). **[E4.1]** É só um cálculo interno, que move o nível: a palavra "respeito" e os pontos (`+20`, `+10`) não aparecem na interface.
- Missão fácil 10, média 20, difícil 35.
- **[E0]** Completar todas as missões principais do dia, sejam quantas forem: +15. Não vale com zero missões principais. **[E1]** Exige também pelo menos um registro feito naquele dia, e o bônus vale uma vez por dia.
- Concluir etapa: +100. Concluir meta: +500.
- **[E0]** Desfazer uma ação devolve o respeito dela e pode baixar o nível. Refazer não repete a celebração.
- Respeito total para chegar ao nível `n`: `50 * n * (n - 1)`. Crie títulos originais e bem-humorados em português para os níveis. **[E3]** Títulos do 1 ao 12: Arco emprestado; Flecha torta; Acertou o chão; Acertou a árvore; Acertou a árvore certa; Mira calibrada; De raspão no alvo; Braço firme; Vento a favor; Quase na mosca; Na mosca; Nem precisou mirar.

**[E0] Conclusão de meta `recurring`**
- É concluída quando o prazo termina com pelo menos 80% de cumprimento, e aí entram os +500.
- Encerrar antes é permitido, sem bônus. **[E1]** Ver "Encerrar meta antes de concluir" abaixo.

**[E1] Encerrar meta antes de concluir** (todos os tipos; duas ações diferentes)
- **Arquivar:** continua no 100% do ano, com o progresso congelado. Em metas `recurring`, o cálculo usa todos os períodos planejados até o prazo original, e os posteriores ao arquivamento valem 0. Arquivar cedo nunca pode inflar o número.
- **Tirar do ano:** pede confirmação e remove a meta do 100%, tanto do progresso quanto do peso na média. Mantém histórico, atributos e respeito já ganhos.
- Nenhuma das duas dá os +500, e as duas podem ser desfeitas.

**100% do ano**
- Média do progresso das metas não pausadas e não tiradas do ano, ponderada pela importância. Sempre entre 0 e 100, com uma casa decimal. Sem metas, mostrar um convite para criar a primeira, não "0%" nem erro.
- **[E0]** Quais metas entram em cada ano: metas `recurring` contam em cada ano só com os períodos daquele ano. Os outros tipos contam apenas no ano do prazo, com o progresso total. As demais aparecem em Metas, fora do 100%.
- **[E4]** Aquecimento: meta `recurring` que começa nos últimos 30 dias do ano e termina no ano seguinte não entra no 100% do ano em que começou, só no seguinte, a partir de 1º de janeiro. Até lá, os registros valem respeito e atributos normalmente. Se nenhuma meta conta no ano e há metas aquecendo, a Home mostra "Aquecimento para 2027" e quantos dias faltam, no lugar da porcentagem.
- `cumulative`: soma / total.
- `targetValue`: `(atual - inicial) / (alvo - inicial)`. Deve funcionar para alvo maior ou menor que o inicial e tratar alvo igual ao inicial como dado inválido. Para peso, "atual" é a média das medições dos últimos 7 dias ou, sem nenhuma nesse período, a última medição.
- `recurring`: o **cumprimento** é a média do cumprimento de todos os períodos planejados entre o início e o fim da meta. Cada período vale de 0 a 1 (feito / alvo, no máximo 1); período futuro vale 0. Dias e semanas em pausa saem da conta. Meta criada no meio do ano só conta dali em diante. Semana inicial ou final incompleta tem o alvo proporcional aos dias, com mínimo de 1 para número de vezes. **[E5]** Mês inicial ou final incompleto usa o alvo cheio, sem proporção, e só entra no 100% (como um mês inteiro) se o alvo for batido; se não for, não conta contra.
- **[E0]** `recurring`: o progresso no 100% é `min(1, cumprimento / 0,8)`. Assim, 80% de cumprimento já completa a meta.
- `milestones`: peso das etapas feitas / peso total.
- Mostre também o ritmo esperado para a data: adiantado, no ritmo ou atrasado, em tom neutro. **[E0]** Para `recurring`, o ritmo compara o cumprimento real com 80% dos períodos já passados.

**Missões principais do dia:** no máximo 3. Ordem de escolha: fixadas por mim; as que correm risco de não bater o alvo do período; as da categoria com atributo mais baixo. As outras ficam em "Extras", inclusive metas diárias além da terceira, sempre com a contagem visível para nada sumir. Meta semanal ou mensal já batida sai da lista até o próximo período. Posso trocar qualquer uma.

**Tom:** sem culpa, sem "você falhou", sem sequência que zera. Em metas de peso, valorize a constância do registro e a tendência; não comemore nem critique a variação de um dia e não crie contagem de calorias.

## 6. Direção visual: monocromática

Mesma linguagem do AI Canvas. **Este é o ponto de partida**: vou discutir e ajustar o visual com você na Etapa 3, então mantenha cores, cantos, espaçamentos e fontes centralizados em tokens, fáceis de trocar.

- **Paleta:** só preto, branco e cinzas. Sem cor por categoria e sem degradê. Tema claro e escuro, seguindo o sistema.
- **Forma:** cantos retos e linhas de 1 pt. Sem sombra, brilho ou desfoque. A hierarquia vem de contraste, tamanho e espaço.
- **Tipografia:** fonte do sistema no texto comum; monoespaçada nos números e nos rótulos curtos, estes em caixa alta (`SEMANA 02`, `ATRIBUTOS`).
- **Atributos:** barras de 10 segmentos, com o valor ao lado (`4/10`). **[E4]** O segmento atual é preenchido na proporção do valor interno (2 de 100 = 20% do primeiro segmento); o número continua inteiro; a partir de 95 a barra aparece cheia, junto com o 10/10. O VoiceOver lê o valor com uma casa decimal.
- **Categorias:** diferenciadas por nome e ícone, nunca por cor. **[E4.1]** Ícones: cerca de 60 SF Symbols de contorno do iOS 17, em grupos (estudo, trabalho, corpo, comida, dinheiro, casa, lazer, pessoas), com busca em português e nome para o VoiceOver. Sem emoji. Ícone desconhecido vindo de um backup vira um ícone padrão.
- **[E4.1] Dinheiro:** a unidade R$ vem antes do número, no formato brasileiro. **[E5]** Sem centavos quando o valor é inteiro (R$ 1.500, "R$ 0 de R$ 300"); com centavos só quando há fração (R$ 29,03).

**[E2] Marca**
- O app se chama **Goals**. Os arquivos da marca ficam em `goals-marca/` (símbolo de arco e flecha, versões horizontal e vertical, ícone).
- `GoalsMark` é usado como template: preto no tema claro, branco no escuro. Até 32 pt, usar `goals-marca/svg/simbolo-pequeno-preto.svg`.
- Abertura: símbolo centralizado, sem animação.
- Tokens de cor: `#0A0A0A`, `#5C5C5C`, `#D9D9D9`, `#FFFFFF`. SF Pro no texto, SF Mono nos números e rótulos. Cantos retos.
- **[E3]** Segmento vazio: contorno de 1 pt em `#5C5C5C` no claro e `#D9D9D9` no escuro. O valor da barra tem largura fixa (a de `10/10`), para todas as barras terem o mesmo tamanho.
- **[E3]** O número grande do ano usa SF Pro com `monospacedDigit`, não SF Mono, para a vírgula não ficar solta.
- Única exceção à paleta: o vermelho padrão do iOS em ações destrutivas (ex.: "Substituir" ao importar).

**[E2] Elemento principal: os atributos.** As barras de atributos, de 10 segmentos cada, com nome, ícone e valor (`4/10`), são o centro da Home, logo abaixo do 100% do ano. Tocar em uma barra abre a categoria. **[E4.1]** Até 6 categorias aparecem todas; com mais, as 5 primeiras na minha ordem e "Ver todas".

**Momento "missão cumprida"**
- Missão comum: a missão fica com as cores invertidas, vibração, a barra da categoria se atualiza. **[E4.1]** Sem pontos de respeito na tela. Até 0,8 s e sem bloquear o toque.
- Dia completo, etapa ou meta concluída, subida de nível: tela cheia com as cores invertidas em relação ao tema, tipografia grande e som curto original. Fecha com um toque ou sozinha após 2,5 s.
- Se vários eventos ocorrerem juntos, mostre uma única celebração, a mais importante, listando as demais.
- Som desligável e respeitando o modo silencioso.
- **[E5]** O que já foi celebrado fica guardado: desfazer não apaga essa memória, então refazer não celebra de novo, nem depois de fechar o app. Na primeira abertura com celebrações e depois de importar um backup, o histórico existente não é celebrado. Nível só é celebrado acima do maior já alcançado. A celebração espera as folhas abertas fecharem. Com VoiceOver ligado, ela só fecha com um toque.

**Acessibilidade:** VoiceOver em tudo, inclusive nas barras de atributos; Dynamic Type sem corte (**[E3]** com texto grande, mais espaço entre uma categoria e outra do que entre o nome e a própria barra; nas missões, a caixa alinha com a primeira linha do título, e categoria e progresso com o início do título); Reduzir Movimento troca animação por fade; cor nunca é a única informação; alvo de toque mínimo de 44 pt.

## 7. Telas

1. **Home:** **[E2]** nesta ordem: símbolo pequeno com "Goals" e a data; 100% do ano grande, com nível ao lado (**[E4.1]** título do nível e uma barra fina até o próximo); barras de atributos (**[E4.1]** até 6, ou 5 e "Ver todas") de 10 segmentos; missões do dia (a concluída fica com as cores invertidas), extras recolhidos. **[E3]** "Nova meta" é um "+" no cabeçalho (toque de 44 pt, rótulo "Nova meta" no VoiceOver); o botão grande só aparece no estado vazio. As 3 missões e a linha "Extras" recolhida cabem sem rolar no iPhone 17 com texto padrão. **[E4.1]** Missão "fiz / não fiz" não mostra nada à direita até ser feita e, concluída, `Feita`; quantidades e vezes por período mostram o progresso. Concluir com um toque e desfazer com outro. Meta com quantidade mostra o progresso do período (`10/15 páginas`): um toque completa o que falta, e segurar permite informar outro valor.
2. **Metas:** lista por categoria, com progresso e ritmo, e filtro por diárias, semanais, mensais e com prazo.
3. **Detalhe da categoria/meta:** histórico, gráfico, etapas, registro de valor, edição, pausa.
4. **Criar/editar meta e missão:** poucos campos por vez, com padrões prontos por sugestão de categoria. **[E4.1]** O primeiro passo de "Nova meta" lista as categorias e termina em "Nova categoria"; depois de criar, o fluxo segue direto para a meta. Categoria inventada usa padrões neutros: toda semana, fiz / não fiz. Na meta de valor, "Usar a média dos últimos 7 dias", "Lembrete toda semana" e o nome da missão de registro são opções, já marcadas na sugestão Peso ("Registrar peso"). A frequência é uma das primeiras escolhas ao criar a meta: Todo dia, Dias específicos, Toda semana, Todo mês ou Com prazo. **[E4]** Voltar à esquerda, fechar (X) à direita, título centralizado; o botão principal fica fixo no rodapé, dentro da área segura; teclado numérico com "OK", e rolar a tela fecha o teclado. Semana ou mês incompleto explica o alvo reduzido na edição e no menu da missão ("Semana curta: 3 em vez de 4").
5. **Semana:** o que subiu, o que caiu, o melhor momento e até 1 foco para a próxima.
6. **Ajustes:** virada do dia, sons, vibração, notificações, exportar e importar backup.

Toda tela tem estado vazio e estado de erro úteis.

## 8. Forma de trabalho

- Antes de começar, inspecione o ambiente: Xcode, simuladores, repositório existente. Se já houver código, respeite-o. **Sem Xcode, não diga que compilou ou testou**: diga claramente o que não pôde verificar.
- Faça **uma etapa por vez**, em ordem. No fim de cada uma: compile, rode os testes, confira as telas alteradas no simulador com captura, faça os commits e **pare para a minha aprovação**, com um resumo curto: o que mudou, o que foi verificado, o que ficou pendente e como eu testo.
- Commits pequenos e coesos, no padrão Conventional Commits (ex.: `feat(missions): add undo for completed missions`). Todo commit compila. Não junte refatoração com funcionalidade.
- Pode criar o repositório local e comitar. **Não faça push, não reescreva histórico e não apague dados sem me perguntar.**
- Nunca comite segredos, meu Team ID, dados pessoais ou backups exportados.
- Mantenha um `README.md` (como rodar) e um `docs/DECISIONS.md` (decisões não óbvias, uma linha cada).
- Dúvida reversível: escolha, anote em `DECISIONS.md` e siga. Dúvida que afeta dados salvos, regras do jogo ou escopo: pergunte.
- Não adiante funcionalidades de etapas futuras.

## 9. Etapas

### Etapa 0: Fundação
Projeto, `.gitignore`, alvos de app e testes, estrutura de pastas, README. Apresente um plano curto e aponte qualquer contradição neste documento.
**Pronto quando:** o app vazio abre no simulador e os testes rodam.

### Etapa 1: Motor do jogo
Domínio e regras da seção 5 em Swift puro, com testes.
**Pronto quando:** há testes para ganho, queda, piso, pausa, desfazer, os quatro tipos de meta, alvo menor que o inicial, metas diárias, de dias específicos, semanais e mensais, registro parcial, período acima do alvo, mudança de alvo no meio do período, meta criada no meio do ano, nenhuma meta, virada às 03:00 e virada de ano. **[E0]** Também para as regras das seções 11 e 12.

### Etapa 2: Persistência e backup
SwiftData com esquema versionado e exportação/importação em JSON versionado. O backup vem cedo porque posso precisar reinstalar o app. **[E1]** O backup preserva metas arquivadas e tiradas do ano, pausas, planos do dia e o histórico de mudanças de alvo e frequência.
**Pronto quando:** exportar, apagar tudo e importar devolve o mesmo estado, comprovado por teste. Arquivo inválido não altera nada. Importar pede confirmação antes de substituir dados.

### Etapa 3: Identidade visual
**[E2]** Tokens, componentes básicos e uma galeria só em DEBUG, com uma Home estática de dados fictícios.
**Pronto quando:** eu aprovar as capturas do ícone, da abertura e da Home nos temas claro e escuro, com atributos baixos, médios e altos, e também com o texto do sistema em tamanho grande. **Não siga sem essa aprovação.**

### Etapa 4: Uso diário (fim do MVP)
Home, criar/editar metas e missões, concluir, desfazer, primeira abertura e Ajustes com backup.
**Pronto quando:** consigo criar uma meta diária, uma semanal e uma com prazo, ver as missões geradas sozinhas, concluir uma, fechar o app e reabrir com tudo salvo. Com o app aberto, marcar 3 missões exige 3 toques.

### Etapa 5: Celebração
Momentos da seção 6, vibração, som, níveis.
**Pronto quando:** cada tipo de celebração funciona, inclusive com Reduzir Movimento, e eventos simultâneos geram só uma.

### Etapa 6: Progresso
Detalhes, gráficos, ritmo e resumo semanal.
**Pronto quando:** os números das telas batem com os do motor e as telas funcionam com zero, um e muitos registros.

### Etapa 7: Fora do app
Widget pequeno e médio com missões marcáveis e notificações locais: no máximo uma por dia mais o resumo de domingo, em horários que eu escolho.
**Pronto quando:** marcar no widget atualiza o app e vice-versa, sem registro duplicado. **[E0]** Antes de começar, confirmar no Xcode se a conta gratuita aceita App Groups.

### Etapa 8: Saúde (opcional, pergunte antes)
Leitura de treinos e peso pelo HealthKit, somente leitura e sem duplicar registros manuais.
**Pronto quando:** o app continua funcionando por completo com a permissão negada.

**Fora de escopo:** login, servidor, ranking, amigos, loja, anúncios, iPad, Apple Watch e IA.

## 10. Estado

Etapa 0 aprovada em 2026-12-29. Etapa 1 aprovada em 2026-12-29, com os ajustes da seção 12. Etapa 2 aprovada em 2026-12-29, com os ajustes da seção 13. Etapa 3 aprovada em 2026-12-29, com os ajustes da seção 14. Etapa 4 aprovada em 2026-12-29, com os ajustes da seção 15. Etapa 4.1 (categorias, seção 16) aprovada em 2026-12-29. Etapa 5 (celebração, seção 17) aprovada em 2026-12-29, com os ajustes da seção 18.

## 11. Regras acordadas na revisão da Etapa 0 (2026-12-29)

1. Datas padrão: nos últimos 30 dias do ano, início em 1º de janeiro e fim em 31 de dezembro do ano seguinte; posso escolher começar hoje.
2. Escopo do 100%: `recurring` conta em cada ano só com os períodos daquele ano; os outros tipos contam só no ano do prazo, com o progresso total.
3. Conclusão de `recurring`: prazo encerrado com cumprimento ≥ 80% dá +500. Encerrar antes arquiva sem bônus.
4. Missão gerada por meta: dificuldade média por padrão.
5. Respeito não tem queda nem penalidade; desfazer devolve o respeito e pode baixar o nível; refazer não repete a celebração.
6. Atributo na tela arredondado para o inteiro mais próximo (10/10 a partir de 95).
7. Tolerância da queda: maior intervalo previsto entre registros da meta `recurring` mais frequente da área, mínimo de 3 dias; sem meta `recurring`, 3 dias. A perda começa no dia seguinte à tolerância.
8. Pesagem é missão fácil da área Peso, com ganho no máximo uma vez por dia e independente do valor; padrão sugerido: semanal.
9. Bônus de dia completo: todas as missões principais, quantas forem; não vale com zero.
10. Progresso de `recurring` no 100%: `min(1, cumprimento / 0,8)`; o ritmo compara o cumprimento real com 80% dos períodos já passados.

## 12. Ajustes da revisão da Etapa 1 (2026-12-29)

1. Encerrar meta antes de concluir, para todos os tipos, tem duas ações:
   - **Arquivar:** continua no 100% com o progresso congelado; em `recurring`, os períodos planejados vão até o prazo original e os posteriores ao arquivamento valem 0.
   - **Tirar do ano:** com confirmação, sai do 100% (progresso e peso), mantendo histórico, atributos e respeito já ganhos.
   - Nenhuma dá os +500; as duas podem ser desfeitas.
2. Dia completo exige também pelo menos um registro feito naquele dia; o bônus vale uma vez por dia.
3. As demais decisões da Etapa 1 foram aceitas.

## 13. Ajustes da revisão da Etapa 2 (2026-12-29)

1. Proteção dos dados: se a validação falhar ao abrir, o banco nunca é apagado nem substituído; uma tela de recuperação explica o problema e permite exportar os dados brutos ou importar um backup. Antes de cada importação que substitui dados, o app guarda sozinho uma cópia do estado atual em formato de backup (as 3 últimas, restauráveis); se a cópia falhar, a importação não acontece.
2. Marca: o app passa a se chamar Goals (ver "Marca" na seção 6). Bundle ID e local do banco não mudam sem consulta. Backups feitos antes da troca de nome continuam importando.
3. As barras de atributos passam a ser o elemento principal da Home, da celebração e da acessibilidade.

## 14. Ajustes da revisão da Etapa 3 (2026-12-29)

1. Ícones da tela de início conferidos nas versões escura e tingida.
2. "Nova meta" vira um "+" no cabeçalho; o botão grande fica só no estado vazio; 3 missões e "Extras" recolhido cabem sem rolar no iPhone 17.
3. Contorno dos segmentos vazios: `#5C5C5C` no claro e `#D9D9D9` no escuro.
4. Largura fixa para o valor das barras (`10/10`).
5. Número grande do ano em SF Pro com `monospacedDigit`.
6. Missão "fiz / não fiz" mostra o respeito (`+20`) e, concluída, `Feita`.
7. Texto grande: espaçamento entre áreas maior que entre nome e barra; alinhamento da caixa e dos textos nas missões.
8. Títulos de nível do tema arco e flecha (seção 5).

## 15. Ajustes da revisão da Etapa 4 (2026-12-29)

1. Aquecimento para metas `recurring` que começam nos últimos 30 dias do ano e terminam no seguinte (seção 5), com teste da virada de 31/12 para 1º/1, inclusive com o dia virando às 03:00.
2. Barras de atributo preenchidas na proporção do valor interno; cheias a partir de 95; VoiceOver com uma casa decimal (seção 6).
3. Semana ou mês incompleto: alvo reduzido explicado na edição e no menu da missão.
4. Formulário de meta: navegação (voltar à esquerda, X à direita, título no centro), botão fixo no rodapé dentro da área segura, "OK" no teclado numérico e rolagem que fecha o teclado.
5. `Config/Local.xcconfig` está no `.gitignore` e nunca foi comitado (conferido no histórico inteiro).

## 16. Etapa 4.1: categorias (2026-12-29)

1. Categorias criadas por mim substituem as seis áreas fixas, que saem do código; na interface, "área" vira "categoria" (seção 4).
2. Seletor de ícones com cerca de 60 SF Symbols em grupos, busca em português, nome para o VoiceOver e ícone padrão para ícone desconhecido (seção 6).
3. Nada depende do nome da categoria: média de 7 dias, lembrete semanal e "Registrar peso" são opções da meta de valor (seção 7).
4. Dinheiro: R$ antes do número, formato brasileiro, ex.: "aportar R$ 300 por mês" ou "juntar R$ 5.000".
5. Home: até 6 categorias; com mais, as 5 primeiras e "Ver todas"; as 3 missões e "Extras" continuam na primeira tela.
6. Respeito sai da interface; fica o nível, com título e barra fina até o próximo (seção 5).
7. Dados: esquema SwiftData V2 com migração da V1 e backup formato 2, que ainda importa o formato 1. As seis áreas antigas viram categorias sem perder nada; testado a partir de um banco e de um backup V1 reais (100% do ano, atributos e nível iguais antes e depois).

## 17. Etapa 5: celebração (2026-12-29)

1. Missão comum: linha invertida, vibração curta e barra da categoria animada (sem movimento com Reduzir Movimento). Nada bloqueia o próximo toque.
2. Dia completo, etapa, meta concluída e novo nível: uma tela cheia invertida, com a mais importante em destaque (nível > meta > etapa > dia) e as outras em "Também". Fecha com um toque ou sozinha após 2,5 s; Reduzir Movimento troca a escala por fade.
3. Som curto original, sintetizado no app, que segue a chave de silêncio. Som e vibração desligáveis em Ajustes.
4. Sem pontos de respeito na celebração: só nível, título do nível e o que foi feito.

## 18. Ajustes da revisão da Etapa 5 (2026-12-29)

1. Mês inicial ou final incompleto: alvo cheio; entra no 100% só se batido, sem contar contra. Semanas continuam proporcionais (seção 5).
2. Dinheiro sem centavos quando o valor é inteiro ("R$ 0 de R$ 300"), em uma linha só com texto padrão.
