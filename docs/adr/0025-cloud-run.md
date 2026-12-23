# ADR 0025: Cloud Run enquanto a Oracle não libera a máquina

- **Data:** 17/12/2026
- **Situação:** aceita (GXP-245).

## Contexto

A Vercel pausou os projetos em 16/12/2026 (ADR 0024), e a máquina grátis da Oracle em São Paulo
ainda não tem vaga. O jogo precisava voltar ao ar sem pagar nada e sem ficar mais lento.

## Decisão

1. **Cloud Run em São Paulo**, no teste grátis de 90 dias do Google Cloud (até 18/03/2027). Sem
   o upgrade da conta, nada é cobrado; quando o teste acaba, o serviço para.
2. **As mesmas imagens da Oracle:** o Rails (`backend/Dockerfile`) e o Caddy com o front
   (`deploy/oracle/web.Dockerfile`) rodam juntos no serviço `duel-project`, com uma instância
   sempre ligada.
3. **Publicação pelo workflow Cloud Run**, a cada merge na `main`. O GitHub entra no Google
   Cloud pelo Workload Identity Federation, sem chave guardada, e os segredos saem dos secrets do
   GitHub.
4. **Nada mais da Vercel no repositório:** os cabeçalhos da página ficam em
   `frontend/cabecalhos.json` (para o `vite preview`) e no `Caddyfile`, e o monitor de uptime
   segue o workflow Cloud Run.

## Consequências

- O endereço muda para `https://gx-project-349061930173.southamerica-east1.run.app`, e desde
  23/12/2026 é `https://duel-project.cloud.run` (GXP-348). O antigo leva ao novo.
- O robô da Oracle continua tentando. Quando a máquina sair, o jogo vai para lá antes do fim do
  teste.
