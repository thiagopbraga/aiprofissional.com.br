# Arquitetura

O AI Profissional segue os [10 princípios de Arquiteturas Modulares](https://github.com/thiagopbraga/modular-architectures-principles/blob/main/whitepaper-pt.md).
Hoje ele está na **Fase 1: monólito modular**. É um único app Rails, com fronteiras de módulo explícitas e verificadas no CI.

## Estrutura

```
app/, config/          App de bootstrap: layout, rotas, classes base. Sem regra de negócio.
packs/
  shared/              Infraestrutura: barramento de eventos e logs por módulo.
  identity/            Login do admin (usuários e sessões).
  content/             Posts, categorias, tags, páginas públicas, RSS, sitemap e admin.
  search/              Busca full-text (SQLite FTS5) com índice próprio, alimentado por eventos.
  newsletter/          Inscrição com double opt-in, e-mails via Resend (SMTP) e admin de inscritos.
  analytics/           PostHog: page views no navegador e eventos de domínio no servidor.
```

## Dependências entre packs

```
content    → identity, shared
search     → content (só Content::Api), shared
newsletter → identity, shared
analytics  → shared (só escuta eventos)
```

Cada pack segue a convenção do [packs-rails](https://github.com/rubyatscale/packs-rails):

```
packs/<nome>/
  package.yml          Dependências declaradas e privacidade (Packwerk)
  app/public/          API pública: a única coisa que outros packs podem usar
  app/models|controllers|views|services|helpers/   Privado
  config/routes/       Rotas do pack (desenhadas em config/routes.rb)
  config/locales/      Traduções do pack
  db/migrate/          Migrations do pack
  db/seeds.rb          Seeds do pack
  test/                Testes e fixtures do pack
```

## Os princípios no código

| Princípio | Como está aplicado |
|---|---|
| 1. Limites bem definidos | Cada pack tem `enforce_privacy: true`; só `app/public` é visível. O `bin/packwerk check` roda no CI. |
| 2. Componibilidade | O app raiz só compõe os packs (`draw :identity`, `draw :content`). |
| 3. Independência | As dependências são declaradas em `package.yml` (`content` → `identity`, `shared`). Os testes ficam dentro de cada pack. |
| 4. Isolamento de estado | Um banco SQLite, com tabelas prefixadas pelo pack (`content_posts`, `identity_users`). Isso é garantido por `test/architecture_test.rb`. |
| 5. Comunicação explícita | Chamadas síncronas passam pela API pública (`Content::Api`, `Identity::Authentication`). O resto vai por eventos: `Shared::Events`. |
| 6. Substituibilidade | `Content::Api` devolve value objects (`Data`), nunca models. Serviços externos entram por adapters. |
| 7. Deploy independente | Um app só com Kamal por enquanto. A estrutura permite promover um pack a um app próprio depois. |
| 8. Escala individual | Trabalho pesado vai para jobs (Solid Queue), que podem rodar em outro processo. |
| 9. Observabilidade | `Shared::ModuleLogger.for(:content)` marca os logs com o módulo, e cada evento publicado é logado. |
| 10. Falhas isoladas | Um assinante de evento que falha é logado e reportado, mas nunca quebra quem publicou. |

## Eventos publicados

| Evento | Payload | Quando |
|---|---|---|
| `content.post_published` | `post_id`, `slug` | Um post passou a ser público |
| `content.post_updated` | `post_id`, `slug` | Um post público mudou |
| `content.post_removed` | `post_id`, `slug` | Um post foi despublicado ou excluído |
| `newsletter.subscriber_confirmed` | `subscriber_id` | Alguém confirmou a inscrição |
| `newsletter.subscriber_unsubscribed` | `subscriber_id` | Alguém saiu da newsletter |
| `search.performed` | `query`, `results` | Alguém fez uma busca |

Quem escuta:
- `search` escuta `content.*` e reindexa o post em um job.
- `analytics` escuta `content.post_published`, `newsletter.*` e `search.performed`, e envia cada um ao PostHog em um job. Se o PostHog cair, só o job falha e é reprocessado.

```ruby
Shared::Events.subscribe("content.post_published", subscriber: :search) do |payload|
  Search::IndexPostJob.perform_later(payload[:post_id])
end
```

## Criar um pack novo

1. Crie `packs/<nome>/package.yml` com `enforce_dependencies: true`, `enforce_privacy: true` e as dependências.
2. Defina o namespace em `app/public/<nome>.rb` com `table_name_prefix` e `use_relative_model_naming?`.
3. Desenhe as rotas em `config/routes.rb` com `draw :<nome>`.
4. Rode `bin/packwerk validate && bin/packwerk check`.
