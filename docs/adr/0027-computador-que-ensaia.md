# ADR 0027: o computador ensaia o turno com os decks novos

- **Data:** 22/12/2026
- **Situação:** aceita (GXP-331).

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
