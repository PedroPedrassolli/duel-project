# ADR 0028: deck automático a partir de uma carta

- **Data:** 23/12/2026
- **Situação:** aceita (GXP-352). A escolha das cartas mudou duas vezes em 24/12/2026: de dia, pela
  força (GXP-361 e GXP-363), e à noite, para seguir o arquétipo (GXP-368). A seção "Decisão" já é a
  versão da noite.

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
2. **O plano sai do que o jogador escolheu** (`Decks::Theme`), e não da coleção. Segue o plano, do mais
   perto para o mais longe: a carta que cita a escolhida pelo nome, ou é citada por ela; a da mesma família
   na engine; a da família parente (os Evil HERO para um Elemental HERO) e a que a escolhida pede pelo tipo
   ou atributo; a que ajuda o tipo dela; a do mesmo tipo.
   - **Deck começado:** cada carta que já está nele conta pelo número de cópias. O plano é o que a maioria
     diz, e uma carta solta no meio não muda o rumo.
   - **Carta com poucas ligações** (menos de 15 monstros): a montagem experimenta até 4 grupos
     (`Decks::Groups`), que são os decks prontos com mais cartas em comum e os monstros do mesmo tipo, faz
     um deck com cada um e fica com o de maior total.
3. **Decks prontos** (`Decks::ReadyDecks`): os dos personagens e 91 que a Konami vendeu
   (`decks_prontos.yml`).
4. **A força de cada carta** (`Decks::Strength`) é medida em duelos com decks sorteados dentro do
   arquétipo dela (`forca_das_cartas.yml`). Magia e armadilha que servem em qualquer deck ficam na metade do
   caminho entre a medida e os pontos escritos à mão (`cartas_coringa.yml`), porque o computador joga mal as
   que dependem do momento, como Solemn Judgment, e uma pessoa não. Carta nova, sem medida, usa a nota pelo
   texto (`Decks::Quality`).
5. **A nota é do deck inteiro** (`Decks::Combination`), e não de cada carta:
   - a carta soma a força e o quanto segue o plano (`Decks::Points`): 4 pontos por ser da família e 6 por
     citar a escolhida, ou 1,5 e 2,25 se for magia ou armadilha. A de fora perde 1,5, menos a magia coringa:
     monstro forte de fora só entra quando falta carta do plano;
   - a carta que pede outra (`Decks::Needs`) perde pontos conforme a chance de não achar o que ela pede em
     8 cartas. Assim, quem atende às que já estão no deck vale mais do que uma carta forte sozinha.
6. **A montagem** (`Decks::Composition`) põe primeiro o que a escolhida precisa para funcionar
   (`Decks::Partners`): materiais e magia da Fusão, par do Ritual, Regulador e níveis do Sincro, monstros
   do Xyz, a outra escala, as partes da Exodia e a única carta que a invoca, como Transcendent Wings para
   Winged Kuriboh LV10. Depois completa sempre com a carta que mais aumenta o total. No fim, tira cada carta
   e põe de volta a que mais ajuda as outras, até parar de melhorar.
   - São 22 monstros e 18 magias e armadilhas, com até 11 armadilhas e 4 monstros que pedem tributo (9
     quando o deck os invoca sem tributo). Sem magia que ajude, entram até 26 monstros.
   - Fica de fora a carta que impede a escolhida de entrar em campo, como Numeral Hunter num deck de Number
     39: Utopia. O Extra Deck só leva o que o Main consegue invocar (`Decks::ExtraPicks`).
   - Carta que ficaria parada na mão sai, e o lugar dela é completado de novo: magia de Ritual sem monstro de
     Ritual, Polymerization sem Fusão no Extra Deck, Toon Dark Magician Girl sem Toon World, magia que cita
     só cartas ausentes. A que o jogador escolheu nunca sai.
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

## Mudança de 24/12/2026, de dia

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

## Mudança de 24/12/2026, à noite (GXP-368)

O Pedro notou que a montagem juntava "as cartas mais fortes que você tem" sem olhar se elas combinavam, e
pediu o contrário: a combinação mais forte da coleção com a carta escolhida, ou com o que já está no deck,
seguindo o arquétipo e a intenção do jogador. Ele estava certo. A nota era de cada carta, somada sozinha, e o
deck levava umas 7 cartas da família; o resto eram quase sempre Cyber Dragon, Thunder King Rai-Oh e Breaker.

