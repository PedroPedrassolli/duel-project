# ADR 0027: o computador ensaia o turno com os decks novos

- **Data:** 22/12/2026
- **Situação:** aceita (GXP-331). Os itens 1 a 3 mudaram em 24/12/2026 (GXP-364), no fim deste ADR.
  As regras simples mudaram em 26/12/2026 (GXP-378 e GXP-386), e todos passaram a ensaiar (GXP-388).
  Os chefes do GX foram para o nível 3 em 28/12/2026 (GXP-463), e o robô deixou de anular o próprio
  ataque em 01/01/2027 (GXP-470). Em 02/01/2027 ele aprendeu quando vale a pena fazer Link (GXP-481).

## Contexto

O computador de hoje (ADR 0013) segue regras simples: invoca o mais forte e ataca o que vence. Isso
basta para os decks do jogo de referência, mas os do 5D's em diante ganham o turno em sequências:
uma invocação chama outra, que vira Sincro, Xyz ou Pêndulo. Com seis decks prontos do Arc-V contra
os 30 personagens de hoje, ele venceu 61 de 180 duelos (34%). Escrever as jogadas de cada deck à mão
daria milhares de linhas, que quebrariam a cada carta nova.

## Decisão

1. **Ensaiar numa cópia do duelo.** No próprio turno, `Bots::Planner` refaz a partida na engine a
   partir da semente e das respostas (o que já fazemos quando o cache está vazio) e joga o turno até
   12 vezes, com escolhas diferentes. `Bots::TableScore` dá uma nota à mesa do fim de cada ensaio, e
   o computador repete no duelo de verdade as escolhas do melhor.
2. **Sem trapaça.** A cópia embaralha os dois decks antes do ensaio, então o computador não sabe o
   que ele nem o oponente vão comprar. O oponente do ensaio (`Bots::PassivePlayer`) não ativa nada.
   Se no duelo real algo sair diferente, ele ensaia de novo, até 4 vezes no turno, e depois segue com
   as regras simples.
3. **Só nos grupos com `ensaia: true`** (`novos_personagens.yml`). Os 30 personagens de hoje
   continuam iguais.
4. **3 segundos por turno, no máximo.** O ensaio em andamento termina, então o turno mais longo
   que medimos levou 3,8 s. O botão que o jogador tocou fica girando enquanto isso.
5. **Se o ensaio falhar, o duelo continua:** o erro vai para o log e o computador joga pelas
   regras simples.

## Medições (22/12/2026)

- Os mesmos 180 duelos: 93 vitórias (52%), nenhum travou e nenhum erro da engine.
- Uns 11 s de processador por duelo inteiro. Em 24/12 (GXP-365), voltar a mesa em vez de refazer o duelo
  a cada ensaio deixou o processador seis vezes menor, com as mesmas jogadas.
- Outro pedido atendido ao mesmo tempo que um ensaio quase não espera: a mediana ficou em 2,3 ms e o
  p95 passou de 2,5 para 2,9 ms, porque cada chamada da engine é curta.

## Consequências

- Personagem novo não precisa de código, só do deck e da força do grupo.
- O computador joga bem o próprio turno, mas não prevê a resposta do jogador. Uma armadilha na hora
  certa continua funcionando.
- Cada ensaio ocupa uma das 3 threads do servidor. Com umas 5 pessoas jogando sobra folga; se isso
  mudar, o primeiro número a baixar é `SECONDS_PER_TURN`.

## Mudança de 24/12/2026: o turno inteiro, com a batalha e a resposta do outro (GXP-364)

O Pedro pediu para melhorar os bots. Vimos duelos gravados de cada época e trocamos uma coisa por vez,
sempre com os mesmos decks, as mesmas mãos e os dois lados.

**O que fazia o computador perder:**

