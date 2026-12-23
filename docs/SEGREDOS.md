# Segredos

Onde cada segredo fica, quem usa e como trocar. Nenhum valor entra no repositório, em issue,
em PR, no Jira ou no Slack: quem gera e cola é o Pedro, direto no painel de cada serviço.
As decisões por trás disto estão no [ADR 0020](adr/0020-infraestrutura.md).

## Lista

| Segredo | Onde fica | Quem usa | Como trocar |
| --- | --- | --- | --- |
| `DATABASE_PASSWORD` | GitHub (secret) | o Rails em produção e os workflows *Banco de produção* e *Backup do banco* | Supabase → Project Settings → Database → Reset database password. Cole no secret do GitHub e rode o *Cloud Run* pelo botão, que publica de novo com a senha nova. |
| `SECRET_KEY_BASE` | GitHub (secret) | o Rails: assina o cookie da sessão e os links dos e-mails | Gere outro com `openssl rand -hex 64`, troque o secret e rode o *Cloud Run* pelo botão. Sem o secret, o *Cloud Run* mantém o que já está no serviço. Todo mundo sai da conta e os links de e-mail já mandados param de valer. |
| `ABLY_API_KEY` | GitHub (secret) | o Rails, que assina os tokens do tempo real e publica os eventos; o workflow *Teste do Ably* | Ably → o app → API Keys → nova chave só com publish e subscribe em `private:user:*`. Troque o secret, rode o *Cloud Run* pelo botão, rode o *Teste do Ably* e revogue a chave antiga. |
| `BREVO_SMTP_LOGIN`, `BREVO_SMTP_KEY`, `MAIL_FROM` | GitHub (secrets) | o Rails: e-mail de confirmação e de troca de senha | Brevo → SMTP & API → SMTP → nova chave SMTP. Cole no secret e rode o *Cloud Run* pelo botão. Depois apague a chave antiga no Brevo. |
| `BACKUP_PASSPHRASE` | GitHub (secret) | o *Backup do banco*, que criptografa e testa a restauração | Gere uma senha nova no gerenciador de senhas e troque o secret. Guarde a antiga por 30 dias: os backups feitos com ela só abrem com ela. |
| `ORACLE_SSH_KEY` | GitHub (secret) | o workflow *Oracle*, que entra na máquina por SSH | No painel da Oracle, a instância → gere outra chave, ponha a pública no `~/.ssh/authorized_keys` da máquina, troque o secret e apague a pública antiga. |
| `OCI_USER`, `OCI_TENANCY`, `OCI_FINGERPRINT`, `OCI_KEY` | GitHub (secrets) | o workflow *Oracle máquina*, que tenta criar a máquina | Painel da Oracle → perfil → My profile → API keys → Add API key → Generate API key pair. Baixe a chave privada (vai no `OCI_KEY`) e copie do "Configuration file preview" o `user`, o `tenancy` e o `fingerprint`. Troque os secrets e apague a chave antiga no painel. |
| `JIRA_EMAIL`, `JIRA_API_TOKEN` | GitHub (secrets) | *Jira* e *Auto-merge*, que movem o card | id.atlassian.com → Security → API tokens → novo token. Troque o secret e revogue o antigo. |
| `CLOUDFLARE_API_TOKEN`, `CLOUDFLARE_ACCOUNT_ID` | GitHub (secrets) | *Imagens das cartas*, que publica no Cloudflare Pages | dash.cloudflare.com → My Profile → API Tokens → novo token só com Conta → Cloudflare Pages → Editar, nesta conta. Troque o secret e apague o antigo. O ID da conta não é segredo, mas fica junto. |
| `SLACK_WEBHOOK_URL` (opcional) | GitHub (secret) | o aviso de report novo no #duel-project | No app do Slack que tem o webhook → Incoming Webhooks → novo endereço. Troque o secret, rode o *Cloud Run* pelo botão e apague o antigo. |

Não são segredos (ficam como variável comum): `DATABASE_HOST`, `DATABASE_USER`, `ORACLE_HOST`, `ORACLE_SSH_PUBLIC_KEY` e
`APP_HOST` (variáveis do GitHub) e o `APP_URL`, que o workflow do *Cloud Run* põe como
`https://duel-project.cloud.run` para os links dos e-mails e do Slack saírem com o endereço curto.

O Google Cloud não guarda chave nenhuma do GitHub: o *Cloud Run* entra pelo Workload Identity
Federation, só a partir dos repositórios do Pedro. Os segredos saem dos secrets do GitHub e vão
para o serviço a cada publicação.

## Vazou um segredo

1. **Troque primeiro**, pelo passo da tabela. Apagar o commit ou a mensagem não resolve: o
   repositório é público e alguém já pode ter copiado.
2. **Revogue o antigo** no painel do serviço.
3. **Procure uso estranho** desde a hora do vazamento: Supabase (Logs e o tamanho do banco),
   Google Cloud (Cloud Run → Logs), Ably (Stats), Brevo (Logs dos e-mails),
   Cloudflare (Audit Log) e GitHub (Settings → Security log e a aba Actions).
4. Se foi a senha do banco ou o `SECRET_KEY_BASE`, confira quem é admin (`users.role`) e as
   últimas ações do admin: com eles, dá para mexer em qualquer dado.
5. Anote num card do Jira o que vazou, quando, o que foi trocado e o que os logs mostraram.

O GitHub barra o push de token conhecido (push protection) e avisa dos que já entraram
(secret scanning). Senha comum ele não reconhece: confira o diff antes de cada commit.

## Conferir nos painéis

A cada três meses, ou depois de mexer em algum serviço:

- **Todas as contas** (GitHub, Google Cloud, Supabase, Cloudflare, Brevo, Ably, Atlassian e Slack):
  verificação em duas etapas ligada.
- **GitHub** → Settings → Advanced Security: secret scanning, push protection, CodeQL na
  configuração padrão e o aviso privado de vulnerabilidade ligados. Settings → Rules: o
  ruleset da `main` ativo.
- **Google Cloud** → IAM: a conta de serviço `github-deploy` só com Cloud Run Admin, Artifact
  Registry Writer e Service Account User. Faturamento: a conta ainda no teste grátis, sem upgrade.
- **Supabase** → Advisors (Security e Performance) sem aviso novo; Data API desligada;
  cadastro do Supabase Auth desligado; Database → Settings → Enforce SSL ligado.
- **Cloudflare** → API Tokens: o token do projeto só com Cloudflare Pages → Editar.
- **Brevo** → SMTP & API: só a chave SMTP em uso, nenhuma chave de API sobrando.
- **Ably** → API Keys: a chave do app só com publish e subscribe em `private:user:*`.
