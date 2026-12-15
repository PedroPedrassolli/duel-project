# ADR 0023: Web Vitals em campo

- **Data:** 06/12/2026
- **Situação:** aceita (GXP-183); ampliada no GXP-222 (13/12/2026), no GXP-242 e no GXP-243 (15/12/2026).

## Contexto

O GXP-164 mediu o desempenho no laboratório (Lighthouse móvel e Playwright com rede e CPU de
celular) e pôs orçamentos na CI, mas o laboratório não diz como o site anda no celular de quem
joga. As metas são as do Web Vitals no percentil 75: LCP até 2,5 s, INP até 200 ms e CLS até
0,1. O Speed Insights da Vercel tem cota pequena no plano grátis, e o que precisamos cabe no
Rails e no banco que já temos, sem serviço novo.

Em 13/12/2026 o admin mostrou TTFB de 12 a 15 s em `/jogar` e `/desafios`, enquanto o site
respondia em 0,1 a 0,3 s medido de fora. Só com o número final não dá para separar rede lenta,
recarga da página e o próprio site: por isso cada medida passou a levar o motivo (item 9).

## Decisão

1. **O front mede com a biblioteca `web-vitals`** (Apache 2.0): LCP, INP, CLS, FCP e TTFB de
   cada visita. O `vitals.ts` e a biblioteca vêm num pedaço carregado depois da primeira tela.
2. **Um pedido por tela a cada vez que a aba fica escondida** (sair da página, trocar de aba,
   fechar o app), com `navigator.sendBeacon` (GXP-243; antes era um pedido só, na primeira
   vez). Cada pedido leva só o que foi medido depois da saída anterior, e tela sem medida nova
   não manda nada. Se o pedido falhar, ninguém percebe: a página não espera nem tenta de novo.
3. **Nada do jogador:** vão a tela de entrada pelo caminho da rota, sem ids (`/duelo/:id`, não
   `/duelo/5`), e o tipo de aparelho (`mobile` com toque, `desktop` sem). Sem conta, sem cookie
   de sessão (o `POST /api/vitals` não lê nem escreve sessão e dispensa o token CSRF, que o
   `sendBeacon` não manda; o teste de origem continua) e sem IP guardado. Navegador de teste
   automático (`navigator.webdriver`) não manda nada.
4. **Cada medida fica na tela onde aconteceu** (GXP-243): o site é de uma página só, e o LCP, o
   FCP e o TTFB são da primeira carga, então ficam na tela de entrada. O INP e o CLS são de cada
   tela: o `vitals.ts` mede com o `PerformanceObserver` (`event`, `first-input` e
   `layout-shift`) e recomeça a conta quando a rota muda. O INP da tela é a interação mais lenta
   nela (com poucas interações por tela, o percentil 98 do INP é a pior), e o CLS é a pior janela
   de pulos (até 1 s entre pulos e 5 s no total, como no Web Vitals), com o elemento do maior
   pulo dessa janela. Antes, o INP e o CLS somavam a visita inteira na tela de entrada, e em
   15/12/2026 o CLS do início apontava para elementos do duelo, das salas e do admin.
5. **Uma linha por tela visitada em `web_vitals`** (a cada saída da aba) (tela, aparelho, uma coluna por medida, em ms
   inteiros e o CLS em fração), com `check` no banco para aparelho, tamanho da tela e faixa de
   cada medida (até 60 s; CLS até 10).
6. **Limite por IP:** 60 pedidos a cada 10 minutos (Rack::Attack), como os outros contadores.
   Eram 20 quando cada visita mandava um pedido só; com um pedido por tela e por saída da aba
   (GXP-243), 20 cortariam quem troca muito de tela.
7. **Guardadas por 28 dias:** cada visita nova apaga até 500 linhas mais velhas que isso
   (`WebVitals::Cleanup`), como a limpeza dos reports, sem tarefa agendada.
8. **O admin mostra o percentil 75** de cada medida por tela (`percentile_cont(0.75)` no
   Postgres), com quantas medidas, nos últimos 7 ou 28 dias e por aparelho
   (`/api/admin/vitals` e a página *Desempenho*). Cada valor vem com a nota das metas: bom,
   precisa melhorar ou ruim.
9. **Cada medida leva o motivo** (GXP-222): a biblioteca vem pela entrada
   `web-vitals/attribution`, e a visita manda também como a página abriu (`navigation`: nova,
   recarga, voltar ou avançar, voltar da memória, pré-carregada ou restaurada), as partes do
   TTFB (`ttfb_wait` com a espera e o cache, `ttfb_dns`, `ttfb_connection` e `ttfb_request`), a
   espera para desenhar o LCP depois de ter o que mostrar (`lcp_render`) e o elemento do LCP e
   o que mais pulou no CLS (`lcp_target` e `cls_target`: o seletor que a biblioteca monta com a
   tag, o id e as classes, até 120 letras). O banco tem `check` para cada um, e o que vier fora
   do formato fica vazio sem perder a medida. O admin mostra o percentil 75 de cada parte,
   quantas visitas abriram de cada jeito e o elemento que mais apareceu (`mode()`).
10. **O LCP também vai por parte** (GXP-242): em 15/12/2026 o início no celular tinha LCP de
    6,5 s com a carta do desafiante como elemento, e a espera para desenhar era de só 77 a
    170 ms. Faltava saber se o resto era a imagem aparecendo tarde na página ou o download.
    A visita manda também `lcp_load_delay` (do TTFB até começar a baixar o elemento) e
    `lcp_load_time` (o download), que valem 0 quando o elemento é texto. O admin mostra as três
    partes do LCP juntas.

11. **A carta do desafiante baixa com prioridade alta** (GXP-243): no início ela é o maior
    elemento da tela, e a imagem passou a ir com `fetchpriority="high"`.

## Consequências

- A política de privacidade ganhou a seção "Desempenho" (versão de 06/12/2026), e a de
  13/12/2026 explica os dados do item 9, e a de 15/12/2026 os do item 10. O seletor vem de nomes do código; hoje nenhum id ou
  classe do site leva conta, duelo ou sala.
- A contagem de visitas do admin passou a contar idas a cada tela (uma visita que passa por três
  telas vira três linhas, e a tela de entrada é a única com LCP, FCP e TTFB). Linhas de antes de
  15/12/2026 ainda têm o INP e o CLS da visita inteira na tela de entrada e somem em 28 dias.
- Uma linha é pequena: com o uso de hoje, 28 dias ficam longe dos 500 MB do
  Supabase.
- A tela de uma navegação feita dentro do site (sem recarregar) não tem medida própria de
  LCP: o `web-vitals` mede a primeira carga.
