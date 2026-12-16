# Servidor na Oracle

O site inteiro (front e API) roda numa máquina Ampere A1 da Oracle Always Free, na região
São Paulo, com Docker Compose e o Caddy na frente (HTTPS automático). O porquê está no
[ADR 0024](adr/0024-oracle.md). Os arquivos ficam em `deploy/oracle/`.

## Criar a máquina (uma vez, no painel da Oracle)

1. **Conta:** home region Brazil East (São Paulo). Nunca aceite "Upgrade to Pay As You Go":
   sem o upgrade, a Oracle não cobra nada.
2. **Compute → Instances → Create instance:**
   - Image: Canonical Ubuntu 24.04 (a versão aarch64, que aparece com o shape Ampere).
   - Shape: Ampere `VM.Standard.A1.Flex`, 2 OCPUs e 4 GB de memória (aparece como
     "Always Free-eligible").
   - Networking: criar a VCN e a sub-rede públicas que o painel sugere, com IPv4 público.
   - SSH keys: "Generate a key pair for me" e baixe a chave privada.
   - Advanced options → Management → cloud-init script: cole o `deploy/oracle/cloud-init.yml`.
3. **Portas 80 e 443:** Networking → Virtual cloud networks → a VCN → Security Lists →
   Default Security List → Add Ingress Rules: origem `0.0.0.0/0`, TCP, portas `80` e `443`.
4. **Endereço:** um nome (domínio ou subdomínio) com um registro A apontando para o IP
   público da máquina. O Caddy pede o certificado sozinho na primeira visita.

## Ligar o deploy (uma vez, no GitHub)

Settings → Secrets and variables → Actions:

- Secret `ORACLE_SSH_KEY`: o conteúdo inteiro da chave privada baixada no passo 2.
- Secret `SECRET_KEY_BASE`: gere com `openssl rand -hex 64`.
- Variable `ORACLE_HOST`: o IP público da máquina.
- Variable `APP_HOST`: o nome do passo 4, sem `https://`.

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