- O ensaio parava antes da batalha: gastava carta em jogada bonita que não tirava PV nem monstro.
- Ele não olhava o turno seguinte: deixava monstro fraco em ataque para apanhar.
- No Pêndulo, punha as escalas uma a uma, sem par, e morria com a mão cheia.
- Na batalha, gastava o monstro mais forte no alvo que um mais fraco já venceria.
- Os personagens do GX nem ensaiavam.

**Como ficou:**

1. **Cada ensaio vai até o fim do turno seguinte do oponente** (`Bots::TurnRun`): a fase principal, a
   batalha e a volta. A nota (`Bots::TableScore`) é a da mesa que sobra, e vencer vale mais que tudo.
2. **O nível diz quantos ensaios cabem num plano** (`Bots::Planner::RUNS`): 40 no nível 3, que joga o
   melhor que sabe, 12 no nível 2 e 5 no nível 1. Assim os primeiros personagens de cada época continuam
   perto da força que tinham. Com 120 ensaios ele não venceu mais. O primeiro ensaio segue as regras
   simples, um terço mistura regra e sorteio, e os outros mudam uma jogada do melhor até ali. Os ataques
   são sempre pela regra: repetir os do melhor ensaio deixava parado um monstro que podia atacar. O que
   faz caber é voltar a mesa em vez de refazer o duelo (ADR 0001, item 15).
3. **Continua sem trapaça.** `Bots::Glance` mostra ao computador a mesma mesa que a tela mostra ao
   jogador. No ensaio, além de embaralhar os decks, `rehearsal.lua` troca cada monstro virado do oponente
   e uma carta da mão dele por um monstro comum, de força média. O oponente do ensaio
   (`Bots::QuietRival`) invoca essa carta, ataca com o que está à vista e não ativa nada.
4. **No GX, ensaiam os professores, os chefes e as lendas**, que são o fim da trilha (desde 26/12/2026,
   todos ensaiam, no fim deste ADR). Os alunos, os
   Cavaleiros das Sombras e os rivais seguem as regras simples, para não assustar quem está começando.
   Ligar um grupo é pôr `ensaia: true` nele no `personagens.yml`. Um personagem pode ter `computador` e
   `ensaia` próprios, que valem no lugar dos do grupo: o Trudge e o Gong, primeiros da trilha deles, e a
   Luna, a segunda, jogam no nível 1, e a Luna nem ensaia.
5. **Tentamos e tiramos:** ensaiar também se vale ativar uma armadilha no turno do oponente. Em 166
   duelos não mudou o resultado, então quem responde é a regra de sempre.

**Medições (24/12/2026).** Pares de personagens da mesma época que se vencem mais ou menos meio a meio,
com os mesmos decks e mãos, dos dois lados. Vitórias contra o computador das regras simples de antes, em
300 duelos por época e versão (150 no nível 2 das épocas novas), com margem de 4 a 7 pontos:

| Época | Ensaio antigo | Novo, nível 2 | Novo, nível 3 |
| --- | --- | --- | --- |
| GX | não ensaiava (50%) | 61% | 67% |
| 5D's | 63% | 73% | 76% |
| ZEXAL | 70% | 71% | 81% |
| Arc-V | 71% | 65% | 79% |
| **Média** | **64%** | **68%** | **75%** |

Nas épocas novas, o nível 2 ficou onde estava: 70% dos mesmos duelos em que o ensaio antigo vencia 70%.

Quanto vale cada parte: a batalha dentro do ensaio, 9 pontos; o turno seguinte do oponente, 7; a escolha
nova de ataque, sozinha, 2. A Invocação-Pêndulo faz diferença: em 132 duelos com decks de Pêndulo, ele
vence 80% (antes, 71%), e 53% se não puder fazê-la. Com o do Yuya, são 86% com ela e 32% sem.

**No servidor** (1 processador, 5 pessoas jogando ao mesmo tempo, cada uma pensando 1 s): a vez do
computador leva 0,3 s na mediana, como antes, e a pior levou 1,4 s (antes, 0,9 s). A memória foi até
300 MB de 1 GB. O duelo inteiro gasta 2,3 s de processador no nível 3 e 0,9 s no 2, contra 3,6 s antes.

