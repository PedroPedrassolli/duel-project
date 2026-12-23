# ADR 0026: Novas eras (até o Arc-V) atrás de uma chave

- **Data:** 22/12/2026
- **Situação:** aceita (GXP-327). A demo das telas está no GXP-326.

## Contexto

As cartas do 5D's, do Zexal e do Arc-V entram todas juntas, e só quando tudo estiver testado. A
construção leva meses e muitos PRs. Uma branch separada por tanto tempo traria um merge enorme no
fim, e o jogo continua no ar enquanto isso.

## Decisão

1. **Tudo entra na `main`, escondido.** Cartas e pacotes novos nascem com `upcoming` ligado no
   banco; personagens, num arquivo só deles (`novos_personagens.yml`), cada um na trilha da sua era.
2. **Uma chave só, no admin** (`game_settings`, `new_eras`), com três posições: ninguém (o
   padrão), admins e todos. Abrir é um clique, e voltar atrás é outro.
3. **Quem esconde é a API**, não a tela. Toda consulta que mostra conteúdo ao jogador passa por
   `shown_to(user)`: o catálogo, a loja, o conversor, a coleção, os personagens, as receitas, o
   avatar, a importação e a validação de deck. O catálogo fica em duas versões na memória, e a do
   teste dos admins sai como `private`, para nenhum cache servir a outra pessoa.
4. **Sala é para todos:** a carta nova só vale numa sala quando a chave está em todos, porque o
   outro jogador também a veria na mesa. No duelo, a mesa usa o catálogo que os jogadores daquela
   partida veem. Se a chave fechar no meio, ou num replay de antes, ela manda a carta nova inteira,
   em português e com a imagem.
5. **Rota nova não escapa:** o `upcoming_content_test.rb` abre todas as rotas de leitura do jogador
   com uma carta, um pacote e um personagem escondidos, e falha se algo aparecer ou se uma rota
   nova não estiver na lista dele.

6. **As cartas novas ficam num arquivo só delas** (`novas_eras.yml`), gerado do yaml-yugi, com a era
   de cada uma. O pacote que abre com uma parte de todas as cartas continua contando só as do jogo
   de referência.

7. **Uma regra só para a mesa toda**, a de 2008, com as escalas do Pêndulo nos dois cantos das
   magias. O canto só vira zona de Pêndulo quando algum deck do duelo tem carta Pêndulo, e isso fica
   gravado na partida: duelo em andamento e replay antigo não mudam.
8. **O nome Duel Project** (decisão do Pedro em 22/12) entrou no dia da abertura, no site inteiro, nos
   e-mails e no manifesto. No mesmo dia mudaram o endereço (GXP-348), o repositório,
   o canal do Slack e o nome no Jira e no Supabase (GXP-350). Ficam com o nome antigo a chave GXP
   do Jira, que está nas branches e nas automações, e o site de imagens `gx-project-imagens`,
   porque o Cloudflare Pages não renomeia.
9. **Quatro trilhas de personagens**, uma por época, todas abertas desde o começo. Vencer com um deck
   mais antigo que o do personagem paga 50% a mais por época de diferença; o admin muda essa parte,
   de 0 a 200%, junto da chave.
10. **Os pacotes novos saem de um arquivo de temas** (`temas_dos_pacotes.yml`), escrito à mão: cada
   carta fica no primeiro pacote em que a família dela cabe. A raridade segue a impressa, com as
   mesmas partes dos pacotes do jogo, para o sorteio e a garantia de Ultra rara valerem igual.
11. **A banlist padrão ganha as cartas novas que estão na lista oficial (TCG) de março de 2017**
   (`banlist_novas_eras.yml`), a última antes das cartas Link. As de hoje não mudam. Como sempre, ela
   só vale nas salas com banlist, e afrouxa para o deck de cada personagem caber nela.
12. **Robôs duelam toda noite** (*Robôs da noite*, `robos.yml`): 1.000 duelos com cartas sorteadas de
   todas as épocas. A chave só abre para todos depois de 7 noites seguidas sem trava. A primeira rodada
   (22/12/2026) achou 3 duelos com problema, corrigidos no GXP-341: um ataque repetido sem fim, a
   pergunta de declarar carta sem opção no catálogo e a procura de grupos lenta da engine (ADR 0001).

## Consequências

- Fechar de novo não apaga nada: o que o jogador ganhou some das telas e volta quando abrir.
- O código e os nomes das cartas ficam à vista no GitHub, porque o repositório é público. A chave
  esconde o conteúdo no jogo, não o fato de que ele vem aí.
- Um deck com carta escondida continua salvo, mas não vale até a chave abrir.
- Depois da abertura e de um tempo sem precisar voltar, a chave e a coluna saem.
