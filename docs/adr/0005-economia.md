# ADR 0005: economia (DP, nível, pacotes e anti-farm)

- **Data:** 07/11/2026
- **Situação:** aceita (GXP-8; nível, chances e missões no GXP-22). O código entra na F4; os valores do jogo vêm do GXP-6.

## Contexto

O escopo (3.4 e 3.5) define a economia: o jogador ganha DP no fim de cada duelo pela soma
dos bônus do Anexo A, sobe de nível, cumpre desafios e gasta DP em pacotes. Os módulos e as
tabelas estão no escopo (5.2 e 5.7): `Economy::Ledger`, `BonusCalculator`, `Level`,
`Challenges`, `AntiFarm`, `Shop::Purchase`, `Shop::Draw`, `Shop::Converter`,
`dp_transactions` e `pack_openings`.

O que pode dar errado: pagar o mesmo duelo duas vezes (requisição repetida, clique duplo),
saldo negativo com duas compras ao mesmo tempo, sorteio que dá para prever ou manipular, e
farm de DP entre contas combinadas.

## Decisão

1. **Razão de DP imutável.** Toda mudança é uma linha nova em `dp_transactions`: jogador,
   motivo (`reason`), valor (`amount`, inteiro: positivo é crédito, negativo é débito),
   saldo depois do lançamento (`balance_after`), `ref` polimórfica (partida, abertura de
   pacote, ajuste do admin), chave de idempotência (`key`) e, no ajuste do admin, uma nota
   (`note`). Nada de `UPDATE` ou `DELETE`; o model é só leitura depois
   de criado. O saldo é o `balance_after` da última linha do jogador. A exclusão da conta
   (LGPD) apaga as linhas junto com o jogador.
2. **Lançamento atômico.** `Economy::Ledger` trava a linha do jogador (`SELECT … FOR
   UPDATE`), lê o último saldo, recusa débito que deixaria o saldo negativo
   (`Economy::Ledger::InsufficientBalance`) e grava a linha. Quem chama (compra, fim de duelo) faz o
   resto na mesma transação: tudo entra junto ou nada entra.
3. **Idempotência pela chave.** Índice único em (jogador, `key`). Repetir a chave devolve
   o lançamento que já existe, sem cobrar nem pagar de novo. Fim de duelo: `partida:{id}`.
   Compra e conversão: o front manda uma chave (UUID) no corpo do pedido. Desde o GXP-162, a
   mesma chave vale até a resposta chegar: se a rede cai no meio (o servidor pode ter feito a
   compra), "tentar de novo" e o segundo toque mandam a mesma chave e recebem a mesma compra.
   A chave só muda depois de uma resposta do servidor ou se o pedido mudar (outro pacote, outra
   escolha de repetidas).
4. **Bônus por função pura.** `BonusCalculator` recebe as estatísticas do duelo e a tabela
   do Anexo A (seed YAML) e devolve as linhas (bônus, vezes, DP) e o total. Não lê banco
   nem relógio. A tela de resultado mostra as linhas; o total vira um lançamento só.
5. **Anti-farm também puro**, aplicado depois do bônus e antes do crédito, com os valores
   do admin (padrões do escopo, 3.5):
   - duelo com menos de 3 turnos ou menos de 1 minuto paga só 10 DP, a não ser que conclua
     um desafio novo (cada desafio só conta uma vez, então não dá para farmar);
   - teto diário para o DP vindo de duelos (50.000).
   O "dia" é o de São Paulo (`America/Sao_Paulo`). O resultado traz o motivo de cada corte,
   e a tela mostra. Até 20/11/2026 havia também o corte contra o mesmo oponente no dia
   (100%, 50%, 25% e depois 0) e a metade do teto (então 3.000) nas contas com menos de 7
   dias; saíram porque o projeto é para jogar com a família e os amigos, sempre os mesmos.
6. **Nível:** a fonte não traz a regra do jogo, e o Pedro pediu uma inspirada nele (Anexo
   C, 07/11/2026). O nível acompanha o DP ganho em duelos, do 1 ao 99, e desde o GXP-454
   (28/12/2026) cada um pede 100 DP a mais que o anterior: sair do nível N custa
   1.000 + 100 × N DP (`Economy::Level.cost`) e paga 10% disso (`prize`), que não contam para o
   próximo. Os DP contam a partir do nível atual: `users.level_started_dp` guarda o `dp_earned` de
   quando ele começou, com a linha do jogador travada (`with_lock`, GXP-221). `dp_earned` soma os
   créditos, menos o do próprio nível, o do desafio, o do código e o do admin.
   O ritmo é o que o Pedro escolheu em 06/12/2026, quando chegou ao 99 rápido demais: o nível 50
   em uns 100 duelos. O custo já foi de 1.000, de 300 e de 1.200 DP, sempre igual em todos os
   níveis; a história está na seção "O ritmo do nível", no fim.
