# AI Profissional

Blog com resumos de artigos, cursos e livros sobre IA para engenheiros de software.
Feito em Rails 8 com SQLite, como um monólito modular. Veja [docs/architecture.md](docs/architecture.md).

## Desenvolvimento

```sh
bin/setup              # instala gems, prepara o banco e roda os seeds
bin/dev                # http://localhost:3000
```

O admin fica em `/admin`. Em desenvolvimento, o login é `admin@example.com` com a senha `password`.

Para criar o admin em produção:

```sh
bin/rails identity:admin EMAIL=voce@exemplo.com PASSWORD=...
```

## Checagens

```sh
bin/ci                 # tudo: estilo, segurança, fronteiras de módulos e testes
bin/rails test test packs
bin/packwerk check
```