**Para quem está começando:** vitórias do deck inicial, jogado por um computador simples que erra de
propósito, nas mesmas mãos. No começo das trilhas novas, só estes três passaram da margem no nível 2:

| Personagem | Ensaio antigo | Nível 2 (300 mãos) | Como ficou (500 mãos) |
| --- | --- | --- | --- |
| Trudge | 19% | 11% | 17% |
| Luna | 53% | 26% | 46% |
| Gong | 50% | 38% | 55% |

A margem é de 4 a 7 pontos. Heartland e Maiami, com 100 mãos por personagem, ficaram a 1 ponto do que eram.

**O que já existe pronto**, e por que não usamos direto:

| Projeto | Licença | Por que não |
| --- | --- | --- |
| WindBot Ignite (Project Ignis) | AGPL-3.0 | Um roteiro escrito à mão para cada deck, em C# |
| decklight (Carlos Ronchi) | AGPL-3.0 | Rede treinada com os decks e as regras de hoje; de 10 a 15 s por decisão e 77 MB |
| MirrorForce (tommy85) | MIT | Só joga com o deck Sky Striker, contra ele mesmo |
| ygo-agent (sbl1996) | não dita na página | Só as cartas da lista do treino, e erra com deck novo |

Do decklight veio a ideia de ensaiar só com o que o jogador veria e de jogar até o fim do turno.

**Para comparar com o computador antigo** (os números do ADR 0028 são com ele), use o código de antes:
`git worktree add ../antes 37eb922`.

## Mudança de 26/12/2026: uma armadilha de cada vez (GXP-378)

Assistindo a duelos entre decks de arquétipo, o erro que mais se repetia era gastar carta à toa: o
computador ativava a Força do Espelho em cima da própria Prisão Dimensional, no mesmo ataque. Foram 192
vezes em 120 duelos.

- **Como ficou:** se a última carta da corrente é dele, ele não ativa outra armadilha nem mágica rápida.
  Efeito de monstro que se ativa por gatilho continua valendo. A regra vale para todos os personagens,
  com ou sem ensaio.
- **Quanto vale:** nos mesmos decks e mãos, o computador das regras simples vence 59,5% (margem de 3,4) contra
  ele mesmo sem a mudança, em 400 duelos. Contra o deck inicial, nenhum grupo de personagens ficou mais
  difícil além da margem (24 duelos por personagem).
- **Ensaio mais rápido:** a nota da mesa lê só código, posição, tipo, ataque e defesa
  (`Duel::Query.table`), e os acontecimentos do duelo só são montados quando há uma pergunta. Cada ensaio
  passou de 4,7 para 3,8 ms, com as mesmas jogadas.

## Mudança de 26/12/2026: cartas usadas contra o próprio dono (GXP-386)

Contamos 23 mil ativações em duelos dos personagens e dos 20 rivais da era DM, comparando a nota da mesa
antes e depois de cada uma, e assistimos aos duelos dos que menos vencem. O que mudou nas regras simples:

1. **Armadilha não responde ao próprio lance.** Ele usava o Tributo Torrencial e o Julgamento Solene na
   própria invocação. No próprio turno, também não responde mais a um ataque ou a uma invocação do turno
   anterior.
2. **Exodia:** as partes ficam na mão. Ele as busca, mas não as invoca, não as baixa e não as descarta.
3. **ATK "?"** de monstro de nível 7 ou mais conta como 400 por nível. Antes valia zero, e o Dragão
   Alado de Rá ficava na mão.
4. **Tipo e atributo declarados:** o que o próprio deck mais tem (DNA Surgery), ou o do oponente quando a
   carta castiga quem é dele (Tribe-Infecting Virus) ou quando é ele quem pergunta (Earthshaker).