7. **Sorteio só no servidor, com semente gravada.** `Shop::Purchase` gera a semente com
   `SecureRandom`, o `Shop::Draw` sorteia com `Random.new(semente)`, e a semente e as cartas
   ficam em `pack_openings`. A mesma semente dá as mesmas cartas, o que permite testar e auditar. A
   fonte não traz as chances do jogo, então cada carta do pacote sorteia primeiro a
   raridade, com os pesos comum 75, rara 18, super rara 5 e ultra rara 2 (padrão, no
   admin), só entre as raridades que o pacote tem, e depois uma carta dessa raridade.
   A última carta de cada pacote é a de raridade aumentada, como no jogo: sorteia só entre
   rara, super rara e ultra rara (18, 5 e 2), quando o pacote tem alguma, e vem marcada
   (`rare_slot`) para a abertura avisar (pedido do Pedro em 21/11/2026; GXP-108).
   Comprar 1 ou 10 pacotes é uma transação só, com uma chave.
8. **Conversor** (`Shop::Converter`): uma transação, com o sorteio do mesmo jeito (semente
   gravada). Nunca consome a cópia que um deck usa sem cópia sobrando (escopo, 3.4).
9. **Missões** (`backend/db/seeds/missoes.yml`, Anexo C): liberam os 8 pacotes que no
   jogo dependiam de minigame, torneio ou história e as 18 cartas que só saíam por
   download ou minigame. Desde o GXP-461 cada época tem os campeonatos dela. Cada missão é avaliada no fim do duelo, como os desafios, e os
   números ficam no admin.
10. **Nenhum valor inventado.** Preços, bônus e grupos do conversor vêm dos dados do GXP-6,
    com fonte. O que é decisão do projeto (chances, regra de nível, missões) está marcado
    como tal e fica no admin. Os preços que a medição de 28/12/2026 mudou estão no
    `pacotes_por_epoca.yml`; o `pacotes.yml` guarda os do jogo.

## Como ficou na F4 (GXP-85, 15/11/2026)

- **Razão:** `dp_transactions` (`Economy::Ledger`), com o jogador travado em cada lançamento,
  chave única por jogador (`partida:ID`, `nivel:N`) e débito que deixaria o saldo negativo
  recusado. O saldo é o `balance_after` da última linha; `users.dp_earned` soma só os créditos.
- **Bônus do fim do duelo** (`Economy::BonusCalculator`, sem banco nem relógio): nível (2 ×
  nível), derrota (10), empate (50), turnos (2 por turno na vitória, 1 nos outros casos),
  vitória em rede (50), duelista (90 × faixa do oponente, 1 a 10, só na vitória, como no jogo)
  e as formas de vencer que saem da mesa no fim: oponente sem cartas (20), até 5 turnos (10),
  no turno do oponente (20), PV abaixo de 1.000 (20) e de 100 (100), acima de 20.000 (100),
  exatamente 5.730 (573), deck com menos de 10 (20) e vazio (100), Exodia (50), Contagem Final
  (50), Quadro do Destino (100) e Último Turno (50). As formas de vencer só contam quando o
  duelo acabou na engine: desistência e tempo não valem. Os que precisam das estatísticas do
  duelo inteiro (dano, destruições, invocações...) estão no item das estatísticas, abaixo.
- **Estatísticas do duelo** (GXP-87, `Duel::Stats`): a cada jogada, as mensagens da engine
  viram contas por time em `matches.stats` (dano de batalha, de efeito, direto e refletido;
  invocações Normal, Virada, Especial, de Tributo, de Fusão e de Ritual; magias e armadilhas
  ativadas; cartas destruídas, removidas, descartadas e devolvidas; corrente; marcadores de
  magia; União; moeda; maior ATK). O robô de duelos confere, no fim de cada duelo, que o PV
  contado bate com o da engine. Com elas entram os bônus 14, 19 e 24 a 50 do Anexo A, o golpe
  final de Skull Servant (57) e os de invocar ou usar certas cartas (58 a 82, pelo nome no
  catálogo). O uso de cartas (24 a 31) vale em qualquer vitória; os feitos (32 a 36 e 40 a 50),
  ganhando ou não.
  - **Quem fez:** a engine não diz de quem é o efeito que destruiu, removeu ou descartou uma
    carta. Vale o dono do elo da corrente que está resolvendo; fora de corrente, o oponente do
    dono da carta. Só contam cartas do oponente.
  - **Magia ou armadilha ativada** é a carta que acabou de ser virada para cima (da mão ou
    baixada) e entrou na corrente; o efeito de uma carta que já estava aberta não conta.
  - **Moeda:** acerto é cair o lado que o jogador disse; na carta que não pergunta, cara. O
    dado não entra (a fonte não diz o que é ganhar no dado).
  - **Épocas novas** (GXP-453, 28/12/2026): Sincro, Xyz e Pêndulo pagam 4 DP cada, como a Fusão.
    A Invocação-Pêndulo conta uma vez, por mais monstros que traga: a engine mostra as duas
    escalas logo antes dela, e é isso que `Duel::Stats` procura. Toda carta do catálogo que vence
    o duelo sozinha tem bônus: 50, ou 100 quando pede vários turnos, como a Tábua do Destino. As
    listas de "invocou" e "usou" ganharam cartas do 5D's, do ZEXAL e do Arc-V na mesma faixa das
    antigas. Nenhum valor que já existia mudou.
  - **Fora, por falta de regra na fonte:** "nenhuma zona de monstro livre para o oponente"
    (51), "carta-chave do oponente" (52) e o "New Bonus" (83). Os de Tag e Match (07, 09 e 16)
    saíram com o duelo em dupla (20/11/2026) e a melhor de 3 (22/11/2026).
