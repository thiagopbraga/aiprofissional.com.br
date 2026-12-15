# Importar conteúdo antigo

O importador transforma arquivos Markdown em posts. Por padrão, eles entram como **rascunho**, para você revisar no admin antes de publicar.

## De onde exportar

| Origem | Como exportar |
|---|---|
| **Notion** | Na página (ou no workspace): `•••` → **Export** → *Markdown & CSV*. Descompacte o `.zip`. |
| **Google Drive / Docs** | Abra o documento → **Arquivo → Fazer download → Markdown (.md)**. |
| **Site pessoal** (Jekyll, Hugo, Astro...) | Copie a pasta dos posts (`_posts/`, `content/posts/`, `src/content/blog/`...). |
| **Arquivos locais** | Arquivos `.md` funcionam como estão. |

## O que é reconhecido

- **Título:** vem do `title` no front matter. Se não houver, do primeiro `# Título`. Se também não houver, do nome do arquivo (o id de 32 caracteres que o Notion coloca no nome é removido).
- **Front matter:**
  - `date`
  - `slug`
  - `category` ou `categories` (`artigos`, `cursos`, `livros`...)
  - `tags`
  - `description`, `excerpt` ou `summary` (vira o resumo curto)
  - `draft` ou `status`
  - `source_title`, `source_author` e `source_url` (a fonte resumida)
- **Propriedades do Notion:** as linhas `Tags:`, `Category:`, `Created:` e `Source:` logo abaixo do título são lidas e removidas do texto. Datas em português ("12 de março de 2025") também são entendidas.
- **Status:** se você escolher "Rascunho", tudo entra como rascunho, mesmo arquivos com `status: published`. Se escolher "Publicado", os arquivos com `draft: true` ou `status: draft` continuam como rascunho.
- **Data:** a data original do arquivo é mantida, também quando você publica o rascunho depois. Assim os posts migrados ficam na ordem cronológica real, em vez de aparecerem todos como novos no topo. Para que um post apareça como novo, apague a data de publicação no admin antes de publicar.
- **Imagens locais**, como `![](imagem.png)`, **não** são importadas. O resultado avisa quais são, para você subir em outro lugar e trocar o link.

## Pelo admin (produção)

Em **Admin → Importar** (`/admin/imports/new`), envie até 100 arquivos `.md` de uma vez. Escolha a categoria padrão e deixe marcado **Só simular** na primeira vez para conferir o resultado. Depois, desmarque e importe.

## Pelo terminal (desenvolvimento)

```sh
bin/rails content:import DIR=~/exports/notion DRY_RUN=1   # simula
bin/rails content:import DIR=~/exports/notion             # importa como rascunho
bin/rails content:import DIR=~/site/_posts CATEGORY=artigos STATUS=published
```

Slugs que já existem são **pulados**. Use `UPDATE=1` (ou marque "Atualizar" no admin) para sobrescrever com o conteúdo do arquivo.
