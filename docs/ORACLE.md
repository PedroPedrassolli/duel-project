# Servidor na Oracle

O site inteiro (front e API) roda numa máquina Ampere A1 da Oracle Always Free, na região
São Paulo, com Docker Compose e o Caddy na frente (HTTPS automático). O porquê está no
[ADR 0024](adr/0024-oracle.md). Os arquivos ficam em `deploy/oracle/`.

## Criar a máquina (uma vez)

A região São Paulo vive sem vaga para o Ampere grátis ("Out of capacity"). Por isso a máquina
é criada pelo workflow **Oracle máquina**, que tenta a cada 5 minutos até conseguir. Nunca
aceite "Upgrade to Pay As You Go": sem o upgrade, a Oracle não cobra nada.

1. **Chave da API da Oracle:** perfil → My profile → API keys → Add API key → Generate API key
   pair. Baixe a chave privada e deixe aberto o "Configuration file preview".
2. **Chave SSH:** no terminal, `ssh-keygen -t ed25519 -f gx-oracle -N ""`. O `gx-oracle` é a
   privada e o `gx-oracle.pub` é a pública.
3. **GitHub → Settings → Secrets and variables → Actions:**
   - Secrets `OCI_USER`, `OCI_TENANCY` e `OCI_FINGERPRINT`: os valores `user`, `tenancy` e
     `fingerprint` do preview do passo 1.
   - Secret `OCI_KEY`: o conteúdo inteiro da chave privada do passo 1.
   - Secret `ORACLE_SSH_KEY`: o conteúdo do `gx-oracle`.
   - Variable `ORACLE_SSH_PUBLIC_KEY` (ou secret com o mesmo nome): o conteúdo do `gx-oracle.pub`.

Com tudo isso no lugar, o robô liga sozinho.

O robô pede `VM.Standard.A1.Flex` com 2 OCPUs e 6 GB, Ubuntu 24.04, disco de 50 GB, IPv4
público e o `deploy/oracle/cloud-init.yml`. Quando consegue, cria a lista de segurança `web`
com as portas 80 e 443, abre uma issue com o IP público e se desliga. Se a Oracle recusar
por outro motivo (chave errada, por exemplo), ele abre uma issue com o log e também se desliga.
Para ligar de novo: Actions → Oracle máquina → Enable workflow.

**Endereço:** um nome (domínio ou subdomínio) com um registro A apontando para o IP público
da máquina. O Caddy pede o certificado sozinho na primeira visita.

## Ligar o deploy (uma vez, no GitHub)

Settings → Secrets and variables → Actions:

- Secret `SECRET_KEY_BASE`: gere com `openssl rand -hex 64`.
- Variable `ORACLE_HOST`: o IP público da máquina.
- Variable `APP_HOST`: o nome do endereço acima, sem `https://`.

Os outros secrets (`DATABASE_PASSWORD`, `ABLY_API_KEY`, os do Brevo e o `SLACK_WEBHOOK_URL`
opcional) e as variables `DATABASE_HOST` e `DATABASE_USER` já existem e são os mesmos.

## Publicar

Actions → **Oracle** → Run workflow na `main`. Ele grava o `.env` na máquina, baixa o commit,
monta as imagens lá (`docker compose up -d --build`) e espera o `/up` responder. A primeira
vez leva mais tempo, porque compila a engine e instala as gems.

## No servidor

`ssh -i chave ubuntu@IP`, depois `cd /opt/gx/deploy/oracle`:

- `docker compose ps` e `docker compose logs --tail 100 backend` para ver o estado.
- `docker compose restart backend` reinicia só o Rails.
