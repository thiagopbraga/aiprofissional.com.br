# Deploy

O blog roda em **um container** na VPS Hostinger (KVM 1, Debian 13, IP `189.24.32.66`), publicado com o [Kamal](https://kamal-deploy.org):

- As portas 80 e 443 são do **Caddy compartilhado** da VPS (`/opt/proxy`), que também atende o portfólio, o nfl-app e o blackjack. Ele emite e renova o certificado HTTPS do AI Profissional e entrega as requisições ao kamal-proxy pela rede Docker `web`.
- O **kamal-proxy** não publica portas: fica nas redes `kamal` e `web` e troca as versões do app sem downtime.
- O app usa no máximo 768 MB de memória, e o kamal-proxy, 128 MB, porque a VPS não tem swap e roda outros sites.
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

Apague qualquer outro registro `A`, `AAAA` ou de estacionamento (por exemplo, a página padrão da Hostinger) para `@` e `www`. **Não crie `AAAA`:** a rede Docker do Caddy não tem IPv6, e um `AAAA` faria o Let's Encrypt validar por IPv6 e falhar ao emitir o certificado.

Este passo não mexe em nada que já roda na VPS e pode ser feito primeiro.

Confira com `dig +short A aiprofissional.com.br` (deve mostrar só `189.24.32.66`) e `dig +short AAAA aiprofissional.com.br` (deve vir vazio). O HTTPS só é emitido depois que o DNS apontar para a VPS.

### 2. Firewall da VPS
O `ufw` da VPS já libera só as portas **22, 80 e 443**, que é o que o blog precisa. Não abra outras.

### 3. Acesso SSH como `deploy`
O Kamal entra como o usuário `deploy`, que já existe na VPS e está no grupo `docker`. Root não é usado. Da sua máquina, sem pedir senha:

```sh
ssh-copy-id deploy@189.24.32.66      # só se a sua chave ainda não estiver nele (exige senha no deploy)
ssh deploy@189.24.32.66 'docker ps --format "{{.Names}}"'
```
Se o `deploy` não tiver senha, entre como root e acrescente sua chave pública a `/home/deploy/.ssh/authorized_keys`.

O segundo comando precisa listar os contêineres que já rodam (por exemplo `proxy-caddy-1` e `portfolio-app-1`) sem pedir senha nem `sudo`. Confira também que a rede do Caddy existe: `ssh deploy@189.24.32.66 'docker network inspect web --format "{{.Name}}"'` deve mostrar `web`.

### 4. Docker local
O Kamal constrói a imagem na sua máquina. Você precisa do Docker rodando (Docker Desktop, OrbStack ou Docker Engine). A VPS já tem Docker.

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
Antes, confira que não sobrou um kamal-proxy de uma tentativa anterior: `ssh deploy@189.24.32.66 'docker ps -a --filter name=^kamal-proxy$'` deve vir sem linhas abaixo do cabeçalho. Se vier, rode `bin/kamal proxy reboot` logo depois do `setup`, porque o Kamal reaproveitaria o contêiner antigo com a configuração velha.

```sh
bin/kamal setup          # sobe o kamal-proxy (sem portas, nas redes kamal e web) e faz o primeiro deploy
```
O `kamal setup` não toca nas portas 80 e 443 nem nos outros contêineres. Confira que o kamal-proxy entrou nas duas redes:
```sh
ssh deploy@189.24.32.66 'docker inspect kamal-proxy --format "{{range \$k, \$v := .NetworkSettings.Networks}}{{\$k}} {{end}}"'
```
Deve mostrar `kamal web`. Se faltar `web`, rode `bin/kamal proxy reboot`, que recria o kamal-proxy com a configuração do `config/deploy.yml`.

### 8. Caddy compartilhado
Este é o único passo que mexe no que já está no ar, por isso o Caddy valida antes de recarregar. Se o `reload` falhar, ele continua com a configuração antiga e os outros sites não caem.

1. Copie `deploy/Caddyfile` para a VPS e acrescente o bloco no fim do Caddyfile compartilhado, guardando uma cópia do original:
   ```sh
   scp deploy/Caddyfile deploy@189.24.32.66:/tmp/aiprofissional.caddy
   ssh deploy@189.24.32.66
   sudo cp /opt/proxy/Caddyfile /opt/proxy/Caddyfile.antes-aiprofissional
   sudo sh -c 'printf "\n" >> /opt/proxy/Caddyfile; cat /tmp/aiprofissional.caddy >> /opt/proxy/Caddyfile'
   ```
   O Caddy lê esse arquivo em `/etc/caddy/Caddyfile`. Confira com `docker inspect proxy-caddy-1 --format '{{json .Mounts}}'`. Edite só com `cp` e `>>`, como acima: um editor que troca o arquivo inteiro quebra a montagem.
2. Valide e recarregue, ainda na VPS:
   ```sh
   docker exec proxy-caddy-1 caddy validate --config /etc/caddy/Caddyfile --adapter caddyfile
   docker exec proxy-caddy-1 caddy reload --config /etc/caddy/Caddyfile --adapter caddyfile
   ```
   Se o `validate` acusar erro, volte com `sudo cp /opt/proxy/Caddyfile.antes-aiprofissional /opt/proxy/Caddyfile` e não rode o `reload`.
3. Com o DNS já apontado, o Caddy emite o certificado em poucos segundos. Acompanhe com `docker logs --since 5m proxy-caddy-1 2>&1 | grep aiprofissional`.

### 9. Admin
```sh
bin/kamal app exec --interactive --reuse "bin/rails identity:admin EMAIL=voce@exemplo.com"
```
O comando pede a senha sem mostrá-la, e assim ela não fica no histórico do shell nem na saída do Kamal.
Depois abra `https://aiprofissional.com.br` e entre em `/admin`. Confira também que o portfólio e os outros sites continuam abrindo.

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
  ssh deploy@189.24.32.66 'docker run --rm -v aiprofissional_storage:/s alpine sh -c "ls -t /s/backups | head -1"'
  ssh deploy@189.24.32.66 'docker run --rm -v aiprofissional_storage:/s alpine cat /s/backups/<arquivo>' > <arquivo>
  ```
- **Para restaurar:** o Rails abre o SQLite em modo WAL, então o volume também guarda `production.sqlite3-wal` e `production.sqlite3-shm`. Eles precisam sair junto, senão o SQLite reaplica o WAL antigo sobre o backup:
  ```sh
  bin/kamal app stop
  ssh deploy@189.24.32.66
  sudo -i
  cd /var/lib/docker/volumes/aiprofissional_storage/_data
  mkdir -p restore-old && mv production.sqlite3 production.sqlite3-wal production.sqlite3-shm restore-old/ 2>/dev/null
  cp backups/<arquivo> production.sqlite3
  chown 1000:1000 production.sqlite3    # o contêiner roda como uid 1000
  exit    # sai do sudo
  exit    # sai da VPS
  bin/kamal app boot
  ```
  O banco que estava em uso fica em `restore-old/`. Se der algo errado, é só voltar com ele.

## Próximos passos de segurança (opcional)
A VPS ainda aceita login SSH como root e com senha. Isso vale para todos os sites dela, não só para o blog. Depois de confirmar que entra como `deploy` com chave:
- Desative o login como root (`PermitRootLogin no`).
- Use só autenticação por chave (`PasswordAuthentication no`).
