# Deploy

O blog roda em **um container** na VPS Hostinger (KVM 1, Debian 13, IP `189.24.32.66`), publicado com o [Kamal](https://kamal-deploy.org):

- O **kamal-proxy** recebe as portas 80 e 443, emite e renova o certificado HTTPS do Let's Encrypt e troca as versões sem downtime.
- O **Puma** roda no container junto com o **Solid Queue**, que executa os jobs de busca, e-mails, analytics e backup.
- O **SQLite** fica no volume `aiprofissional_storage`, montado em `/rails/storage`. O volume sobrevive aos deploys.
- O **registry é local**: a imagem é construída na sua máquina e enviada à VPS por um túnel SSH. Não precisa de conta no Docker Hub nem no GHCR.

## Primeiro deploy (uma vez só)

### 1. DNS
No painel onde o domínio está registrado, crie:

| Tipo | Nome | Valor |
|---|---|---|
| A | `@` | `189.24.32.66` |
| A | `www` | `189.24.32.66` |

Apague qualquer outro registro `A`, `AAAA` ou de estacionamento (por exemplo, a página padrão da Hostinger) para `@` e `www`. Se sobrar um `AAAA`, o Let's Encrypt pode validar por IPv6, cair em outro servidor e o `kamal setup` falha ao emitir o certificado.

Confira com `dig +short A aiprofissional.com.br` (deve mostrar só `189.24.32.66`) e `dig +short AAAA aiprofissional.com.br` (deve vir vazio). O HTTPS só é emitido depois que o DNS apontar para a VPS.

### 2. Firewall da VPS
No painel da Hostinger (VPS → Firewall), deixe abertas só as portas **22, 80 e 443**.

### 3. Acesso SSH
Da sua máquina, sem pedir senha:

```sh
ssh-copy-id root@189.24.32.66
ssh root@189.24.32.66 'echo ok'
```

### 4. Docker local
O Kamal constrói a imagem na sua máquina. Você precisa do Docker rodando (Docker Desktop, OrbStack ou Docker Engine). Na VPS, o `kamal setup` instala o Docker sozinho.

### 5. Credentials (chaves do Resend e do PostHog)
```sh
bin/rails credentials:edit
```
Adicione:
```yaml
resend:
  api_key: re_...        # Resend → API Keys (permissão "Sending access")
posthog:
  project_key: phc_...   # PostHog → Project settings → Project API key
r2:                      # opcional: cópia diária do backup fora da VPS (veja "Backups")
  account_id: ...        # Cloudflare → R2 → Account ID
  access_key_id: ...     # Cloudflare → R2 → Manage API tokens → token "Object Read & Write" só neste bucket
  secret_access_key: ...
  bucket: aiprofissional-backups
```
Isso cria `config/master.key`, que **nunca** vai para o git, e `config/credentials.yml.enc`, que é criptografado e **precisa** ser commitado:
```sh
git add config/credentials.yml.enc
git commit -m "Credentials de produção"
git push
```
O Kamal monta a imagem a partir de um clone do commit atual, e arquivos sem commit ficam de fora. O hook `.kamal/hooks/pre-build` interrompe o `kamal setup` e o `kamal deploy` se o arquivo não estiver commitado ou tiver mudanças pendentes. Faça o mesmo commit sempre que editar as credentials.

Guarde a master key no seu gerenciador de senhas: sem ela, as credentials não abrem.

### 6. Domínio no Resend
No Resend (Domains → Add domain), adicione `aiprofissional.com.br` e crie no DNS os registros que ele mostrar (SPF, DKIM e, de preferência, DMARC). Os e-mails saem de `newsletter@aiprofissional.com.br`. Para trocar o remetente, defina `MAIL_FROM` em `config/deploy.yml`.

### 7. Subir
```sh
bin/kamal setup          # instala o Docker na VPS, sobe o proxy e faz o primeiro deploy
bin/kamal app exec --interactive --reuse "bin/rails identity:admin EMAIL=voce@exemplo.com"
```
O comando pede a senha sem mostrá-la, e assim ela não fica no histórico do shell nem na saída do Kamal.
Depois abra `https://aiprofissional.com.br` e entre em `/admin`.

## Deploys seguintes
```sh
git pull && bin/kamal deploy
```
As migrations rodam sozinhas no boot do container (`bin/docker-entrypoint` → `db:prepare`).

## Comandos úteis
```sh
bin/kamal logs           # logs em tempo real (filtre por módulo: | grep "\[content\]")
bin/kamal console        # rails console em produção
bin/kamal shell          # bash no container
bin/kamal rollback <versão>   # volta para uma versão anterior (veja: bin/kamal app containers)
bin/kamal app exec "bin/rails search:reindex"
```

## Backups
- **Diário, no servidor:** o `DatabaseBackupJob` roda todo dia às 4h (horário de Brasília) e grava uma cópia consistente do banco principal em `storage/backups/`, dentro do volume. Ficam as 14 cópias mais recentes.
- **Semanal, da VPS inteira:** é o backup que a Hostinger já faz.
- **Fora do servidor, no Cloudflare R2:** quando a seção `r2` das credentials está preenchida, cada backup diário também é enviado para o bucket, em `database/<arquivo>`, pelo `OffsiteBackupJob`. Se a rede falhar, o envio tenta de novo a cada 5 minutos, até 6 tentativas, sem refazer a cópia local. Sem a seção `r2`, nada é enviado.
  1. No painel da Cloudflare, abra **R2** e crie o bucket `aiprofissional-backups` (privado, sem domínio público).
  2. Em **Manage API tokens**, crie um token com permissão **Object Read & Write** só nesse bucket e copie o Access Key ID e o Secret Access Key.
  3. Nas configurações do bucket, crie uma regra de ciclo de vida (**Object lifecycle rules**) que apaga objetos com prefixo `database/` depois de 30 dias. Assim o bucket não cresce para sempre.
  4. Preencha a seção `r2` no `bin/rails credentials:edit`, faça o commit do `config/credentials.yml.enc` e rode `bin/kamal deploy`.
  5. Para testar sem esperar as 4h: `bin/kamal app exec "bin/rails runner 'DatabaseBackupJob.perform_now'"` e confira o arquivo no bucket.
- **Para baixar um backup do R2:** baixe o arquivo pelo painel da Cloudflare (R2 → bucket → `database/`).
- **Manual, para a sua máquina:** se quiser uma cópia local:
  ```sh
  ssh root@189.24.32.66 'docker run --rm -v aiprofissional_storage:/s alpine sh -c "ls -t /s/backups | head -1"'
  scp root@189.24.32.66:/var/lib/docker/volumes/aiprofissional_storage/_data/backups/<arquivo> .
  ```
- **Para restaurar:** o Rails abre o SQLite em modo WAL, então o volume também guarda `production.sqlite3-wal` e `production.sqlite3-shm`. Eles precisam sair junto, senão o SQLite reaplica o WAL antigo sobre o backup:
  ```sh
  bin/kamal app stop
  ssh root@189.24.32.66
  cd /var/lib/docker/volumes/aiprofissional_storage/_data
  mkdir -p restore-old && mv production.sqlite3 production.sqlite3-wal production.sqlite3-shm restore-old/ 2>/dev/null
  cp backups/<arquivo> production.sqlite3
  exit
  bin/kamal app boot
  ```
  O banco que estava em uso fica em `restore-old/`. Se der algo errado, é só voltar com ele.

## Próximos passos de segurança (opcional)
- Criar um usuário `deploy` com acesso ao Docker e desativar o login SSH como root. Depois, defina `ssh: user: deploy` em `config/deploy.yml`.
- Usar só autenticação SSH por chave (`PasswordAuthentication no`).
