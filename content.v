module main

// Carga do conteudo: nav.toml + content/<lingua>/<secao>/<pagina>.md.
//
// O EN e a fonte da verdade: toda pagina listada no nav.toml TEM que existir em
// content/en/, e todo arquivo de content/<lingua>/ TEM que estar no nav.toml (senao nao
// seria publicado). As outras linguas sao opcionais, pagina a pagina:
//   - se existe content/<lingua>/<secao>/<pagina>.md, ela e usada;
//   - senao o gerador usa o texto EN e marca a pagina como `fallback`
//     (a pagina mostra um aviso e o selo "EN", nunca fica vazia);
//   - se a traducao existe mas o `translation_of_hash` dela difere do
//     `source_hash` do EN atual, a pagina e marcada como `stale`.
//
// Pagina escrita no portal (sem `source` no cabecalho, Fase 5) nao tem hash do
// upstream: o `source_hash` dela e o sha256 do proprio corpo EN (16 hex), e a
// traducao guarda esse valor em `translation_of_hash`. O build lista as
// traducoes desatualizadas com o hash esperado.
import os
import crypto.sha256
import toml
import mdutil

struct Lang {
	code      string // nome do diretorio em content/ e do prefixo da URL
	name      string // nome na propria lingua (botao de idioma)
	short     string // sigla no botao
	html_lang string // atributo lang do <html>
}

const all_langs = [
	Lang{
		code:      'en'
		name:      'English'
		short:     'EN'
		html_lang: 'en'
	},
	Lang{
		code:      'pt-br'
		name:      'Português (Brasil)'
		short:     'PT'
		html_lang: 'pt-BR'
	},
]

struct Section {
	id     string
	titles map[string]string // lingua -> titulo
	slugs  []string
}

// Page e uma pagina ja resolvida para UMA lingua.
struct Page {
	area        string
	slug        string
	title       string // texto puro (sem escape de HTML)
	body        string
	headings    []mdutil.Heading
	rel         string // area/slug.md
	src_lang    string // lingua do arquivo realmente lido
	source_hash string // hash da secao do upstream (so no EN)
	fallback    bool
	stale       bool
}

fn (p Page) url() string {
	return '${p.area}/${p.slug}.html'
}

fn load_nav(path string) ![]Section {
	nav := toml.parse_file(path)!
	mut sections := []Section{}
	for sec in nav.value('section').array() {
		mut titles := map[string]string{}
		for l in all_langs {
			t := sec.value('title.${l.code}').string()
			if t != '' {
				titles[l.code] = t
			}
		}
		id := sec.value('id').string()
		if 'en' !in titles {
			return error('nav.toml: a secao "${id}" nao tem titulo em en')
		}
		if sections.any(it.id == id) {
			return error('nav.toml: a secao "${id}" aparece duas vezes')
		}
		slugs := sec.value('pages').array().map(it.string())
		for i, slug in slugs {
			if slug in slugs[..i] {
				return error('nav.toml: "${id}/${slug}" aparece duas vezes')
			}
		}
		sections << Section{
			id:     id
			titles: titles
			slugs:  slugs
		}
	}
	return sections
}

// split_front_matter separa o cabecalho TOML (+++ ... +++) do corpo.
fn split_front_matter(text string, path string) !(toml.Doc, string) {
	t := text.replace('\r\n', '\n')
	if !t.starts_with('+++\n') {
		return error('${path}: faltou o cabecalho "+++"')
	}
	end := t.index_after('\n+++\n', 3) or { return error('${path}: cabecalho "+++" nao fecha') }
	fm := toml.parse_text(t[4..end + 1])!
	body := t[end + 5..].trim_left('\n')
	return fm, body
}

fn read_page(path string, area string, slug string, lang string) !(Page, toml.Doc) {
	text := os.read_file(path)!
	fm, body := split_front_matter(text, path)!
	title := fm.value('title').string()
	mut source_hash := fm_str(fm, 'source_hash')
	if lang == 'en' && fm_str(fm, 'source') == '' {
		if source_hash != '' {
			return error('${path}: pagina do portal (sem "source") nao leva "source_hash": ele e calculado do corpo')
		}
		source_hash = body_hash(body)
	}
	if title == '' {
		return error('${path}: o cabecalho nao tem "title"')
	}
	return Page{
		area:        area
		slug:        slug
		title:       mdutil.plain_title(title)
		body:        body
		headings:    mdutil.scan_headings(body)
		rel:         '${area}/${slug}.md'
		src_lang:    lang
		source_hash: source_hash
	}, fm
}

// fm_str le uma chave texto do cabecalho; chave ausente da '' (o `string()` de um
// valor ausente daria o texto "Any(toml.Null{})").
fn fm_str(fm toml.Doc, key string) string {
	v := fm.value(key)
	if v is toml.Null {
		return ''
	}
	return v.string()
}