**O que mudou** está na seção "Decisão": o plano sai da escolhida, a nota é do deck inteiro e a força de cada
carta vem de 169 mil duelos com decks sorteados dentro do arquétipo dela. A regressão prevê duelos que ela não
viu melhor do que a nota pelo texto (correlação de 0,40 contra 0,35).

**Antes e depois**, com cartas sorteadas que nenhuma versão tinha visto, as mesmas mãos e os mesmos adversários:

| Coleção e carta escolhida | Duelos por versão | Antes | Agora | Cartas da família no Main |
| --- | --- | --- | --- | --- |
| Todas as cartas, carta sorteada | 320 | 79% | 81% | 8 → 21 |
| 3.000 cartas, carta sorteada | 512 | 72% | 73% | 7 → 14 |
| 1.300 cartas, carta sorteada | 512 | 54% | 55% | 3 → 5 |
| Cartas de uma época só, carta sorteada | 383 | 56% | 53% | 7 → 14 |
| **Total a partir de uma carta** | **1.727** | **64%** | **65%** | |
| Todas as cartas, dois monstros de cada família | 2.070 | 80% | 76% | 7 → 19 |
| Deck já começado, com 14 cartas de um personagem | 496 | 77% | 72% | 8 → 16 |

A margem é de 3 a 7 pontos em cada linha. A coluna da família só conta quando a escolhida tem uma.

Seguir o arquétipo quase não custou vitória, porque a força passou a ser medida dentro dele. A primeira versão,
com pesos mais altos para a família e sem as magias coringa medidas, perdia 9 pontos. Os pesos saíram destas
comparações (1.340 duelos por linha, contra 71% da versão anterior):

| Mudança a partir da primeira versão | Diferença |
| --- | --- |
| Nenhuma | -9,6 |
| Magia e armadilha do plano com 1/4 do peso | -8,6 |
| Monstro coringa sem perder pontos | -8,4 |
| Magia coringa só com a força medida | -5,5 |
| Magia coringa na média entre a medida e os pontos à mão | -4,0 |
| A média, mais a carta de fora perdendo 1,5 em vez de 3 e a magia do plano com metade do peso | -2,6 |

Com margem de 3 pontos por linha. Depois disso, o peso do grupo e da raça caiu pela metade, porque carta sem
família vencia menos com um grupo forçado. Dar 2 pontos à magia do plano, em vez de 1,5, traria mais magias da
família, mas custou 2 pontos a mais em 813 duelos.

**Um exemplo**, com o Dark Magician e todas as cartas:

| | Antes | Agora |
| --- | --- | --- |
| Monstros | Skilled Dark Magician, Magician's Rod, Breaker, Cyber Dragon, Thunder King Rai-Oh, Performapal Skullcrobat Joker, Black Luster Soldier, Sangan | Skilled Dark Magician, Magician's Rod, Magician's Robe, Dark Magician Girl, Chocolate Magician Girl, Harmonizing Magician |
| Magias e armadilhas | Só as que servem em qualquer deck | Dark Magic Curtain, Thousand Knives, Dark Magical Circle, Eternal Soul, Magician Navigation e as que servem em qualquer deck |

**O que ainda custa.** Quando a escolhida é de uma família, o deck perde uns 4 pontos, e no deck já começado,
uns 5: é o preço de seguir uma família fraca, como Fortune Lady e Reptilianne, em vez de trocá-la pelas cartas
mais fortes. O Pedro preferiu assim: o arquétipo vem antes. Os computadores não montam jogada longa: com eles,
uma carta que busca ou invoca outra rende só de 0 a 2 pontos. Com uma pessoa jogando, seguir o arquétipo deve
render mais do que esta medida mostra.

**Carta parada na mão.** Conferimos 623 decks à procura de magia de Ritual sem monstro de Ritual, Ritual sem
magia, magia de Fusão sem Fusão e monstro que só entra por uma carta ausente: nenhum saiu assim. Na versão
anterior eram 9 de 641.

## Consequências

- Montar custa de 0,1 a 0,5 s com coleções como as de hoje e 1 a 1,5 s com as 8.408 cartas. Há limite
  de 20 montagens por minuto por IP.
- Carta de época nova numa coleção quase toda antiga vence só um terço dos duelos: os personagens da época
  dela são mais fortes que as cartas em volta.
- O computador não joga como uma pessoa. Um deck de sequência longa pode ser melhor na mão de um
  jogador do que a medida mostra, e o de monstros fortes, pior.
- Carta ou personagem novo entra na conta sozinho. Quando saírem cartas novas, rode
  `bin/rails dados:decks_prontos` para atualizar os decks da Konami.
