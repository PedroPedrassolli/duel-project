# Dados do jogo de referência

Cartas, pacotes, deck inicial, conversor e desafios do jogo de referência, tirados da
Yugipedia em 07/11/2026 (atualizados em 14/12/2026) pelo `bin/rails dados:jogo`. O `disponibilidade.yml`, o
`personagens.yml`, o `novos_personagens.yml`, o `banlist.yml`, o `temas_dos_pacotes.yml`, o
`capas_dos_pacotes.yml`, o `traducoes.yml` e os quatro arquivos de nomes, frases e fichas em português são escritos à mão. As decisões estão no [ADR 0006](../../../../docs/adr/0006-dados-do-jogo.md).

| Arquivo | O que tem | Anexo B |
| --- | --- | --- |
| `cartas.yml` | 3.499 cartas: nome atual, nome no jogo (quando mudou depois), passcode ou o número interno do jogo (versões do anime), o passcode da impressão posterior das cartas do anime, tipo, atributo, raça, nível, ATK, DEF, o texto em inglês e, quando a carta saiu em português, nome e texto em português, e a fonte | 1 |
| `pacotes.yml` | 48 pacotes na ordem da loja: preço em DP, cartas por pacote, tamanho e cada carta com a raridade | 2 |
| `disponibilidade.yml` | como cada pacote fica disponível (escrito à mão) | 2 |
| `decks_iniciais.yml` | o deck inicial de cada época (DM, GX, 5D's, ZEXAL, Arc-V e, com a época aberta, VRAINS): as cartas, a capa, as 3 Destiny, o que ele ensina e os três passos da tela de receber (escrito à mão; ADR 0009, item 10) | 4 |
| `conversor.yml` | grupos de 10 a 99 cartas | 5 |
| `desafios.yml` | os 104 desafios, com o texto original em inglês | 6 |
| `banlist.yml` | banlist padrão: a oficial do OCG de 1º de janeiro de 2017 e as 14 cartas que jogam com o texto antigo (na importação, cada carta passa a permitir as cópias que o personagem que mais a usa tem no `personagens.yml` ou no `novos_personagens.yml`; escrito à mão, ADR 0029) | 8 |
| `banlist_vrains.yml` | a lista que entra quando a época VRAINS abre: a oficial do OCG de 1º de janeiro de 2020 e as 16 cartas que jogam com o texto antigo (escrito à mão; ADR 0029) | — |
| `extras.yml` | cartas que saem por DLC, num minigame e no reconhecimento de UMD | 1 |
| `personagens.yml` | os personagens da F5 na ordem, com o deck de cada um, as trocas e a carta-símbolo (escrito à mão, a partir das listas da Yugipedia; ADR 0013) | — |
| `novos_personagens.yml` | os 32 personagens do 5D's, do ZEXAL e do Arc-V, uma trilha por época, com o deck, o prêmio e a carta-símbolo de cada um (escrito à mão; ADRs 0026 e 0027) | — |
| `personagens_vrains.yml` | os 12 rivais do VRAINS, na ordem medida em duelos com o deck inicial da época, com o deck e a carta-símbolo de cada um; só aparecem com a época aberta (escrito à mão; ADRs 0026 e 0027) | — |
| `personagens_dm.yml` | os 20 rivais da era DM; as quatro lendas, que fecham a trilha dela, estão no `personagens.yml` (escrito à mão; ADR 0030) | — |
| `traducoes.yml` | nossa tradução para o português dos 1.901 textos sem tradução oficial que possa aparecer, com o inglês traduzido ao lado (escrito à mão; ADR 0014) | 1 |
| `nomes_em_portugues.yml` | o nome em português das 914 cartas que os outros arquivos trazem só em inglês: 846 oficiais (yaml-yugi) e 68 nossos (ADR 0014) | — |
| `frases_dos_efeitos.yml` | as 4.524 frases de efeito em português, com um resumo do inglês como chave (escrito à mão; ADR 0014) | — |
| `fichas.yml` | nome e texto das 152 fichas que as cartas criam e, em 44 delas, a imagem ou o desenho que substitui a do YGOPRODeck (escrito à mão; ADRs 0006 e 0014) | — |
| `nomes_dos_pacotes.yml` | o nome em português dos 48 pacotes do jogo de referência (escrito à mão; ADR 0014) | — |
| `novas_eras.yml` | 4.921 cartas que vêm depois do jogo, até o fim do Arc-V (ADR 0026): 110 que faltavam até julho de 2008, 1.452 do 5D's, 1.593 do ZEXAL e 1.766 do Arc-V (gerado por `bin/rails dados:novas_eras`) | — |
| `vrains.yml` | 2.048 cartas da época VRAINS, até março de 2020, com o número de Link e as setas dos 291 monstros Link (gerado por `bin/rails dados:vrains`) | — |
| `cartas_do_dm.yml` | as 2.072 cartas da era DM, pelo nome: as que a Konami numerou até o fim de 2004. As outras antigas são do GX (ADR 0030; gerado por `bin/rails dados:cartas_do_dm`) | — |
| `pacotes_por_epoca.yml` | os pacotes de cada época na loja: a época, a capa e o preço dos de DM e GX, como abrem os do 5D's em diante que não seguem o `novos_pacotes.yml`, e os pacotes novos com as cartas que mudaram de lugar (escrito à mão; ADRs 0005 e 0030) | — |
| `temas_dos_pacotes.yml` | os temas dos pacotes novos: a época, a faixa, as famílias de cartas de cada um e o personagem que abre os do topo (escrito à mão) | — |
| `capas_dos_pacotes.yml` | a capa de cada pacote do `novos_pacotes.yml` (escrito à mão) | — |
| `novos_pacotes.yml` | os 111 pacotes novos, 34 deles do VRAINS, com o preço, o jeito de abrir e cada carta com a raridade (gerado por `bin/rails dados:novos_pacotes`) | — |
| `decks_prontos.yml` | 91 decks que a Konami vendeu, com as cartas do nosso pool; a montagem automática lê deles o que joga junto com uma carta sem família (ADR 0028; gerado por `bin/rails dados:decks_prontos`) | — |
| `decks_prontos_vrains.yml` | a mesma lista com os decks vendidos na época VRAINS, 100 ao todo, que vale quando ela abre (gerado por `bin/rails dados:decks_prontos`) | — |
| `cartas_coringa.yml` | cartas que servem em quase qualquer deck, com os pontos que cada uma ganhou à mão; entram na conta de `forca_das_cartas.yml` (ADR 0028) | — |
| `arquetipos.yml` | as cartas centrais de 253 arquétipos, tiradas de listas de torneio, de guias e de jogadores da época; a montagem automática prefere elas. Os que têm `epoca` só valem para quem tem carta dela (escrito à mão; ADR 0028) | — |
| `forca_das_cartas.yml` | quanto cada carta ajuda um deck a vencer, em pontos percentuais por cópia (aprendido em duelos entre computadores com coleções de todo tamanho; ADR 0028) | — |
| `forca_no_pendulo.yml` | a mesma conta, medida dentro de decks de Pêndulo e usada só neles, porque ali um monstro forte de Nível 5 a 7 entra sem tributo (ADR 0028) | — |
| `cobertura.yml` | o pool cruzado com a engine e as imagens: as exceções à regra geral, com a decisão de cada carta (gerado por `bin/rails dados:cobertura`) | GXP-7 |
| `impressoes.yml` | a impressão em inglês que cada uma das 48 cartas pré-errata e 3 do anime mostram (escrito à mão) | — |
| `artistas.yml` | a carta em HD que um artista montou para 39 cartas que só existem no anime e no jogo: autor, página e endereço da imagem (escrito à mão) | — |
| `correcoes_do_portugues.yml` | o que é acertado no texto oficial em português: termo em inglês, grafia antiga e erro de digitação (escrito à mão) | — |

Os itens 9 (Destiny Draw) e 10 (PV do Tag) estão no ADR 0001.

Para gravar o catálogo no banco: `bin/rails catalogo:importar`. Ele usa o código da engine
do `cobertura.yml`, deixa de fora as cartas que saíram do pool e monta a lista dos pacotes
que juntam outros. Pode rodar quantas vezes quiser. Mudou o pool ou a engine (submódulos)?
Rode também o workflow *Imagens das cartas*: ele baixa do YGOPRODeck só as imagens que ainda
não estão no ar, das cartas do pool e das fichas que elas criam.

## Fonte e licença

- Cada `fonte` é o número da revisão da página lida na Yugipedia:
  `https://yugipedia.com/index.php?oldid=N`. O título das páginas tem o nome do jogo, que não
  entra no repositório (ADR 0003); o número leva à página exata.
- As listas e os textos vêm da Yugipedia, sob
  [CC BY-SA](https://yugipedia.com/wiki/Yugipedia:Licensing), reorganizados por nós. Crédito:
  colaboradores da Yugipedia. **Estes arquivos seguem a CC BY-SA, não a AGPL do código.**
- Para atualizar, rode `bin/rails dados:jogo` (uns 3 minutos: pede de 50 em 50 páginas, com
  pausa entre os pedidos). Ele regrava os arquivos gerados e mostra as conferências abaixo.

## Novas eras (22/12/2026)

- Os dados vêm do [yaml-yugi](https://github.com/DawnbrandBots/yaml-yugi), que organiza os da
  Yugipedia (CC BY-SA) com os números da Konami. Clone o repositório e rode
  `bin/rails "dados:novas_eras[/caminho/yaml-yugi/data/cards]"`. Os decks prontos saem da mesma pasta,
  com `bin/rails "dados:decks_prontos[/caminho/yaml-yugi/data/cards]"`.
- A era sai do número da carta na Konami: até 7.935 é do tempo do jogo, até 9.574 é 5D's, até
  11.209 é ZEXAL e até 13.033 é Arc-V. Todo monstro Pêndulo é do Arc-V. As 4 cartas Cyberse que
  saíram no fim dele já são do VRAINS e ficam fora.
- Os tipos do monstro (Regulador, Efeito...) vêm da engine, porque a linha impressa nem sempre traz
  todos. As 3.418 cartas que os dois arquivos têm em comum batem em tipo, atributo, raça, nível, ATK
  e DEF.
- Carta com o nome de uma do anime que já está no pool não entra de novo. Todas usam o script
  oficial de hoje, sem pré-errata.
- Os pacotes saem do `temas_dos_pacotes.yml`: mudou um tema, rode
  `bin/rails "dados:novos_pacotes[/caminho/yaml-yugi/data/cards]"`. A raridade segue a impressa na
  primeira coleção japonesa, com 10% de Ultra raras, 13% de Super raras e 18% de Raras em cada um.
- 868 nunca tiveram texto em português: são tradução nossa, no `traducoes.yml`. O
  `translations_test.rb` não deixa nenhuma carta ficar sem texto e compara os números de cada
  tradução com os do inglês.

## Época nova: a ordem dos arquivos

Cada passo lê o que o anterior gravou. `PASTA` é a pasta `data/cards` do yaml-yugi.

1. As cartas: `bin/rails "dados:vrains[PASTA]"`. O arquivo entra na lista `NEW_CARDS` do `lib/game_data/pool.rb`,
   e daí os outros comandos, as imagens e os testes já contam com ele.
2. O português: `bin/rails catalogo:importar` e depois `bin/rails dados:portugues`, que mostra as frases e as fichas
   que faltam. Os nomes e os textos que faltam aparecem no `translations_test.rb`.
3. A cobertura: `bin/rails dados:cobertura`, que confere os scripts e as imagens.
4. Os decks prontos: `bin/rails "dados:decks_prontos[PASTA]"`.
5. Os pacotes: os temas no `temas_dos_pacotes.yml` e `bin/rails "dados:novos_pacotes[PASTA]"`.
6. As imagens: o workflow *Imagens das cartas*, opção `jogo` para o VRAINS e as fichas, e `novas` para do 5D's ao
   Arc-V. Cada site do Cloudflare Pages aceita 20 mil arquivos, e um teste avisa antes de passar.

## Conferências (14/12/2026)

- **3.499 cartas**; a página do jogo diz 3.501. As 5 que faltam não estão em nenhuma das
  listas lidas.
- *Checkered Flag 2*: 3.477 cartas pela regra, igual à página. *Checkered Flag 1*: 2.268 pela
  regra; a página diz 2.267.
- 78 cartas são do anime: 77 têm o número interno do jogo e não têm passcode; 1 não tem
  nenhum dos dois.
- 3 cartas oficiais foram impressas sem passcode (a página diz "none"): os deuses egípcios do
  reconhecimento de UMD, marcados com `sem_passcode`. O jogo dá a versão original de Rá e de
  Obelisco, que não pode ser usada em duelo; o gerador fica com a carta oficial de mesmo nome.
- 212 cartas mudaram de nome depois do jogo (`nome_no_jogo`).
- 2.224 monstros, 723 magias e 552 armadilhas, todos com texto em inglês; 2.581 têm nome e
  2.527 têm texto em português. Com o `traducoes.yml`, toda carta do pool tem texto em português:
  1.006 são tradução nossa (951 sem tradução oficial, 47 com o texto da época e 8 com o oficial
  quebrado na fonte). 26 monstros têm ATK "?" e 19 têm DEF "?" (ficam sem valor).
- A atualização de 14/12/2026 trouxe 248 revisões novas: 5 textos em inglês e 7 em português
  mudaram, e 4 cartas ganharam nome em português. *The Big Saturn*, *Unifrog* e *Lord of
  Darkness* passaram a ter o texto oficial em português, que substituiu a tradução nossa.
- Título do jogo sem página própria cai na página do nome puro, que às vezes é de um pacote,
  arquétipo ou episódio. Só vale página com a caixa de uma carta: o gerador tenta
  `Nome (card)`, depois a página que o aviso do topo indica e, por último, uma carta com o
  mesmo nome em outra caixa de letras ("Feeds On Life" e "Feeds on Life").

## Cobertura na engine e nas imagens (`cobertura.yml`)

Regra geral: a carta entra na engine pelo próprio passcode, com o script oficial (carta Normal
não tem script) e a imagem do YGOPRODeck. Em 14/12/2026:

- 3 cartas oficiais impressas sem passcode usam a carta da engine de mesmo nome, com o script
  e a imagem oficiais (`sem_passcode`).
- 3.418 cartas oficiais: todas têm dados no BabelCDB e imagem; 617 são Normais; 48 usam o
  script antigo (pré-errata), porque o jogo é de 2008, e mostram o texto da época (`texto` e
  `fonte_texto` no `cobertura.yml`). Outras 4 têm script pré-errata, mas ele não segue a
  versão de 2008 em inglês, que joga como a de hoje: *Toon World*, *Dragon Seeker*,
  *Amazoness Fighter* e *Blue-Eyes Ultimate Dragon* usam o script oficial.
- 78 cartas do anime: 61 usam o script não oficial da versão de video game (ou do anime);
  5 não têm script e usam a carta que o OCG imprimiu depois (`passcode_oficial` no
  `cartas.yml`), e o jogador vê os dados dela (`impressao`); **12 ficam fora do pool** até
  alguém escrever o script.
- Toda carta tem imagem: a do anime usa a da impressão de mesmo nome ou a que o YGOPRODeck
  montou, e a pré-errata, a impressão de `imagens_da_epoca.yml` (ADR 0006, item 9).

## O que não veio da fonte (respostas do Pedro ao Anexo C, 07/11/2026)

- **Regra de subida de nível** (item 7): a Yugipedia não traz. Ficou uma regra inspirada
  no jogo: 1 nível a cada 1.000 DP ganhos (escopo, 3.5).
- **Chances por raridade** (item 3): a Yugipedia não traz. Ficaram os pesos 75, 18, 5 e 2
  (escopo, 3.4).
- **8 pacotes** que no jogo dependem de minigame, torneio ou história e as **18 cartas**
  que não saem em pacote (`extras.yml`): saem por missões
  (`backend/db/seeds/missoes.yml`).
- **Reconhecimento de UMD** (GXP-233, 14/12/2026, a pedido do Pedro): as 3 cartas do
  `extras.yml` (umd) e os dois pacotes dos discos saem por um código secreto por disco
  (`backend/db/seeds/codigos.yml`), que também dá 10.000 DP.
