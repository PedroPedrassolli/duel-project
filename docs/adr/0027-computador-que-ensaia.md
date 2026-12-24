# ADR 0027: o computador ensaia o turno com os decks novos

- **Data:** 22/12/2026
- **Situação:** aceita (GXP-331). Os itens 1 a 3 mudaram em 24/12/2026 (GXP-364), no fim deste ADR.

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
2. **O nível do grupo diz quantos ensaios cabem num plano** (`Bots::Planner::RUNS`): 40 no nível 3, que
   joga o melhor que sabe, e 12 no nível 2. Assim os primeiros personagens de cada época continuam perto
   da força que tinham. Com 120 ensaios ele não venceu mais. O primeiro ensaio segue as regras simples, um
   terço mistura regra e sorteio, e os outros mudam uma jogada do melhor até ali. Os ataques são sempre
   pela regra: repetir os do melhor ensaio deixava parado um monstro que podia atacar. O que faz caber é
   voltar a mesa em vez de refazer o duelo (ADR 0001, item 15).
3. **Continua sem trapaça.** `Bots::Glance` mostra ao computador a mesma mesa que a tela mostra ao
   jogador. No ensaio, além de embaralhar os decks, `rehearsal.lua` troca cada monstro virado do oponente
   e uma carta da mão dele por um monstro comum, de força média. O oponente do ensaio
   (`Bots::QuietRival`) invoca essa carta, ataca com o que está à vista e não ativa nada.
4. **No GX, ensaiam os professores, os chefes e as lendas**, que são o fim da trilha. Os alunos, os
   Cavaleiros das Sombras e os rivais seguem as regras simples, para não assustar quem está começando.
   Ligar um grupo é pôr `ensaia: true` nele no `personagens.yml`.
5. **Tentamos e tiramos:** ensaiar também se vale ativar uma armadilha no turno do oponente. Em 166
   duelos não mudou o resultado, então quem responde é a regra de sempre.

**Medições (24/12/2026).** Pares de personagens da mesma época que se vencem mais ou menos meio a meio,
com os mesmos decks e mãos, dos dois lados. Vitórias contra o computador das regras simples de antes:

| Época | Ensaio antigo | Novo, nível 2 (12 ensaios) | Novo, nível 3 (40 ensaios) |
| --- | --- | --- | --- |
| GX | não ensaiava (50%) | não medido | 61% de 312 |
| 5D's | 73% de 37 | 75% de 40 | 80% de 309 |
| ZEXAL | 64% de 55 | 70% de 40 | 79% de 309 |
| Arc-V | 76% de 45 | 80% de 40 | 84% de 309 |

Quanto vale cada parte: a batalha dentro do ensaio, 9 pontos; o turno seguinte do oponente, 7; a escolha
nova de ataque, sozinha, 2. O duelo inteiro gasta 2,3 s de
processador no nível 3 e 0,9 s no 2, contra 3,6 s antes.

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
