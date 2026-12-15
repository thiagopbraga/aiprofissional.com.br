# AI Profissional

Blog com resumos de artigos, cursos e livros sobre IA para engenheiros de software.
Feito em Rails 8 com SQLite, como um monólito modular. Veja [docs/architecture.md](docs/architecture.md).

## Desenvolvimento

Ruby 3.4 (versão exata em `.ruby-version`, lida por mise, rbenv e pelo CI).

```sh
bin/setup              # instala gems, prepara o banco e roda os seeds
bin/dev                # http://localhost:3000
```

O admin fica em `/admin`. Em desenvolvimento, o login é `admin@example.com` com a senha `password`.

Para criar o admin em produção:

```sh
bin/rails identity:admin EMAIL=voce@exemplo.com PASSWORD=...
```

## Configuração de produção

| Variável / credential | Para quê |
|---|---|
| `RESEND_API_KEY` ou `resend.api_key` | Envio de e-mails (SMTP do Resend) |
| `MAIL_FROM` | Remetente. O domínio precisa estar verificado no Resend. Padrão: `newsletter@aiprofissional.com.br` |
| `POSTHOG_PROJECT_KEY` ou `posthog.project_key` | Ativa o analytics. Sem ele, nada é rastreado |
| `POSTHOG_HOST` | Padrão `https://us.i.posthog.com`. Use `https://eu.i.posthog.com` se o projeto for na UE |
| `APP_HOST` | Host dos links nos e-mails. Padrão: `aiprofissional.com.br` |

Para reconstruir o índice de busca: `bin/rails search:reindex`.

## Importar conteúdo

Veja [docs/import.md](docs/import.md). Use `/admin/imports/new` em produção ou `bin/rails content:import DIR=...` localmente.

## Deploy

Veja [docs/deploy.md](docs/deploy.md). Resumo: `bin/kamal setup` na primeira vez e `bin/kamal deploy` nas seguintes.

## Checagens

```sh
bin/ci                 # tudo: estilo, segurança, fronteiras de módulos e testes
bin/rails test test packs
bin/packwerk check
```
