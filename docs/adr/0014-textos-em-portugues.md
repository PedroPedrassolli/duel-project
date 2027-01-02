# ADR 0014: textos das cartas em português

- **Data:** 21/11/2026
- **Situação:** aceita (GXP-106).

## Contexto

O Pedro pediu todas as descrições das cartas em português. Das cartas do pool, 1.009 não
tinham um texto em português que pudesse aparecer: 954 nunca saíram em português, 47 mostram o
texto da época (pré-errata), que não tem tradução oficial, e 8 vieram da fonte com o português
oficial quebrado (frases sem sentido).

## Decisão

1. **Traduzimos nós mesmos os 1.009 textos**, com os termos das traduções oficiais (Cemitério,
   Invocação-Especial, Baixar, banir, PV, VIRE...). Nome de carta entre aspas usa o nome em
   português quando a carta tem um, o mesmo que a tela mostra; nome de arquétipo usa o dos
   textos oficiais ("HERÓI do Elemento", "Besta Gladiadora"); o resto fica em inglês.
2. **As traduções ficam em `db/seeds/jogo/traducoes.yml`**, escrito à mão, junto com o inglês
   que foi traduzido. A importação só usa a tradução quando esse inglês é o mesmo da carta: se o
   `dados:jogo` trouxer um texto novo, a carta volta a mostrar o inglês e o teste dos dados
   aponta qual tradução refazer.
3. **O português oficial continua valendo onde existe.** A exceção são os 29 quebrados, marcados
   com `substitui: true`.
4. **A tela avisa quando o português é nosso.** A carta guarda isso (`text_pt_unofficial`) e o
   catálogo e o duelo mostram "Tradução não oficial, feita pelo Duel Project."

## Consequências

- Toda carta do pool aparece em português; o teste dos dados garante.
- As traduções derivam dos textos da Yugipedia: seguem a CC BY-SA, como o resto da pasta.
- Uma tradução nossa pode errar um detalhe de regra. O texto em inglês continua a um toque, na
  troca de idioma do catálogo.
- **Novas eras (22/12/2026):** as 868 cartas que nunca saíram em português ganharam tradução nossa,
  com os mesmos termos. Um teste compara os números de cada tradução (ATK, DEF, PV e dano) com os do
  inglês.
- **Tudo na mesa em português (22/12/2026, GXP-339):** o Pedro ainda via texto em inglês ao ativar efeitos
  e cartas com o nome em inglês. Agora:
  - as 3.115 frases de efeito (perguntas, opções e avisos do BabelCDB) têm tradução nossa em
    `frases_dos_efeitos.yml`. A chave é um resumo da frase em inglês, porque o BabelCDB não tem licença e os
    textos dele não entram no repositório. `bin/rails dados:portugues` mostra o que falta;
  - as 908 cartas que só tinham nome em inglês ganharam o nome em português: 846 oficiais, do yaml-yugi, e
    62 nossos (`nomes_em_portugues.yml`). As nossas traduções citam as cartas por esse nome;
  - as 115 fichas que as cartas criam têm nome e texto (`fichas.yml`), e os 48 pacotes do jogo de referência
    têm o nome que o jogador vê (`nomes_dos_pacotes.yml`); o inglês continua sendo a chave;
  - os textos oficiais que diziam "End Phase" ou "Life Points" passam pelo `Catalog::PortugueseTerms`;
    desde o GXP-340 ele também acerta a grafia antiga ("activar", "adversário") e o erro de digitação
    ("mostro", "truno") de uns 260 textos, pela lista de `correcoes_do_portugues.yml`;
  - a busca, a importação de deck e o "declare o nome de uma carta" aceitam os dois idiomas;
  - testes falham se uma frase, uma ficha, um nome ou um texto ficar sem português.
- **Época VRAINS (31/12/2026):** 1.400 frases de efeito, 37 fichas, 6 nomes e 6 textos novos, com os termos de
  Link usados nas cartas oficiais: Zona de Monstros Adicional, Valor Link, Marcador de Link e co-linkado. Os 2.042
  textos oficiais da época passaram pela mesma conferência de números e de grafia.
