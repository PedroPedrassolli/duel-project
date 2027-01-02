# ADR 0026: Novas eras

- **Data:** 22/12/2026
- **Situação:** aceita (GXP-327). A demo das telas está no GXP-326. As eras abriram para todos em 23/12/2026,
  e a chave que as escondia saiu do código em 26/12/2026 (GXP-396). A época VRAINS abriu em 02/01/2027.

## Contexto

As cartas do 5D's, do Zexal e do Arc-V entram todas juntas, e só quando tudo estiver testado. A
construção leva meses e muitos PRs. Uma branch separada por tanto tempo traria um merge enorme no
fim, e o jogo continua no ar enquanto isso.

## Decisão

1. **Durante a construção, tudo entrou na `main` atrás de uma chave no admin**, com três posições:
   ninguém, admins e todos. Quem escondia era a API, e um teste abria todas as rotas de leitura para
   nada escapar. Abrir foi um clique, e a chave ficou três dias a mais para dar para voltar atrás.
2. **Hoje o código não sabe o que é uma era nova.** São seis épocas iguais (`Card::ERAS`): o catálogo é
   um só, público, e o mesmo para todo jogador e toda sala.
3. **As cartas novas ficam num arquivo só delas** (`novas_eras.yml`), gerado do yaml-yugi, com a era
   de cada uma. O pacote que abre com uma parte da coleção conta só as cartas da época dele (ADR 0005).

4. **Uma regra só para a mesa toda**, a de 2008, com as escalas do Pêndulo nos dois cantos das
   magias. O canto só vira zona de Pêndulo quando algum deck do duelo tem carta Pêndulo, e isso fica
   gravado na partida: duelo em andamento e replay antigo não mudam.
5. **O nome Duel Project** (decisão do Pedro em 22/12) entrou no dia da abertura, no site inteiro, nos
   e-mails e no manifesto. No mesmo dia mudaram o endereço (GXP-348), o repositório,
   o canal do Slack e o nome no Jira e no Supabase (GXP-350). Ficam com o nome antigo a chave GXP
   do Jira, que está nas branches e nas automações, e o site de imagens `gx-project-imagens`,
   porque o Cloudflare Pages não renomeia.
6. **Uma trilha de personagens por época**, todas abertas desde o começo. Vencer com um deck
   mais antigo que o do personagem paga 50% a mais por época de diferença; o admin muda essa parte,
   de 0 a 200%.
7. **Os pacotes novos saem de um arquivo de temas** (`temas_dos_pacotes.yml`), escrito à mão: cada
   carta fica no primeiro pacote em que a família dela cabe. A raridade segue a impressa, com as
   mesmas partes dos pacotes do jogo, para o sorteio e a garantia de Ultra rara valerem igual.
8. **A banlist padrão ganha as cartas novas que estão na lista oficial (TCG) de março de 2017.** Trocada em
   24/12/2026 pela de janeiro de 2017, uma só para cartas antigas e novas (ADR 0029).
9. **Robôs duelam toda noite** (*Robôs da noite*, `robos.yml`): 1.000 duelos com cartas sorteadas de
   todas as épocas. A primeira rodada (22/12/2026) achou 3 duelos com problema, corrigidos no GXP-341: um ataque repetido sem fim, a
   pergunta de declarar carta sem opção no catálogo e a procura de grupos lenta da engine (ADR 0001).

## Consequências

- O próximo conteúdo grande pode usar a mesma receita: uma chave, a API como quem esconde, e um PR que
  tira as duas depois da abertura.
- O código e os nomes das cartas ficam à vista no GitHub, porque o repositório é público.
- A linha do bônus por época fica em Valores do jogo, no admin (`era_bonus`).

## Época VRAINS: a mesma receita, com menos peças (01/01/2027)

A época VRAINS também entra escondida por uma chave no admin, com as três posições: ninguém, admins e todos.

1. **O que esconde é a época de cada coisa**, que já está no banco (`era` da carta e do pacote, grupo do personagem,
   regra da missão). Não volta a coluna `upcoming`. Abrir ou fechar não grava nada nas cartas.
2. **`VrainsEra.eras(user)` diz as épocas que a pessoa vê**, e é dela que saem a lista baixada, a loja, a coleção, os
   personagens, os desafios, as missões, o conversor, o deck inicial, a validação e o deck automático. A sessão manda
   a mesma lista para o site.
3. **Nas salas vale o que está aberto para todos**, porque o outro jogador também vê a carta.
4. **Fechar não tira nada de ninguém.** O que a pessoa ganhou fica guardado, e um duelo no meio mostra a carta em
   português e com imagem.
5. O `vrains_era_test.rb` abre toda página do jogador nas três posições. Rota nova de leitura só passa depois de entrar
   na lista dele.

### Os 12 rivais e o deck inicial do VRAINS (GXP-475)

Os rivais ficam no `personagens_vrains.yml`, em dois grupos de seis, e o sexto deck inicial é o Ciclone de Dados.

- **A ordem foi medida**, e não só seguiu o anime: 4.301 duelos de teste, e todos acabaram (o mais longo teve 51
  turnos). Com o deck inicial jogado por um computador que erra de propósito, os três primeiros dão 67%, 44% e 40%
  de vitórias, e do quinto ao décimo fica entre 20% e 34%. Na média são 30%, contra 20% do Arc-V.
- **A dificuldade se acerta no nível e no ensaio, e não no deck**, para quem copiar receber o deck do personagem. Os
  três primeiros jogam no nível 1. Blue Angel, Specter e Varis não ensaiam o turno: ensaiando, venciam mais de 90%
  dos duelos contra o deck inicial.
- **Nenhum deck tem carta sem função, e todo monstro do Extra Deck tem matéria possível.** O `vrains_roster_test.rb`
  confere os 12 com a mesma leitura de cartas do deck automático, que passou a entender Ciberso e Link. Link não tem
  Nível, então não entra mais em "Nível 4 ou menos".
- **A carta-símbolo do Ai é o Templário Negro**, e não A Chegada Ciberso, que entrou em campo em 2% dos duelos.
- **O próximo rival segue as épocas.** Com o VRAINS aberto, quem termina uma trilha recebe a sugestão da época
  seguinte. Com ele escondido, a sugestão é a de antes: a primeira trilha que ainda tem rival.