- **Prêmios do Duel Project** (20/11/2026, `BonusCalculator::DUEL_PRIZE` e `WIN_PRIZE`): 300 DP
  para todo duelo que não é curto e mais 200 para quem vence, nas primeiras linhas do
  resultado. Antes, a derrota pagava uns 20 a 30 DP, menos que o pacote mais barato; agora
  quem perde leva uns 400 (uns quatro pacotes) e quem vence, uns 900. Os valores do jogo de
  referência continuam iguais, nas linhas seguintes.
- **Anti-farm** (`Economy::AntiFarm`): duelo com menos de 3 turnos ou de 1 minuto paga só 10
  DP; teto de 50.000 DP por dia em duelos (fuso de São Paulo). Os valores mudam no admin
  (GXP-169). Em 06/12/2026 (GXP-208) o teto subiu de 15.000 para 50.000, o duelo curto caiu
  de 2 para 1 minuto (a jogada do computador ficou mais lenta: 1 s por passo) e o duelo curto
  que conclui um desafio novo deixou de ser cortado. Uma migração levou para os padrões novos
  só o que ainda estava nos antigos.
- **Nível:** 1.000 + 100 × N DP ganhos em duelos a partir do nível atual; cada nível novo paga 10%
  do que pediu, que não conta para o próximo (senão um nível puxaria o outro). O resultado do duelo
  diz todo pacote que abriu nele, por nível, vitória, missão ou desafio (`Shop::NewPacks` compara a loja
  de antes com a de depois).
- **Desafios** (GXP-88, `Economy::Challenges`): os 104 do jogo, com o texto em português e a
  condição de cada um, conferidos no fim do duelo com as estatísticas e com o deck usado
  (`user_challenges` guarda os concluídos; cada um conta uma vez). Cada desafio concluído paga
  2 DP em todo duelo (bônus 03) e, na hora, o prêmio da dificuldade dele (a seção da economia
  medida, no fim). Decisões: "vencer" é vencer na engine (desistência e tempo não
  concluem desafio, senão dois amigos trocariam desistências); os de contagem (1 a 24 e a
  moeda) valem ganhando ou não; "deck" é o Deck Principal, a não ser quando o desafio fala do
  Extra; "só com monstros de..." pede pelo menos um monstro; o deck de 80 cartas do original
  virou o de 60, o máximo aqui. Dois ficam sem condição e fora da página: os de Match (25 e
  38), que saíram com a melhor de 3 (22/11/2026, GXP-125; os outros mantêm o número). O da
  trava de Yata-Garasu (39) ficou como "Em breve" até 28/12/2026, porque a fonte não diz como o
  jogo reconhece; hoje vale vencer depois de deixar o oponente 3 turnos sem comprar com o
  efeito dele (`yata_turns` em `Duel::Stats`). Todo desafio que aparece dá para concluir. A
  página `/desafios` mostra o progresso.
  Desde o GXP-210 (13/12/2026), as contagens cabem num duelo com deck de 40 cartas e 8.000 PV
  (o oponente costuma ter uns 20 monstros e a mão tem 5 cartas): dano de batalha devolvido
  2.000, ataques diretos 10.000, dano 20.000, destruídos em batalha e por efeito 10, removidos
  5, Invocações-Normal 7, Virada 5, Fusão 3, Ritual 2 e Especiais 10, fichas 8, União 3,
  magias 12, rápidas no turno do oponente 3, armadilhas 6, negações e controle tomado 3,
  corrente de 4 elos, marcadores 6, descartes 6, PV recuperados 8.000 e a moeda 5 vezes
  seguidas; os números de cada desafio e quem já concluiu não mudaram. O texto de cada desafio
  sai do número da constante (`COUNTS`, `BIG_DAMAGE`, `FAST_WINS`, `COIN_STREAK` e os
  ajudantes de nível e de ATK): nenhum número fica escrito em dois lugares.
