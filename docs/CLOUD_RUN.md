# Cloud Run (enquanto a Oracle não libera a máquina)

A Vercel pausou a conta em 16/12/2026. Até a máquina da Oracle sair ([ORACLE.md](ORACLE.md)),
o jogo roda no Cloud Run em São Paulo, dentro do teste grátis de 90 dias do Google Cloud. O teste
não cobra nada enquanto ninguém faz o upgrade da conta. Quando acaba, o serviço para sozinho.

## Como funciona

- O workflow **Cloud Run** (`cloud-run.yml`) roda a cada push na `main` e pelo botão. Ele monta
  a imagem do Rails (`backend/Dockerfile.vercel`) e a do Caddy com o front
  (`deploy/oracle/web.Dockerfile`), manda as duas para o Artifact Registry e publica o serviço
  `gx-project` descrito em `deploy/cloudrun/servico.json`.
- As duas imagens rodam juntas no mesmo serviço: o Caddy atende na porta 8080 e repassa
  `/api` e `/up` para o Rails em `localhost:3000`. O Caddy só sobe depois do `/up` do Rails.
- Fica sempre uma instância ligada, para o jogo não demorar a acordar. Até 3 nos picos.
- O GitHub entra no Google Cloud sem chave guardada (Workload Identity Federation), só pelos
  repositórios do Pedro. O projeto, o provedor e a conta de serviço ficam no topo do workflow;
  nenhum deles é segredo.
- Os segredos são os mesmos do GitHub que a Oracle usa. Sem o secret `SECRET_KEY_BASE`, o
  workflow reaproveita o que já está no serviço, ou gera um na primeira vez.
- O endereço é `https://gx-project-<número do projeto>.southamerica-east1.run.app`.

## Conta (uma vez)

1. Em console.cloud.google.com, criar a conta e ativar o teste grátis. Nunca clicar em
   "Ativar conta completa".
2. No Cloud Shell, rodar o script que cria o Artifact Registry `projetos`, a conta de serviço
   `github-deploy` e o provedor `github` do Workload Identity, e copiar as três linhas que ele
   escreve para o topo do workflow.