5. **Cartas com hora certa** (`Bots::Player::CAREFUL`): o Waboku e outras três esperam o ataque, e quem
   troca monstro ou PV por pouco dano (Cannon Soldier, Gear Golem) espera o oponente ter até 1.000 PV.

E no ensaio:

- A jogada do plano vale pela carta, não pela posição na lista (`Bots::Move`). Quando a mão real era
  outra, ele baixava a carta errada.
- O ensaio guarda o último lance (ataque, invocação ou ativação). Sem ele, achava que ia anular o próprio efeito com a
  Divine Wrath e preferia não pôr monstro na mesa.

**Medições**, com os mesmos decks e mãos, 72 duelos por rival contra o deck inicial da era DM, jogado por um
computador simples que erra de propósito:

| Rival | Antes | Depois |
| --- | --- | --- |
| Weevil | vence 22% | 29% |
| Caçador Raro | vence 3%; põe parte do Exodia na mesa em 50% dos duelos | 8%; 6% |
| Marik | vence 85%; usa o Rá em 8% dos duelos | 81%; 14% |

Vitórias do deck inicial por grupo da era DM: Amigos 81% para 83%, Reino dos Duelistas 71% para 67%,
Castelo 72% para 70%, Cidade 74% para 73%, Finalistas 42% para 44%, com margem de uns 5 pontos. Entre
decks de arquétipo, nada mudou além da margem.

**Tentamos e tiramos**, porque não venceram mais: sorteio com peso por tipo de jogada, vários sorteios
das cartas do oponente, armadilha do próprio lado dentro do ensaio, ataques e respostas ensaiados e pesos
novos na nota da mesa.

## Mudança de 26/12/2026: todos ensaiam o turno (GXP-388)

O Pedro pediu que todos os personagens joguem melhor, inclusive os do começo. Os alunos, os Cavaleiros das
Sombras e os rivais do GX, e a Luna do 5D's, passaram a ensaiar o turno. O nível de cada um é o mesmo: 5
ensaios por plano nos alunos e na Luna, 12 nos outros dois grupos. Os decks não mudaram. Na era DM, só os
finalistas ensaiam, como no plano dela.

Vitórias do deck inicial, jogado por um computador simples que erra de propósito uma em cada cinco vezes,
nas mesmas mãos, antes do GXP-378 e agora:

| Grupo | Antes | Agora | Margem |
| --- | --- | --- | --- |
| Alunos | 44% | 25% | 8 |
| Cavaleiros das Sombras | 30% | 11% | 9 |
| Rivais e vilões | 55% | 35% | 11 |
| Professores | 23% | 23% | 13 |
| Chefes | 22% | 18% | 6 |
| Lendas | 31% | 30% | 9 |

Os mais duros são o Abidos (5%), o Zaloog (9%), a Camula e o Kagemaru (10%). O Chumley, primeiro da trilha,
foi de 57% para 26%, e a Luna, de 43% para 29%. Nas outras eras, nenhum grupo passou da margem.

**No servidor**, a vez mais longa desses grupos gasta 0,3 s de processador, menos que a das lendas (0,5 s).

Voltar atrás num grupo é tirar o `ensaia: true` dele no `personagens.yml`. Num personagem só, é pôr
`ensaia: false` nele.

## Mudança de 28/12/2026: os chefes do GX no nível 3 (GXP-463)

O fim das trilhas do DM, do 5D's, do ZEXAL e do Arc-V já jogava no nível 3, com 40 ensaios por plano. Os
cinco chefes do GX tinham ficado no 2, com 12. O Pedro escolheu igualar. Os decks não mudaram.

Vitórias do deck inicial do GX, jogado por um computador simples que erra de propósito, 140 duelos por
chefe em cada nível, com as mesmas mãos:

| Chefe | Nível 2 | Nível 3 |
| --- | --- | --- |
| Zane | 48% | 38% |
| Crowler | 41% | 31% |
| Jesse | 26% | 21% |
| Aster | 36% | 28% |
| Jaden | 40% | 24% |
| Todos | 38% | 28% |

