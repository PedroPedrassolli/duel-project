# ADR 0028: deck automático a partir de uma carta

- **Data:** 23/12/2026
- **Situação:** aceita (GXP-352).

## Contexto

O Pedro pediu um botão que monta um deck em volta de uma carta que o jogador tem, como no Duel
Links, e que os decks saiam bons de verdade. Antes de escrever, pesquisamos como outros jogos fazem.

| Jogo ou estudo | Como monta | O que aproveitamos |
| --- | --- | --- |
| Duel Links ([guia de 2019](https://duellinks.doorblog.jp/archives/32738962.html), [pergunta de jogador](https://duellinks.gamea.co/qa/ltxpz5)) | A carta entra no deck e o jogo escolhe o resto pela combinação. Jogadores reclamam quando entram cartas que eles não têm | Começar por uma carta e completar deck começado; só cartas da coleção |
| Master Duel ([reportagem](https://www.famitsu.com/article/202411/23591)) | Completa pelos decks que os jogadores usam no servidor | Decks prontos dizem quais cartas andam juntas |
| Hearthstone ([artigo da Blizzard](https://hearthstone.blizzard.com/en-us/news/22938500)) | Acha o arquétipo entre milhões de decks, completa com o que a pessoa tem e preenche pela força da carta e pela curva de custo | As duas camadas: primeiro o tema, depois as cartas boas de sempre, com limite por tipo |
| Q-DeckRec ([artigo](https://arxiv.org/pdf/1806.09771)) e outros estudos | Medem o deck pelas vitórias em partidas simuladas. Procurar o melhor deck assim leva horas de processador | A medida, mas só fora do jogo |
| Forge (código aberto, Magic) | Conta em quantos decks duas cartas aparecem juntas | A conta de proximidade |

Não achamos texto oficial da Konami explicando a montagem do Duel Links. O que está acima vem de
sites de jogadores.

## Decisão

1. **Só cartas da coleção**, dentro da banlist, sempre 40 no Main. O mesmo pedido dá sempre o mesmo
   deck. Nada é salvo antes de o jogador ver e tocar em "Criar este deck".
2. **O que diz que duas cartas combinam** (`Decks::Affinity`), do mais forte para o mais fraco: uma
   cita a outra pelo nome; as duas andam nos mesmos decks prontos; são da mesma família na engine; uma
   ajuda a raça ou o atributo da outra; têm a mesma raça ou atributo. O Extra Deck puxa os materiais e
   a magia de Fusão.
3. **Decks prontos** (`Decks::ReadyDecks`): os dos personagens e 91 que a Konami vendeu
   (`decks_prontos.yml`). Dizem também quais cartas servem em qualquer deck.
4. **O tema** (`Decks::Theme`) são as cartas mais próximas da escolhida. Carta sem tema, como uma
   armadilha comum, segue o deck pronto que o jogador mais consegue montar.
5. **A ordem** (`Decks::AutoBuild`): a carta escolhida e o que ela precisa para funcionar (materiais,
   par do Ritual, as partes da Exodia); as cartas boas de sempre; as melhores do tema até 22 monstros,
   12 magias e 6 armadilhas; mais monstros quando faltam magias boas. No máximo 4 monstros que pedem
   tributo. Carta que depende de outra que não está no deck perde pontos.
6. **O Extra Deck** só leva o que o Main consegue invocar (`Decks::ExtraPicks`).
7. **Época:** carta mais nova que a escolhida só entra se tiver ligação direta com ela, para o deck
   continuar servindo nas salas com limite de época sempre que der.
8. **Sem fingir** (`Decks::BuildReport`): a resposta diz quantas cartas combinam, quais faltam para a
   escolhida funcionar e se o deck saiu fraco. Fraco é a nota média das cartas abaixo de -0,5: nos
   2.623 duelos da medição, decks abaixo disso venceram 15%, e os outros, 47%.

## Medições (23/12/2026)

O mesmo computador joga dos dois lados contra os decks dos personagens da época da carta. As cartas
escolhidas foram sorteadas de novo a cada rodada, para não ajustar a conta às mesmas cartas.

| Coleção | Deck automático | Deck sorteado em volta da mesma carta |
| --- | --- | --- |
| Todas as cartas, 3 de cada | 330 de 524 (63%) | 27 de 192 (14%) |
| Três coleções do tamanho das de hoje (85, 183 e 494 cartas) | 448 de 899 (50%) | 70 de 288 (24%) |
| Deck inicial e mais 40 cartas quaisquer | 113 de 240 (47%) | 41 de 120 (34%) |
| Deck inicial e mais 900 cartas quaisquer de todas as épocas | 93 de 240 (39%) | 22 de 120 (18%) |
| **Total** | **984 de 1.903 (52%)** | **160 de 720 (22%)** |

Para comparar, os decks dos personagens, feitos à mão, venceram 98 de 186 entre si (53%), e o deck
inicial venceu 57 de 120 (48%). Com o computador que ensaia (ADR 0027) dos dois lados, o deck
automático venceu 29 de 48 (60%). Todos saíram válidos, com 40 cartas.

Os pesos das cartas vieram desses duelos: o que mais ajudou foi comprar e buscar cartas, ter
monstros suficientes e ataque alto. O que mais atrapalhou foi carta que cita outra ausente.

## Consequências

- Montar custa de 0,1 a 0,5 s com coleções como as de hoje e 1 a 1,5 s com as 8.408 cartas. Há limite
  de 20 montagens por minuto por IP.
- Carta de época nova numa coleção quase toda antiga vence só um terço dos duelos: os personagens da época
  dela são mais fortes que as cartas em volta.
- O computador não joga como uma pessoa. Um deck de sequência longa pode ser melhor na mão de um
  jogador do que a medida mostra, e o de monstros fortes, pior.
- Carta ou personagem novo entra na conta sozinho. Quando saírem cartas novas, rode
  `bin/rails dados:decks_prontos` para atualizar os decks da Konami.
