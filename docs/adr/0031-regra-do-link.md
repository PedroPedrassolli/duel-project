# ADR 0031: regra do Link

- **Situação:** aceita (GXP-477). Aparece para quem vê a época VRAINS.

## Contexto

O monstro Link sai do Extra Deck com setas para as zonas em volta e pede duas zonas novas no meio da
mesa. O jogo segue a MR1, sem essas zonas, e os decks das outras épocas não podem mudar por causa dele.

## Decisão

1. **Quando vale:** só no duelo em que um dos decks tem monstro Link. O `Match#start!` olha os dois decks
   e grava em `matches.links`. Partida antiga, em andamento ou replay sem a coluna preenchida segue como é.
2. **Qual regra:** a oficial de abril de 2020 (`DUEL_EMZONE` e `DUEL_FSX_MMZONE`). Link, e Pêndulo que
   está com a face para cima no Extra, só entram numa Zona de Monstros Adicional ou numa zona apontada por
   um Link. Fusão, Sincro e Xyz vão para qualquer zona.
3. **Um Campo só:** continua a regra da MR1. As 19 cartas que olham a Zona do Campo dos dois lados
   funcionam com o Campo de qualquer um. Só a Dream Mirror Hypnagogia, que põe um Campo em cada lado,
   não cabe: o do oponente entra e sai, e fica o de quem usou (`script_fixes.yml`). A carta avisa.
4. **Quem escolhe a zona:** o servidor (`Matches::ZoneChoice`) diz quando a zona importa e qual sugere.
   Pergunta para todo Link, quando há zona adicional e comum livres, quando só parte das zonas é apontada
   e quando há carta de coluna em jogo. No resto, escolhe sozinho. O computador e o ensaio dele usam a
   mesma sugestão. Uma carta escondida do oponente nunca muda a pergunta. As quatro cartas de coluna que já
   existiam (`ColumnCards::BEFORE_VRAINS`) só perguntam quando a época abre para todos.
5. **Todas as zonas ocupadas:** conta as cinco comuns. As adicionais não entram nas estatísticas de zona.
6. **O que a mesa diz:** setas, zonas apontadas, quem está co-linkado, zona travada por efeito e o motivo de um
   Pêndulo do Extra não ter onde entrar.

## Consequências

- A mesa com as zonas adicionais aparece desde o começo do duelo e conta que alguém tem Link no deck.
- A coluna entra um deploy antes do uso, porque o banco e o site publicam ao mesmo tempo.
- Com cinco duelos juntos, a memória e o tempo por vez do computador ficaram iguais aos dos duelos de
  hoje (230 e 250 MB; 0,36 e 0,38 s).
