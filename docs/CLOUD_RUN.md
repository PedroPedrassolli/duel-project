# Cloud Run

O jogo roda no Cloud Run em São Paulo, dentro do teste grátis de 90 dias do Google Cloud (até
18/03/2027). O teste não cobra nada enquanto ninguém faz o upgrade da conta. Quando acaba, o
serviço para sozinho. Até lá, o robô do *Oracle máquina* segue tentando a máquina grátis da Oracle
([ORACLE.md](ORACLE.md)), que fica de vez quando sair. A decisão está no
[ADR 0025](adr/0025-cloud-run.md).

## Como funciona

- O workflow **Cloud Run** (`cloud-run.yml`) roda a cada push na `main`, pelo botão e
  depois de cada merge automático (o *Auto-merge* chama ele, porque o merge feito pelo robô não
  dispara o push). Ele monta
  a imagem do Rails (`backend/Dockerfile`) e a do Caddy com o front
  (`deploy/oracle/web.Dockerfile`), manda as duas para o Artifact Registry e publica o serviço
  `gx-project` descrito em `deploy/cloudrun/servico.json`.
- As duas imagens rodam juntas no mesmo serviço: o Caddy atende na porta 8080 e repassa
  `/api` e `/up` para o Rails em `localhost:3000`. O Caddy só sobe depois do `/up` do Rails.
- Fica sempre uma instância ligada, para o jogo não demorar a acordar. Até 3 nos picos.
- O build do front gera uma cópia em brotli e outra em gzip de cada arquivo de texto, e o Caddy
  manda a que o navegador aceita (`precompressed` no `Caddyfile`). A página
  vai com `Cache-Control: no-cache`: o navegador sempre confere se há versão nova, senão uma página
  guardada de antes do deploy pediria scripts de `/assets/` que já não existem. Os arquivos de
  `/assets/` têm hash no nome e ficam guardados por um ano.
- A CI monta a imagem do site em todo PR e confere a compressão e o cache (job *Site*). O
  workflow confere de novo em produção depois de publicar.
- O GitHub entra no Google Cloud sem chave guardada (Workload Identity Federation), só pelos
  repositórios do Pedro. O projeto, o provedor e a conta de serviço ficam no topo do workflow;
  nenhum deles é segredo.
- Os segredos são os mesmos do GitHub que a Oracle usa. Sem o secret `SECRET_KEY_BASE`, o
  workflow reaproveita o que já está no serviço, ou gera um na primeira vez.
- O endereço é `https://gx-project.cloud.run`; o longo,
  `https://gx-project-<número do projeto>.southamerica-east1.run.app`, também vale e é o que o
  workflow confere logo depois de publicar.

## Conta (uma vez)

1. Em console.cloud.google.com, criar a conta e ativar o teste grátis. Nunca clicar em
   "Ativar conta completa".
2. No Cloud Shell, rodar o script que cria o Artifact Registry `projetos`, a conta de serviço
   `github-deploy` e o provedor `github` do Workload Identity, e copiar as três linhas que ele
   escreve para o topo do workflow.
