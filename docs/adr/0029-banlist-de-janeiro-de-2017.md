# ADR 0029: banlist de janeiro de 2017

- **Data:** 24/12/2026
- **Situação:** aceita (GXP-360). Troca o item 11 do ADR 0026 e a banlist do GXP-217.

## Contexto

A banlist padrão juntava duas bases: a do jogo de referência (2008) nas cartas antigas e a do TCG de
março de 2017 nas novas. Monster Gate e Reasoning, por exemplo, tinham 3 cópias livres ao lado de
Smashing Ground e Fissure limitadas. O Pedro pediu uma base só, por volta de janeiro de 2017, que não
impeça ninguém de copiar o deck de um personagem.

## Decisão

1. **A lista oficial do OCG de 1º de janeiro de 2017**, inteira, para cartas antigas e novas: 56
   proibidas, 76 limitadas e 13 semi-limitadas. As 145 estão no pool. É a única lista oficial com essa
   data (no TCG valia a de 29 de agosto de 2016), e as regras do jogo já são as do OCG. Conferida na
   [página da Konami do Japão](https://www.yugioh-card.com/japan/event/limitregulation/index.php?list=201701),
   na [Yugipedia](https://yugipedia.com/wiki/January_2017_Lists) e no
   [yaml-yugi-limit-regulation](https://github.com/DawnbrandBots/yaml-yugi-limit-regulation).
2. **14 cartas que aqui jogam com o texto antigo seguem proibidas** (`texto_antigo` no `banlist.yml`).
   Todas estavam proibidas com esse texto, e a lista oficial só as liberou junto com um texto novo, mais
   fraco: 6 em janeiro de 2015, o Dark Magician of Chaos em abril de 2015, a Sangan em abril de 2016 e 6 em
   janeiro de 2017. Se uma delas ganhar o texto novo, um teste pede para tirá-la dessa parte.
3. **Cada carta permite as cópias que o personagem que mais a usa tem no deck**, como no GXP-217. O
   `default_banlist_test.rb` monta os 62 decks, com o Extra, e falha se o validador recusar algum.
4. **O `banlist.yml` passa a ser escrito à mão** e é o único arquivo de banlist. O `dados:jogo` não o
   grava mais; ele só continua lendo os nomes da lista antiga, porque uma carta do pool
   (*Berserker Soul*) só aparece nela.

## O que muda no jogo

| | Antes | Depois |
| --- | --- | --- |
| Proibidas | 55 | 50 |
| Limitadas | 93 | 67 |
| Semi-limitadas | 36 | 24 |

- 37 cartas entram na lista, 80 saem e 16 mudam de situação.
- 36 ficam mais soltas que a base por causa dos personagens. 11 delas ficam livres: Goyo Guardian, Performage
  Damage Juggler, Performapal Monkeyboard, Performapal Skullcrobat Joker, Red-Eyes Darkness Metal Dragon,
  Speedroid Terrortop, Summoner Monk, Tour Guide From the Underworld, Infernity Launcher, Royal Oppression
  e D/D Swirl Slime.
- Dos 18 decks salvos em 24/12/2026, nenhum deixa de valer.
- O deck automático segue igual em força: com 80 cartas sorteadas, venceu 74 de 121 duelos com a lista
  nova (61%) e 72 de 121 com a antiga (60%).

## Consequências

- Personagem novo ou deck mudado afrouxa a lista sozinho, na importação. Quem escolhe o deck decide
  também o que os jogadores podem usar.
- Mudar a lista é trocar o `banlist.yml` num PR; o admin só mostra.
