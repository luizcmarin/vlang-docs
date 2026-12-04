# Portal de documentacao do V (branch `portal`)

Gerador do portal bilingue (EN + PT-BR) da documentacao do V. Este branch parte do
`generator` de [vlang/docs](https://github.com/vlang/docs), mas o conteudo nao e mais
baixado do upstream a cada build: ele vive aqui, dividido em um arquivo por topico.

Plano completo: `notes/2026-12-02-plano-documentacao.md` no workspace.

## Estrutura

| Caminho | O que e |
|---|---|
| `content/en/<secao>/<pagina>.md` | Paginas em ingles, importadas do `doc/docs.md` do V (uma por secao `##`) |
| `content/pt-br/<secao>/<pagina>.md` | Traducoes, mesmo caminho do EN. Pagina sem traducao aparece em ingles com aviso e selo "EN" |
| `nav.toml` | Secoes e ordem das paginas; titulos EN/PT-BR das secoes |
| `i18n/{en,pt-br}.toml` | Textos da interface (menus, busca, avisos). Chave faltando ou sobrando e erro |
| `main.v`, `content.v`, `render.v`, `search.v`, `HTMLTransformer.v`, `utils.v` | Gerador: `nav.toml` + `content/` + `i18n/` -> `output/` (HTML estatico) |
| `api.v`, `api_render.v`, `api.toml` | API da vlib: JSON do `v doc` -> `<lingua>/api/`. `api.toml` agrupa os modulos por area. So em ingles (ver abaixo) |
| `mdutil/` | Funcoes de Markdown compartilhadas (titulos, ids de ancora, cercas de codigo) |
| `tools/sync.v` | Importa e acompanha o `docs.md` do upstream |
| `tools/check_links.v` | Confere links e `src` internos do site gerado |
| `tools/check_md.v` | Roda o `v check-md` sobre `content/` (exemplos, tamanho de linha, ancoras), entendendo o `{#id}` |
| `templates/` | `page.html`, `home.html`, `404.html`, `partials/`; `assets/` (CSS, JS, fontes Noto, logo, Veasel, CodeMirror) |
| `.github/workflows/pages.yml` | Build e deploy no GitHub Pages do fork; so publica se o build, o `check_links` e o `check_md` passarem |
| `.github/workflows/sync.yml` | Toda semana compara `content/en/` com o `docs.md` do `vlang/vlang` e mantem uma issue no fork com o que mudou |

O site gerado tem esta forma (links relativos, funciona em qualquer subcaminho):

```
output/
  index.html            escolhe a lingua (preferencia salva ou idioma do navegador) e redireciona
  404.html              bilingue (usa --site-root para os caminhos)
  en/ , pt-br/
    index.html          home da lingua
    search-index.json   indice de busca (carregado so na primeira busca)
    <secao>/<pagina>.html
    api/index.html      indice da API por area
    api/<modulo>.html   README do modulo + constantes, funcoes, tipos e metodos
  assets/
```

Cada pagina comeca com um cabecalho TOML:

```toml
+++
title = "Structs"
source = "docs.md#structs"        # de onde veio no upstream
source_hash = "02f52bb540d3f2f4"  # hash da secao no momento da importacao (so no EN)
+++
```

Uma traducao em `content/pt-br/` usa `translation_of_hash` (o `source_hash` do EN que foi
traduzido) em vez de `source_hash`. Se ele diferir do hash atual do EN, a pagina mostra
"Esta traducao pode estar desatualizada".

Pagina escrita no proprio portal (Fase 5: primeiros passos, guias...) nao tem `source` nem
`source_hash`: o gerador calcula o hash do corpo EN. A traducao leva esse valor em
`translation_of_hash`; o build avisa, com o valor certo, quando o EN mudou depois dela.
O `tools/sync.v` so mexe em paginas com `source = "docs.md#..."`.

Titulo traduzido muda a ancora calculada. Para manter a ancora do original (os links entre
paginas apontam para ela), escreva o id no titulo: `# Ola, Mundo {#hello-world}`.

## API

A API vem da `vlib` de `--vroot`: o gerador roda `v doc -m -f json -os cross` uma vez por
commit do V e guarda o resultado em `.cache/api/<commit>/` (uns 30 s; `--api-json <pasta>`
usa um JSON pronto, `--no-api` pula a API).

O conteudo da API **nao e traduzido**: README e comentarios ficam em ingles, como vem do
codigo do V. Em `pt-br/api/` so a interface (menus, "Funcoes", plataformas...) esta em
portugues; a pagina avisa isso e o texto em ingles leva `lang="en"`.

No guia, `` `os.read_file` `` (ou `os.read_file()`, `http.get`, `db.sqlite`) vira link para
a API automaticamente.

## Uso

Requer o V (de preferencia o do fork, `../vlang/v.exe`) e `v install markdown`.

```shell
# gerar o site em output/ (commit, hora e versao do V lidos de ../vlang; ou passe --commit, --commit-time, --vversion)
v run .

# conferir os links internos
v run tools/check_links.v output

# v check-md sobre content/ (lento: compila cada exemplo; um trecho: v run tools/check_md.v content/pt-br/guides)
v run tools/check_md.v

# servir localmente (ex.: http://localhost:4001/)
v -e 'import net.http.file; file.serve(folder: "output/")'
```

A saida e deterministica: mesma entrada e mesmos `--commit`/`--commit-time`/`--vversion` geram os mesmos bytes.
No servidor use `--site-root /vlang-docs/` (so o `404.html` precisa de caminho absoluto).

## Acompanhar o upstream

```shell
# relatorio (nao grava nada): secoes novas, mudadas e removidas no docs.md
v run tools/sync.v --docs ../vlang/doc/docs.md

# grava secoes novas
v run tools/sync.v --docs ../vlang/doc/docs.md --write

# tambem regrava as que mudaram (cuidado: sobrescreve edicoes locais)
v run tools/sync.v --docs ../vlang/doc/docs.md --write --update-changed
```

Por padrao, paginas que mudaram no upstream so sao listadas: elas podem ter edicoes locais
e traducoes que nao devem ser perdidas.

O workflow `sync.yml` roda o relatorio toda segunda contra o `master` do `vlang/vlang`, com
`--report sync.md` (grava o relatorio em Markdown so quando algo mudou), e abre ou atualiza a
issue `sync-upstream` deste fork; quando tudo volta a bater, ele fecha a issue.