**No servidor**, a vez deles gasta uns 0,2 s de processador, e a mais longa que medimos em 60 duelos, menos
de 1 s. O limite por turno é de 3 s.

## Mudança de 01/01/2027: o robô não anula o próprio ataque (GXP-470)

No report 24, o Dennis atacou com o Número 39: Utopia e usou o efeito do próprio Utopia para anular esse
ataque. Ninguém pediu: a engine pergunta "ativar?" a cada ataque, dos dois lados, e a regra dizia sim a
quase toda carta. Acontecia com qualquer carta que anula ataques, em uns 5% dos ataques dos personagens
que têm uma.

- No meio do próprio ataque, carta que anula ataques não é usada. Quem diz que ela anula é o script da
  carta (`Duel.NegateAttack`), então vale para as cartas que ainda vão entrar.
- Nessa pergunta, nem o erro de propósito dos níveis mais fáceis nem a ousadia do ensaio valem.
- A corrente do oponente no meio do ataque não esconde de quem é o ataque, nem no duelo nem no ensaio.
- O ensaio guarda a resposta junto com a carta: o "sim" para uma não serve mais para outra.

Antes e depois, com as mesmas mãos, 11 personagens do ZEXAL e do Arc-V contra rivais da época e do mesmo
nível ou acima, 205 duelos de cada lado:

| | Antes | Depois |
| --- | --- | --- |
| Ataques que o robô anulou nele mesmo | 48 de 1.021 | 0 de 978 |
| Vitórias | 49% | 52% (margem de 5) |

Numa rodada maior, de 530 duelos, sem o item da corrente, as vitórias ficaram iguais (52%): a
jogada estranha some, e a força do robô não muda de forma que dê para medir.

## Mudança de 02/01/2027: o Link e as cartas do VRAINS (GXP-481)

Medido numa cópia com as 2.048 cartas do VRAINS, no robô que não ensaia e no que ensaia o turno.

- **Não trocar um monstro forte por um Link mais fraco.** O robô invocava todo Link que podia, e gastava um monstro de 3000
  de ATK num Link 1. Agora só invoca o Link que não perde em ATK para o melhor monstro dele. Nos 12 rivais do VRAINS e no
  deck inicial, as vitórias contra 40 personagens das outras épocas vão de 42% para 65% (1.945 duelos por versão). Nunca
  invocar Link dá 59%; regras mais finas, com o valor do efeito ou o número da seta, empatam.
- **A zona do Link não é regra do robô.** Quem escolhe é a mesma sugestão que o jogador recebe (`Matches::ZoneChoice`,
  ADR 0031), no duelo e no ensaio. Nas vitórias ela empata com a zona sorteada.
- **Nove cartas novas que o robô não usa sozinho** (`:never` em `Bots::Player::CAREFUL`), porque só pioram a mesa dele:
  Trading Places, Oops!, Extra-Foolish Burial, Pinpoint Dash, Ojama Duo, Obsessive Uvualoop, D.D. Seeker, Performapal
  Popperup e Contact "C". A busca passou por 1.299 cartas novas ativadas em 15 mil duelos. Nos decks que levam alguma delas,
  parar de usar vale 2,7 pontos (±1,0). Outras seis pareciam ruins, não mudaram nada na prova e ficaram de fora.
- **Os rivais 7 a 11 mais leves.** No nível 3, ensaiando, os últimos do VRAINS eram bem mais duros que os do Arc-V: com todas
  as cartas o jogador vencia 41%, contra 64%. Ai, Blue Maiden e Soulburner vão para o nível 2; Specter e Varis ficam no 3 e
  deixam de ensaiar. O Playmaker segue no mais forte, como o fim das outras trilhas. Agora são 63%, e com 1.300 cartas 43%
  contra 47% no Arc-V (432 duelos por número). Os decks não mudaram.

Os robôs da noite já sorteiam as cartas e os rivais novos, porque leem o pool e a lista de personagens.
