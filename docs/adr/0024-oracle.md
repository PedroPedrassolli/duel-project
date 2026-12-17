# ADR 0024: servidor na Oracle Always Free

- **Data:** 16/12/2026
- **Situação:** aceita (GXP-245).

## Contexto

Em 16/12/2026 a Vercel pausou todos os projetos do time no Hobby pela Fluid Provisioned
Memory (360 GB-h por mês). O container do Rails tem 2 GB fixos no Hobby e é cobrado por todo
o tempo em que fica ligado, inclusive os minutos parado antes de desligar, não só pelo tempo
de cada pedido como o ADR 0004 estimava. Com uns 6 h de partidas por dia (14 e 15/12), só o
GX passa do limite, e a meta é aguentar 5 pessoas jogando o dia todo sem ficar mais lento.

## Decisão

O site inteiro sai da Vercel para uma máquina Ampere A1 da Oracle Always Free, em São Paulo
(o banco continua no Supabase de São Paulo, como pede o ADR 0004):

1. **Máquina:** `VM.Standard.A1.Flex` com 2 OCPUs e 6 GB, Ubuntu 24.04, sempre ligada, que
   também vai receber os outros três projetos pessoais (portfólio, Simples Nacional e
   br_validators). O
   Always Free cobre até 2 OCPUs e 12 GB ligados o mês todo e 10 TB de saída por mês. Sem o
   upgrade da conta, a Oracle não cobra nada.
2. **Compose com dois serviços** (`deploy/oracle/compose.yml`): o `backend` é a mesma imagem
   do `backend/Dockerfile`; o `web` é o Caddy com o build do front, os mesmos cabeçalhos
   do `frontend/cabecalhos.json`, gzip e zstd, e o proxy de `/api` e `/up` para o Rails. O Caddy pede e
   renova o certificado sozinho.
3. **Deploy pelo workflow Oracle:** grava o `.env` a partir dos secrets do GitHub, baixa o
   commit e monta as imagens na própria máquina. Nenhum registro de imagens nem token novo,
   só a chave SSH. Em PR que muda o deploy, o mesmo workflow monta as imagens num runner ARM.
4. **6 GB, não 12:** a Oracle pode parar uma máquina Always Free que passe 7 dias com CPU,
   rede e memória (no A1) abaixo de 20%. Os quatro projetos parados usam mais de 1,2 GB (20%
   de 6 GB), mas menos de 2,4 GB (20% de 12 GB). O swap de 4 GB do `cloud-init.yml` cobre o
   build.
5. **Criação por robô:** São Paulo vive sem vaga para o Ampere grátis. O workflow
   *Oracle máquina* tenta a cada minuto pela API da Oracle, libera as portas 80 e 443 e se
   desliga quando consegue. O upgrade para Pay As You Go dá prioridade, mas permite cobrança.

## Alternativas consideradas

- **Ficar na Vercel com menos uso:** a memória do Hobby não diminui e 5 jogadores o dia todo
  passam do limite de qualquer jeito.
- **Google Cloud Run em São Paulo:** rápido e sem servidor para cuidar, mas a saída de dados
  para o Brasil é cobrada desde o primeiro GB, o polling de 2 s passa dos 2 milhões de pedidos
  grátis e não há teto de gasto.
- **Render, Koyeb, Fly e Railway:** dormem, ficam longe (EUA ou Europa) ou não têm plano grátis.

## Consequências

- O endereço muda para o nome escolhido no passo 4 do `docs/ORACLE.md`.
- Atualizar o Ubuntu e o Docker da máquina passa a ser nosso (`apt upgrade` de vez em quando).
- Quando a Oracle estiver no ar: o Uptime passa a olhar o endereço novo, o deploy roda depois
  de cada merge, e o `vercel.json` deixa de subir o backend.
- O `vite.config.ts` ainda lê os cabeçalhos do `vercel.json`; o Caddyfile repete o mesmo CSP.