- **Missões e desafios difíceis demais** (GXP-448, 28/12/2026, a pedido do Pedro: "as muito
  difíceis deveriam ser repensadas também, pois temos pacotes que só liberam baseando-se em
  missões concluídas, e nem são pacotes super bons"). A medição: cada desafio de carta ou de
  contagem ganhou um deck feito só para ele (o 4, cinco decks de ataque), jogado por um roteiro
  simples com sorte normal, em 24 a 200 duelos. Difícil demais é o que pede mais de 20 duelos,
  em média:

  | Desafio | Antes | Agora | Concluíram antes | Concluem agora |
  | --- | --- | --- | --- | --- |
  | 4 | 20.000 de dano | 15.000 | 4 de 200 | 19 de 200 |
  | 33 | vencer em 3 turnos | em 4 | 2 de 80 | 4 de 80 |
  | 40 | as 7 cartas da série XYZ | o XYZ - Dragão Canhão | 0 de 24 | 12 de 24 |
  | 45 | as três Bestas Sagradas | duas diferentes | 1 de 24 | 7 de 24 |
  | 52 | usar a Combinação, com os cinco Escorpiões em campo | invocar os cinco no mesmo duelo | 1 de 24 | 18 de 48 |
  | 53 | usar a Retirada, com os cinco em campo | usar a Junção | 0 de 24 | 10 de 24 |
  | 208 | vencer o Yugi em 3 turnos | em 10 | 0 de 83 | 10 de 83 |

  A Retirada do Escorpião das Trevas ainda só saía em pacotes que pediam todos os desafios.
  Quem já tinha concluído continua com o desafio.
- **O que os pacotes de missão pedem** (GXP-448): a força média das cartas dos pacotes que saem
  por missão ou por desafios fica abaixo da dos que saem por nível, dia, porcentagem ou
  vitória. O esforço passou a caber no valor. Um pacote de nível 27 custa uns 31 duelos e o de
  nível 50, uns 58.

  | Pacotes | Antes | Agora |
  | --- | --- | --- |
  | Fonte de Vida (e o da Dona Dorothy, de onde ele saiu) | todos os desafios | 10 desafios |
  | Pacote do Campeão | código ou todos | código ou 20 |
  | Uma Queda por Você | código ou todos | código ou 30 |
  | Bandeira da Academia 2 | nível 50, 90% das cartas ou todos | nível 50, 90% ou 40 |
  | os do Torneio Rá Amarelo | 30 vitórias | 20 |
  | os do Torneio Obelisco Azul | 60 vitórias | 30 |
  | Lendas de Volta (Varrida) | vencer o Yugi em 5 turnos com um deck do Arc-V | vencer alguém do DM em 7 |

  A Varrida antiga não saiu nenhuma vez em 43 duelos do deck inicial do Arc-V contra o Yugi, o
  último da trilha; a nova sai em 1 de cada 7 contra os primeiros. O Torneio Slifer (10
  vitórias), o campeonato de domingo e as outras missões ficam como estavam: a conta nova
  cumpre cada uma em 5 a 14 duelos. Uma migração deu os torneios a quem já tinha passado da
  conta nova. O "duelo curto" do admin vai até 7 turnos, senão a Varrida nunca contaria.
- **Loja** (GXP-86): `GET /api/shop` traz o saldo, o nível e cada pacote com a dica de como
  liberar (`Shop::Availability`, pelo `disponibilidade.yml`; a dica nunca mostra o código, e
  o catálogo público não traz as regras) e, desde o GXP-133, o `progress`: quanto do caminho
  o jogador já fez, de 0 a 99, para a barra da prateleira (nível, porcentagem da coleção ou
  desafios; com várias regras, a mais adiantada; missão e código não têm barra). A capa do
  pacote vem do catálogo (`cover` em `/api/packs`): a carta mais rara dele que tem imagem,
  sem repetir a capa de um pacote anterior (GXP-140). `POST /api/shop/purchases` (1 ou 10
  pacotes, com a chave da compra) roda numa transação: jogador travado, pacote liberado,
  débito no razão (`compra:CHAVE`), sorteio (`Shop::Draw`: pesos 75, 18, 5 e 2 entre as
  raridades que o pacote tem) com a semente gravada em `pack_openings` e as cartas na coleção.
  A mesma chave devolve a mesma compra, sem cobrar de novo. A carta "nova" é a que o jogador
  ainda não tinha (só a primeira cópia dela na compra). O pacote liberado que o jogador ainda
  não viu na prateleira aparece com o selo "Novo" (`users.seen_pack_ids`); abrir a loja
  manda `POST /api/shop/seen`, e o selo some na visita seguinte.
- **Missões** (GXP-89, `Economy::Missions`, `db/seeds/missoes.yml`): contam as vitórias de
  duelo que não é curto (`match_players.mission_win`). Desde o GXP-228 (13/12/2026), as
  vitórias e a sequência ficam em `player_records.mission_wins` e `mission_streak`, somadas a
  cada duelo: o duelo sai do banco 7 dias depois de acabar, e antes disso "Vencer 60 duelos"
  virava "vencer 60 em 7 dias" (e a barra de quem já tinha concluído caía). A migração
  preencheu com o histórico (as vitórias do `player_records`, no mínimo o alvo do torneio já
  concluído; o código dela já saiu, GXP-410) e concluiu o torneio de quem já tinha passado do alvo.
  Só "na semana" e "no mesmo domingo" ainda contam pelos duelos guardados, que cobrem esse
  prazo. Missão concluída mostra sempre a barra cheia. Até 20/11/2026 contava só até a 3ª
  vitória do dia contra o mesmo oponente; saiu junto com o corte do DP. Os campeonatos abrem pacotes, e quais
  são sai da regra de cada pacote (`Pack.opened_by`); a "carta da semana" dá a carta da vez, na ordem da
  lista, uma por semana ISO; a de 10 vitórias seguidas sorteia uma carta da lista e repete
  sempre (vitória que não conta não quebra nem soma a sequência). `mission_completions`
  guarda cada uma com o período (`once`, a semana ou a partida), com índice único: a mesma
  missão nunca paga duas vezes no mesmo período. A página `/desafios` mostra o progresso, e o
  resultado do duelo mostra a missão concluída.
- **Missões de hoje** (GXP-219, `Economy::DailyMissions`, `db/seeds/missoes_diarias.yml`):
  12 missões de DP, 4 por dificuldade (fácil 100, média 250, difícil 500). `of_day` sorteia 2
  de cada com `Random.new(dia.jd)`: o mesmo dia dá as mesmas 6 para todo mundo, sem tabela
  nova. O progresso sai dos duelos do dia (fuso de Brasília) que não são curtos
  (`AntiFarm.short?`, a mesma regra do corte): duelos, vitórias, vitórias contra personagem e
  a soma dos contadores de `Duel::Stats`. O pagamento é uma linha `daily_mission` no razão com
  a chave `missao_do_dia:<dia>:<id>`, que impede pagar duas vezes; o DP conta para o nível
  (sai antes da subida) e fica fora do teto diário, que é só de duelos. O resultado do duelo
  mostra a linha "Missão de hoje" e `/desafios` mostra as 6 com o progresso. O nome tem `%s`
  no lugar do número, que sai do objetivo (nenhum número escrito em dois lugares).
  Em 13/12/2026 (GXP-228) os objetivos foram medidos em 90 duelos do computador (por duelo:
  4 magias, 1,3 armadilha, 3,8 Invocações-Normal, 1,9 Especiais, 7.700 de dano de batalha,
  6.300 direto e 1,5 monstro destruído em batalha) para cada dificuldade caber na sua faixa:
  fácil 1 a 2 duelos, média 2 a 3, difícil 3 ou mais. Subiram dano de batalha (16.000),
  dano direto (20.000) e dano (24.000); desceram destruir em batalha (4) e armadilhas (3). O
  id não muda com o objetivo: ele é a chave do DP já pago no dia.
- **Código secreto** (GXP-89, `Shop::Code`): os botões ↑ ↓ ← → × ○ da loja montam o código, e
  `POST /api/shop/codes` grava o código digitado em `code_unlocks` para quem acertou. Errar
  devolve 422 sem dizer nada do código; o Rack::Attack deixa 10 tentativas por minuto por IP.
  Os códigos ficam em `db/seeds/codigos.yml` (GXP-233), como as missões: cada um tem um id, a
  sequência e um prêmio opcional, e a regra do pacote cita o id (`{ regra: codigo, codigo: <id> }`). O prêmio sai só na primeira vez, na mesma transação
  que grava o código: DP com o motivo `secret_code` e a chave `codigo:<id>`, e uma cópia de
  cada carta. Esse DP fica fora do nível (`Ledger::UNEARNED`), porque o nível segue o DP
  ganho jogando: os 10.000 de um disco dariam 8 níveis de uma vez. A resposta diz os
  pacotes, o DP, as cartas e se o código já tinha sido usado; a tela mostra tudo isso.
- **Conversor** (GXP-90, `Shop::Converter`, página `/loja/conversor`): de 10 a 99 cópias
  repetidas viram 1 carta sorteada do grupo da quantidade (`conversor.yml`). Decisão: só
  entram cópias repetidas, então o jogador sempre fica com uma cópia de cada carta e com as
  cópias que o deck que mais usa a carta precisa (somando Principal e Extra daquele
  deck). Uma transação com o jogador travado; a semente e o que foi gasto ficam em
  `card_conversions`, e a mesma chave devolve a mesma conversão. A página mostra só o que dá
  para trocar e a lista das cartas que podem sair antes de confirmar.
- **Resultado:** o resumo (linhas, cortes, subida de nível, total, nível e saldo) fica em
  `match_players.rewards`, com os textos prontos, e a mesa devolve o de quem consulta. O saldo
  e o nível também vão no usuário da sessão (topo da página no computador e a página da conta).

## A economia medida de ponta a ponta (28/12/2026)

O Pedro pediu para conferir se o DP por duelo e o preço dos pacotes fazem sentido hoje, contando
tudo que mexe com DP. O método é o dos jogos profissionais: listar entradas e gastos, passar tudo
para duelos, simular jogadores e procurar o atalho.

- **Entradas e gastos:** entram o duelo, as missões de hoje (até 1.700 por dia), a subida de nível
  (100), os códigos dos discos e o ajuste do admin. Sai só o pacote, e nada devolve DP. Nas 4
  contas da época (349 duelos, 4.429 pacotes), nenhum saldo estava errado.
- **A medição:** 2.557 duelos entre robôs, com o deck inicial e com decks de coleções de 3.000 a
  50.000 DP e completas, de cada época, contra os rivais de cada época. Deles sai a chance de
  vitória de um simulador de carreira, com um desconto para o erro de gente.

**O que estava fora da curva.** Quase todo o DP bom estava num rival só. Com o bônus de 50% por
época, um deck do GX leva uns 6.700 DP por vitória contra o Leo Akaba; os primeiros vinte rivais do
DM e do GX pagavam de 40 a 1.180. Na conta com mais duelos, 117 das 178 vitórias eram contra dois
rivais. Os pacotes de vencer personagem custavam uns 100 DP a mais que os de tema, que entregam o
mesmo. E todo desafio pagava igual: 2 DP por duelo, do mais fácil ao mais difícil.

**A regra do Pedro para mexer:** não limitar quem repete um rival, porque "players vão spamar o que
mais dá DP quando precisarem, o negócio é melhorar DP dos outros"; época mais antiga com pacote mais
barato e duelo que paga um pouco menos; e desafio que pague algo que faça sentido. Por isso só há
aumento de prêmio e baixa de preço. A metade do prêmio na repetição e um bônus por época menor, que
chegaram a ser testados, ficaram de fora.

**O que mudou:**

- **O prêmio de cada rival** sobe um degrau igual por posição, com a época mais antiga um pouco
  abaixo: DM de 200 a 2.270, GX de 450 a 2.325, 5D's de 750 a 2.370, ZEXAL de 850 a 2.380 e Arc-V
  de 1.025 a 2.400. Nenhum rival paga menos que antes, e um teste guarda isso.
- **24 pacotes ficaram mais baratos** e nenhum mais caro: os de vencer personagem (175 no 5D's, 200
  no ZEXAL, 225 no Arc-V), Dano Direto, Fonte de Vida, Duplo Triplo Saque do Destino e o da Sadie
  (150), Teste de Sorte (125), Os Seis Samurais (100), Terra dos Fósseis e Lagoa dos Sapos (75). As
  quatro Bandeiras também saem caras no começo, mas ficam: são o gasto de quem já tem quase tudo, e
  com mais DP entrando sobra mais para elas.
- **Desafio paga um prêmio na hora** (`Economy::ChallengePrizes`), além dos 2 DP por duelo: 200 no
  fácil (7), 500 no médio (59) e 1.500 no difícil (48). Fácil sai sozinho em até 16 duelos do robô;
  difícil pede um deck só para ele e mais de uma tentativa, passa de 200 duelos do robô sem sair ou
  vence o último rival; o resto é médio. O DP entra no extrato como `challenge` e fica fora do nível, como o dos códigos.
  Uma migração paga de uma vez os desafios que cada conta já tinha.

Os níveis de aumento comparados, no fim de 300 duelos simulados, só com os prêmios dos rivais:

| DP por duelo | Antes | Leve (escolhido) | Médio | Forte |
| --- | --- | --- | --- | --- |
| Variando os rivais | 1.810 | 2.180 | 2.360 | 2.800 |
| Repetindo o melhor do DM | 2.960 | 3.160 | 3.680 | 5.550 |
| Repetindo o melhor do GX | 3.170 | 3.990 | 4.650 | 5.630 |
| Repetindo o melhor do 5D's | 3.260 | 4.210 | 4.650 | 5.110 |
| Repetindo o melhor do ZEXAL | 4.160 | 4.650 | 5.230 | 5.500 |
| Repetindo o melhor do Arc-V | 5.120 | 5.250 | 6.090 | 5.440 |
| Duelos até 90% das cartas, variando | 280 | 240 | 220 | 190 |
| Duelos até 90%, repetindo o melhor de todos | 150 | 140 | 130 | 120 |

O leve é o único em que o melhor de todos não sobe e um duelo compra quase o mesmo tanto de pacotes
da própria época: uns 28 no DM, 38 no GX, 30 no 5D's, 28 no ZEXAL e 27 no Arc-V. No forte, o DM
compraria uns 50. Com os preços e os desafios juntos, quem varia chega a 90% em uns 210 duelos, e
quem repete o melhor, em uns 130.

**O que fica:** 300 por duelo e 200 pela vitória, o que a derrota paga, as missões de hoje, o teto de 50.000, o bônus de 50% por época e o preço dos outros 130 pacotes.

**Limites:** os dois lados são robôs, que usam mal Xyz e Pêndulo, então os decks das épocas novas
devem render mais com gente. O começo no Arc-V é o mais difícil (1 vitória em 3), e DP não resolve
isso. Depois de completar tudo, o DP se acumula, porque só há pacote para comprar.

## O ritmo do nível (28/12/2026)

Com os prêmios maiores, o custo de 1.200 DP por nível, igual em todos, levaria ao nível 50 em 31 a 51
duelos e ao 99 em 51 a 85, e a loja de DM e GX abriria inteira em uns 30. O Pedro perguntou o que
ganhar mais DP mudava no nível. O simulador da economia comparou custos, com quem começa em cada época:

| Duelos até o nível | 21 | 50 | 99 |
| --- | --- | --- | --- |
| Antes dos prêmios novos (1.200) | 19 a 24 | 38 a 49 | 65 a 87 |
| Com os prêmios novos (1.200) | 17 a 24 | 31 a 51 | 51 a 85 |
| 3.300 em todo nível | 33 a 56 | 62 a 108 | 111 a 171 |
| 1.000 + 80 × N | 20 a 34 | 56 a 100 | 137 a 249 |
| **1.000 + 100 × N** | **20 a 35** | **63 a 109** | **154 a 295** |

O custo que cresce deixa o começo como era e estica o fim. No DP por duelo das contas de verdade, o
nível 50 sai em uns 100 duelos. O prêmio de cada nível cresce junto (110 no primeiro, 1.080 no último).

Ninguém perdeu nada (`KeepOpenPacksAndLevelBar`): cada conta ficou no mesmo nível, com a barra na mesma
altura, e todo pacote que já estava aberto fica guardado em `users.kept_pack_ids`, mesmo que a regra
dele mude.

## Os pacotes nas cinco épocas (29/12/2026)

Nível, torneios, desafios e a parte da coleção só abriam pacote de DM e GX. No 5D's, no ZEXAL e no Arc-V
quase tudo abria com 50% do pacote anterior, e subir de nível não abria nada. Agora cada época abre pacotes
dos mesmos jeitos, sempre com os rivais, as vitórias e a coleção dela (GXP-461):

| Jeito | O que abre em cada época |
| --- | --- |
| Desde o começo e 50% do anterior | os básicos e os de tema |
| Vencer o dono do pacote, ou chegar ao nível dele | o pacote de cada personagem; nível 17 a 35 no DM e no GX, 20 a 45 nas outras |
| Três campeonatos: 5, 10 e 20 vitórias da época | os de campeonato; o maior também abre no nível 35 |
| Campeonato de domingo, ou 15 desafios | um pacote por época |
| 60% das cartas da época, 40 desafios ou nível 50 | a Bandeira, com todas as cartas dela |

- **Vitória da época** é a contra um personagem dela ou, entre jogadores, a de um deck dela. Os três
  torneios antigos somavam as vitórias de qualquer duelo.
- O maior campeonato pede 15 vitórias no 5D's, no ZEXAL e no Arc-V, que têm de 10 a 12 rivais. Com 20, o
  pacote dele seguia trancado depois de 200 duelos de quem termina uma trilha e vai para outra.
- Os níveis do DM e do GX desceram 10 (os de dia da semana, de 21 a 26 para 6 a 16), porque cada nível ficou
  mais caro: em duelos, abrem no mesmo ponto de antes.
- **Um caminho só:** `sources` não abre mais pacote. Ele diz de onde vieram as cartas, para a Ultra rara
  garantida e para quem já tinha o pacote de origem aberto.
- "Fora de época" ganhou as missões contra o GX (com um deck só do DM) e contra o ZEXAL. A carta da semana
  passou de 13 para 25 cartas, com 12 do 5D's, do ZEXAL e do Arc-V a partir da oitava.
- **Desafios das épocas** (GXP-462): a lista de 102 vinha do jogo de referência e só pedia carta e tipo de DM e
  GX. Entraram 14, do 213 ao 226: Poeira Estelar, Explosão Estelar, Imortal Terrestre e deck só de Psíquico, do
  5D's; Utopia, Raio Utopia, três Números e Olhos das Galáxias, do ZEXAL; Olhos Anômalos, Invocação-Pêndulo, os
  dragões das dimensões e deck só de Wyrm, do Arc-V; e vencer o GX com um deck só do DM. Quatro são difíceis
  (1.500 DP) e dez, médios (500). Os de carta têm uma receita que a engine cumpre em todo PR
  (`challenge_recipes_test.rb`). O fim do duelo passou a ler o nome de toda carta invocada ou usada, em vez de uma
  lista: desafio novo não fica mais sem contar por esquecer a carta nela.

Pacotes abertos da própria época, na simulação de quem começa nela e segue a trilha:

| Duelos | DM | GX | 5D's | ZEXAL | Arc-V |
| --- | --- | --- | --- | --- | --- |
| 10, antes | 10 de 41 | 7 de 38 | 14 de 23 | 14 de 23 | 11 de 29 |
| 10, agora | 20 de 41 | 18 de 38 | 14 de 24 | 12 de 25 | 11 de 30 |
| 20, antes | 20 | 14 | 21 | 18 | 16 |
| 20, agora | 30 | 23 | 21 | 20 | 16 |
| 50, antes | 40 | 35 | 21 | 22 | 26 |
| 50, agora | 39 | 35 | 22 | 23 | 28 |

Ninguém perdeu nada (`StartEraTournaments`): o que estava aberto continua aberto, também para o pacote que
recebeu cartas dele, e os campeonatos já nasceram com as vitórias de antes, todas para DM e GX e as da trilha
para as outras. Numa cópia das 5 contas, nenhum pacote fechou e cada uma abriu de 1 a 37.

## Os pacotes, as missões e os desafios do VRAINS (GXP-479, 01/01/2027)

As 2.048 cartas do VRAINS entram em 34 pacotes, e a Bandeira da Rede, com todas elas, é o 35º. Tudo fica atrás da
chave da época (ADR 0026).

- **Preço e prêmio seguem a escada das outras épocas:** 175 no básico, 225 no de tema e no de missão, 250 no de vencer
  personagem, e de 1.150 a 2.415 DP por rival. O último prêmio compra 11 pacotes da própria época; no Arc-V, 12.
- **Os básicos são de Ciberso,** para quem começa com o Ciclone de Dados melhorar o deck já no primeiro pacote. Cada
  família fica num pacote só, e carta nova de família antiga vai para o pacote da época dela.
- **Seis missões:** os três campeonatos da época (5, 10 e 15 vitórias) e três em Fora de época, que passa de 6 para 9 e
  fecha as linhas de três. Sem fio e Desconectado pedem um deck só de DM e GX, contra três duelistas do VRAINS e contra
  Playmaker. Sinal do futuro pede vencer um do GX em até 7 turnos com um deck do VRAINS: saiu em 30 de 108 duelos do
  robô. A carta da semana ganha cinco cartas no fim da fila.
- **Dez desafios, do 227 ao 236.** Cinco Links num duelo saíram em 2 de 195 duelos do robô, então é difícil (1.500 DP). O
  deck só de Ciberso sai sozinho com o deck inicial, então é fácil (200 DP).
- **"Cartas de cada época" acompanha quantas épocas a pessoa vê:** 10 no desafio e 5 na missão com cinco épocas, 8 e 4
  com seis. Assim cabe em 40 e em 20 cartas dos dois jeitos. O `before_vrains` do desafio e o `antes_do_vrains` da missão
  saem do código junto com a chave.

A conta foi refeita com seis épocas: 2.820 duelos novos, com os rivais e os robôs do VRAINS, somados aos 2.557 de antes.

| Medida | Cinco épocas | Seis épocas |
| --- | --- | --- |
| Duelos até o nível 50, começando no DM | 75 | 73 |
| Duelos até o nível 99, começando no DM | 155 | 163 |
| Duelos até 90% de todas as cartas, seguindo as trilhas | 125 | 160 |
| DP por duelo nos 20 primeiros, começando na época mais nova | 1.510 | 1.763 |
| DP por duelo de quem só repete o rival que mais rende | 3.647 | 4.737 |

O fim da trilha empata com o do Arc-V, com o mesmo robô e a mesma montagem de deck contra os seis últimos rivais: 69%
e 72% de vitórias começando por uma carta forte, 58% e 60% por uma carta de qualquer arquétipo, e 40% e 44% com coleção
média. A maior vitória possível, prêmio mais bônus de época, vai de 7.200 para 8.452 DP, e um teste segura em 8.500.

Com a chave fechada, 80 contas inventadas viram a mesma loja, as mesmas missões, os mesmos desafios e os mesmos grupos do
conversor de antes. Com ela aberta, nenhuma perdeu pacote, e cada uma abriu de 9 a 21 novos.

## Consequências

- Testes primeiro (F4): um por bônus do Anexo A, o anti-farm em tabela de casos, o sorteio
  pela semente e o razão com duas threads debitando ao mesmo tempo (esse teste roda fora da
  transação de teste, com banco de verdade).
- O saldo sai de uma consulta indexada (jogador, id), sem coluna de saldo para manter em
  dia.
- A trava é por jogador: compras do mesmo jogador entram em fila; jogadores diferentes não
  se esperam.
- O razão gasta pouco banco: uma linha por jogador por duelo e uma por compra.

## Alternativas descartadas

- **Coluna de saldo em `users`:** seria uma segunda fonte da verdade, e o escopo proíbe
  editar o saldo direto.
- **Trava otimista (coluna de versão):** exige repetir a operação em caso de conflito. Com
  o volume do jogo, a trava da linha é mais simples.
- **Sorteio no navegador ou semente previsível (hora, id):** dá para manipular ou prever.
