# ADR 0028: deck automático a partir de uma carta

- **Data:** 23/12/2026
- **Situação:** aceita (GXP-352). A escolha das cartas mudou em 24/12/2026 (GXP-361 e GXP-363): veja
  "Mudança de 24/12/2026".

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
   (`decks_prontos.yml`).
4. **O tema** (`Decks::Theme`) são as cartas ligadas à escolhida. Quando elas não chegam a 18 monstros,
   entra o grupo mais forte que combina com ela: um deck pronto, uma família ou uma raça.
5. **A nota de cada carta** (`Decks::AutoBuild`) soma o quanto ela é do tema, a força dela
   (`Decks::Quality`: ataque com que entra em campo, tributos, busca, compra, destruição e os defeitos)
   e os pontos de quem serve em qualquer deck (`cartas_coringa.yml`).
   - **Dois decks, um escolhido:** a montagem faz o deck da família inteira da escolhida e o do núcleo
     dela com as cartas mais fortes da coleção, compara a força média dos dois e fica com o melhor. A
     família ganha 1 ponto por jogar junta (GXP-363). Só vale para monstro do Main com pelo menos 12
     monstros da família na coleção.
   - **Carta sem função não entra** (`Decks::Needs`): magia que busca Guerreiro num deck sem Guerreiros,
     carta que cita outra ausente. Nem carta que impede a escolhida de entrar em campo, como Numeral
     Hunter num deck de Number 39: Utopia.
   - **O que a carta escolhida precisa entra primeiro** (`Decks::Partners`): materiais e magia da Fusão,
     par do Ritual, Regulador e níveis do Sincro, monstros do Xyz, a outra escala, as partes da Exodia.
   - São 22 monstros e 18 magias e armadilhas, com até 11 armadilhas e 4 monstros que pedem tributo
     (9 quando o deck os invoca sem tributo).
6. **O Extra Deck** só leva o que o Main consegue invocar (`Decks::ExtraPicks`).
7. **Época:** carta mais nova que a escolhida só entra se tiver ligação direta com ela, para o deck
   continuar servindo nas salas com limite de época sempre que der.
8. **Sem fingir** (`Decks::BuildReport`): a resposta diz quantas cartas combinam, quais faltam para a
   escolhida funcionar e se o deck saiu fraco. Fraco é a nota média das cartas abaixo de -0,5: em mais
   de 19 mil duelos de teste, decks abaixo disso venceram 25%, e os outros, 57%.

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

## Mudança de 24/12/2026

O Pedro pediu para conferir se a montagem funciona em todas as épocas e para melhorar as cartas que ela
põe no deck. O alvo dele: 80% de vitórias, e 90% quando a carta escolhida é forte.

**O que estava errado.** A montagem funcionava em todas as épocas, mas dava ao tema o peso que era da
força: cartas fracas entravam só por serem da mesma família. Também dava nota alta a monstro que ataca
forte e se destrói depois, a quem só entra em campo com uma condição rara e a magia que buscava carta
ausente.

**O teto.** Escrevemos 22 decks fortes à mão, com todas as cartas. Eles venceram 74% dos 528 duelos, e o
melhor, 96%. Com cerca de 430 cartas de uma época só, uma busca de 5 mil duelos não passou de 45% em GX,
44% em 5D's, 37% em ZEXAL e 29% em Arc-V: com poucas cartas o limite é a coleção.

**Resultado com todas as cartas**, com cartas escolhidas sorteadas e a banlist de 2017:

| Época da carta | Antes (825 duelos) | Agora (1.664 duelos) |
| --- | --- | --- |
| GX | 55% | 78% |
| 5D's | 63% | 81% |
| ZEXAL | 60% | 79% |
| Arc-V | 53% | 70% |
| **Total** | **58%** | **77%** |

Quando a escolhida é um monstro forte, o deck vence 86% de 360 duelos (93% em GX), e 11 das 40 cartas
testadas passam de 90%. Com 3.000 cartas a montagem vence cerca de 70%, e com 1.300, cerca de 60%; antes,
46% e 43%. O Arc-V fica atrás porque o computador joga mal o Pêndulo: decks em volta de
um monstro Pêndulo venceram 40%.

**O conjunto, e não cada carta (GXP-363).** O Pedro lembrou que forte é o grupo de cartas, não a carta.
Os duelos confirmam: um deck só de Machina ou só de Ancient Gear vence bem mais do que a soma das cartas
dele faria esperar. Comparamos então, com a mesma carta escolhida e a mesma coleção, o deck da família
inteira com o do núcleo dela (de 6 a 12 cartas) mais as cartas mais fortes:

| Coleção | Família inteira | Núcleo e as mais fortes |
| --- | --- | --- |
| Todas as cartas, 28 famílias | 78% de 504 | 83% de 504 |
| 3.000 cartas, 188 cartas escolhidas | 64% de 940 | 71% de 940 |
| Das duas, só quando a família perde até 1 ponto de força média | 68% de 210 | 66% de 210 |

A última linha virou a regra: a família inteira fica quando não custa vitória, e assim o deck gira mais em
torno da carta escolhida. Testamos aceitar uma perda de até 2,5 pontos e custou caro: nos 31 decks que
mudaram, as vitórias foram de 73% para 54%. A lista de temas fortes, que era escrita à mão, saiu: nas 15
cartas em que ela mandava a família inteira e a conta escolheu o núcleo, foi de 62% para 79%. Para carta
sem família, juntar um grupo forte da mesma raça venceu 78%, e as mais fortes soltas, 83%: ficou como
estava. No fim, nas 28 cartas escolhidas em que o deck mudou, as vitórias foram de 73% para 77%.

O peso da família no núcleo também foi medido: com 0,18 em vez de 0,3 o deck vence 3 pontos a mais (80%
contra 76%) com todas as cartas e nada a mais com coleções de 3.000, e fica só com umas 7 cartas da
família, em vez de 11. Ficou 0,3, para o deck ainda ser da carta escolhida.

**Procuramos algo pronto** antes de seguir com a nossa conta:

| Projeto | O que faz | Por que não serve |
| --- | --- | --- |
| ygopro-core (a nossa engine) | Joga o duelo | Não tem nada de montagem |
| WindBot-Ignite | Joga com 33 listas fixas | Não monta deck |
| ygo-random-deck-generator | Tema, apoio, cartas de sempre e conferência final, como a nossa | Não olha a coleção nem mede a força, e não tem licença |
| yugioh-assistant | Preenche o modelo de um tema do formato atual | Os temas são de depois do Arc-V |
| yugioh-deck-archive (MIT) | 599 decks de jogos e do anime | 180 deles, com os mesmos bots, venceram 36% |

## Consequências

- Montar custa de 0,1 a 0,5 s com coleções como as de hoje e 1 a 1,5 s com as 8.408 cartas. Há limite
  de 20 montagens por minuto por IP.
- Carta de época nova numa coleção quase toda antiga vence só um terço dos duelos: os personagens da época
  dela são mais fortes que as cartas em volta.
- O computador não joga como uma pessoa. Um deck de sequência longa pode ser melhor na mão de um
  jogador do que a medida mostra, e o de monstros fortes, pior.
- Carta ou personagem novo entra na conta sozinho. Quando saírem cartas novas, rode
  `bin/rails dados:decks_prontos` para atualizar os decks da Konami.