// body_hash e o hash de uma pagina escrita no portal: o corpo sem as linhas em
// branco das pontas (o cabecalho ja normaliza o fim de linha para LF).
fn body_hash(body string) string {
	return sha256.hexhash(body.trim_space())[..16]
}

fn load_en(root string, sections []Section) ![]Page {
	mut pages := []Page{}
	for sec in sections {
		for slug in sec.slugs {
			path := os.join_path(root, 'en', sec.id, '${slug}.md')
			if !os.exists(path) {
				return error('nav.toml lista "${sec.id}/${slug}", mas ${path} nao existe')
			}
			p, _ := read_page(path, sec.id, slug, 'en')!
			pages << p
		}
	}
	check_unlisted(root, 'en', pages)!
	return pages
}

// load_translated devolve as paginas de `lang`, na mesma ordem de `en`.
fn load_translated(root string, lang string, en []Page) ![]Page {
	mut pages := []Page{}
	for e in en {
		path := os.join_path(root, lang, e.area, '${e.slug}.md')
		if !os.exists(path) {
			pages << Page{
				...e
				fallback: true
			}
			continue
		}
		p, fm := read_page(path, e.area, e.slug, lang)!
		of_hash := fm_str(fm, 'translation_of_hash')
		if of_hash != e.source_hash {
			eprintln('aviso: ${lang}/${e.rel} desatualizada (translation_of_hash = "${e.source_hash}" quando estiver em dia)')
		}
		pages << Page{
			...p
			source_hash: e.source_hash
			stale:       of_hash == '' || of_hash != e.source_hash
		}
	}
	check_unlisted(root, lang, pages)!
	return pages
}

// check_unlisted recusa arquivo em content/<lingua>/ que o nav.toml nao lista: ele nao
// seria publicado (e na traducao, quase sempre e um nome que nao bate com o do EN).
fn check_unlisted(root string, lang string, pages []Page) ! {
	mut listed := map[string]bool{}
	for p in pages {
		listed[p.rel] = true
	}
	base := os.join_path(root, lang)
	mut unlisted := []string{}
	for area in os.ls(base) or { [] } {
		dir := os.join_path(base, area)
		if !os.is_dir(dir) {
			continue
		}
		for f in os.ls(dir) or { [] } {
			if f.ends_with('.md') && '${area}/${f}' !in listed {
				unlisted << '${lang}/${area}/${f}'
			}
		}
	}
	if unlisted.len > 0 {
		return error('fora do nav.toml (nao seriam publicadas): ${unlisted.join(', ')}')
	}
}

// UI sao os textos da interface (i18n/<lingua>.toml). Cada chave do TOML e um campo:
// os templates usam `@{ui.campo}`, entao um campo inexistente e erro de compilacao.
struct UI {
	site_name            string
	site_title           string
	skip_to_content      string
	menu                 string
	close                string
	home                 string
	language             string
	theme                string
	search_label         string
	search_placeholder   string
	search_no_results    string
	search_loading       string
	search_hint          string
	search_en_only       string
	sections_nav         string
	pages_nav            string
	on_this_page         string
	breadcrumb           string
	edit_on_github       string
	prev_page            string
	next_page            string
	v_version            string
	untranslated_badge   string
	notice_untranslated  string
	notice_stale         string
	notice_original      string
	code_try             string
	code_try_title       string
	code_copy_title      string
	code_copied          string
	home_title           string
	home_lead            string
	home_see_all         string
	home_pages           string
	footer_content       string
	footer_mascot        string
	footer_fonts         string
	footer_source        string
	notfound_title       string
	notfound_text        string
	alert_note           string
	alert_tip            string
	alert_important      string
	alert_warning        string
	alert_caution        string
	api_title            string
	api_lead             string
	api_module           string
	api_modules          string
	api_constants        string
	api_functions        string
	api_types            string
	api_methods          string
	api_example          string
	api_examples         string
	api_source           string
	api_view_source      string
	api_deprecated       string
	api_platforms_only   string
	api_platforms_except string
	api_platforms_unix   string
	api_and              string
	api_notice_en        string
}

// load_ui le i18n/<lingua>.toml de cada lingua. Chave faltando (campo vazio) e erro,
// para nunca aparecer texto vazio na interface; chave desconhecida tambem.
fn load_ui(dir string, langs []Lang) !map[string]UI {
	mut all := map[string]UI{}
	for l in langs {
		path := os.join_path(dir, '${l.code}.toml')
		text := os.read_file(path)!
		ui := toml.decode[UI](text) or { return error('${path}: ${err}') }
		$for field in UI.fields {
			if ui.$(field.name) == '' {
				return error('${path}: falta a chave "${field.name}"')
			}
		}
		doc := toml.parse_text(text)!
		for k, _ in doc.to_any().as_map() {
			mut known := false
			$for field in UI.fields {
				if field.name == k {
					known = true
				}
			}
			if !known {
				return error('${path}: chave desconhecida "${k}"')
			}
		}
		all[l.code] = ui
	}
	return all
}
