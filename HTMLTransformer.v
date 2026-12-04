module main

import mdutil

const v_repo_doc_url = 'https://github.com/vlang/v/blob/master/doc/'
const v_repo_url = 'https://github.com/vlang/v/blob/master'
const v_code_tag = '<pre><code class="language-v">'
const c_code_tag = '<pre><code class="language-c">'
const code_tag_end = '</code></pre>'

struct HTMLTransformer {
	headings []mdutil.Heading // titulos do markdown de origem, na ordem
	area     string
	slug     string
	known    map[string]string // "area/pagina.md" -> "area/pagina.html"
	alerts   map[string]string // tipo de quadro GitHub (NOTE, WARNING...) -> rotulo na lingua da pagina
	// link_base: base dos links relativos que nao sao paginas do portal. Vazio = doc/ do
	// repositorio do V (guia); nas paginas da API, a pasta do modulo no GitHub.
	link_base string
	// api_links/api_prefix: autolink de `modulo.simbolo` para a API (ver autolink()).
	api_links  map[string]string
	api_prefix string
	// ids_from_html: calcula os ids a partir dos titulos do HTML, em vez de `headings`
	// (READMEs da vlib: o markdown do V nem sempre segue o CommonMark nos titulos
	// "setext", entao contar os titulos no fonte nao e confiavel).
	ids_from_html bool
mut:
	content string
	found   []mdutil.Heading // titulos encontrados no HTML (com ids_from_html)
}

fn (mut t HTMLTransformer) process() string {
	t.add_main_class_to_first_h1()
	t.add_tip_class_to_blockquotes()
	t.prepare_v_and_c_code_for_playground()
	t.add_anchors()
	t.adjust_links()
	if t.api_links.len > 0 {
		t.content = autolink(t.content, t.api_links, t.api_prefix)
	}

	return t.content
}

fn (mut t HTMLTransformer) add_main_class_to_first_h1() {
	t.content = t.content.replace_once('<h1', '<h1 class="main"')
}

// add_tip_class_to_blockquotes estiliza as citacoes. Um quadro no formato do GitHub
// (`> [!NOTE]` na primeira linha) ganha a classe do tipo e um titulo traduzido no lugar
// da marca; uma citacao comum fica como "dica" com o Veasel.
fn (mut t HTMLTransformer) add_tip_class_to_blockquotes() {
	open := '<blockquote>
<p>[!'
	mut res := ''
	mut rest := t.content
	for {
		i := rest.index('<blockquote>') or { break }
		res += rest[..i]
		rest = rest[i..]
		mut kind := ''
		if rest.starts_with(open) {
			k := rest[open.len..].all_before(']')
			if k in t.alerts {
				kind = k
			}
		}
		if kind == '' {
			res += '<blockquote class="tip">'
			rest = rest['<blockquote>'.len..]
			continue
		}
		res += '<blockquote class="tip alert alert-${kind.to_lower()}">
<p class="alert-title">${t.alerts[kind]}</p>
'
		rest = rest[open.len + kind.len + 1..]
		if rest.starts_with('</p>
') {
			rest = rest['</p>
'.len..] // marca sozinha num paragrafo
		} else {
			rest = '<p>' + rest.trim_left('
')
		}
	}
	t.content = res + rest
}

fn (mut t HTMLTransformer) prepare_v_and_c_code_for_playground() {
	// Until V has no good regex library.
	mut result := ''
	mut in_v_code_tag := false

	for line in t.content.split_into_lines() {
		mut new_line := line

		if line.starts_with(v_code_tag) || line.starts_with(c_code_tag) {
			new_line = new_line
				.replace(v_code_tag, '<div class="language-v">')
				.replace(c_code_tag, '<div class="language-c">')

			in_v_code_tag = true
		}

		if in_v_code_tag {
			if line.starts_with(code_tag_end) {
				new_line = new_line.replace(code_tag_end, '</div>')

				in_v_code_tag = false
			}
		}

		result += '${new_line}\n'
	}

	t.content = result
}

// heading_level devolve N se a linha e um titulo HTML de uma linha so
// (`<hN>...</hN>` ou `<hN class="...">...</hN>`), senao 0.
fn heading_level(line string) int {
	if line.len < 9 || !line.starts_with('<h') {
		return 0
	}
	d := line[2]
	if d < `1` || d > `6` || (line[3] != `>` && line[3] != ` `) {
		return 0
	}
	level := int(d - `0`)
	if !line.ends_with('</h${level}>') {
		return 0
	}
	return level
}

// add_anchors da a cada titulo o id calculado a partir do markdown de origem
// (mesmo algoritmo que tools/sync.v usou para reescrever os links).
fn (mut t HTMLTransformer) add_anchors() {
	mut result := ''
	mut next := 0
	mut seen := map[string]int{}
	for line in t.content.split_into_lines() {
		mut new_line := line
		level := heading_level(line)
		if level > 0 {
			if t.ids_from_html || next < t.headings.len {
				close := '</h${level}>'
				inner := line[line.index('>') or { 0 } + 1..line.len - close.len]
				mut id := ''
				if t.ids_from_html {
					text := html_text(inner)
					base := mdutil.gh_slug(text)
					n := seen[base]
					seen[base] = n + 1
					id = if n == 0 { base } else { '${base}-${n}' }
					t.found << mdutil.Heading{
						level: level
						text:  text
						id:    id
					}
				} else {
					id = t.headings[next].id
				}
				anchor := if level >= 2 {
					' <a href="#${id}" class="header-anchor" aria-hidden="true">#</a>'
				} else {
					''
				}
				new_line = '<h${level} id="${id}"' + line[3..line.index('>') or { 0 }] + '>' +
					inner + anchor + close
			}
			next++
		}
		result += '${new_line}\n'
	}
	if !t.ids_from_html && next != t.headings.len {
		eprintln('aviso: ${t.area}/${t.slug}: ${next} titulos no HTML, ${t.headings.len} no markdown; ids podem estar desalinhados')
	}
	t.content = result
}

// resolve_page_link transforma um link relativo para um arquivo .md de
// content/ (ex.: "v-types.md#x" ou "../tools/testing.md") no .html da pagina.
// Toda pagina fica em <lingua>/<area>/, entao o destino e sempre "../<area>/<pagina>.html".
fn (t HTMLTransformer) resolve_page_link(link string) ?string {
	path := link.all_before('#')
	frag := if link.contains('#') { '#' + link.all_after('#') } else { '' }
	if !path.ends_with('.md') {
		return none
	}
	key := if path.starts_with('../') { path[3..] } else { '${t.area}/${path}' }
	if page := t.known[key] {
		return '../' + page + frag
	}
	return none
}

fn (mut t HTMLTransformer) adjust_links() {
	lines := t.content.split_into_lines()
	pattern := '<a href="'
	mut result := ''

	for line in lines {
		mut new_line := line
		mut search_start_index := 0

		for {
			pattern_start_index := new_line.index_after(pattern, search_start_index) or { break }
			link_start_index := pattern_start_index + pattern.len
			link_end_index := new_line.index_after('"', link_start_index) or { break }
			link_content := new_line.substr(link_start_index, link_end_index)
			mut new_link_content := link_content
			if link_content.starts_with('#') {
				// ancora na propria pagina
				new_link_content = link_content
			} else if link_content.starts_with('http://') || link_content.starts_with('https://') {
				new_link_content = link_content
			} else if page := t.resolve_page_link(link_content) {
				new_link_content = page
			} else if t.link_base != '' && !link_content.starts_with('/') {
				new_link_content = t.link_base + link_content
			} else if link_content.starts_with('/') {
				new_link_content = v_repo_url + link_content
			} else if link_content.starts_with('../') {
				// relativo a doc/ no repositorio do V (ex.: ../vlib/x/README.md)
				new_link_content = v_repo_url + '/' + link_content[3..]
			} else {
				new_link_content = v_repo_doc_url + link_content
			}

			new_line = new_line.substr(0, link_start_index) + new_link_content +
				new_line.substr(link_end_index, new_line.len)
			search_start_index = link_start_index + new_link_content.len
		}

		result += '${new_line}\n'
	}

	t.content = result
}

// html_text: texto de um trecho de HTML (sem tags, entidades basicas decodificadas).
fn html_text(h string) string {
	mut out := []u8{cap: h.len}
	mut in_tag := false
	for c in h {
		if c == `<` {
			in_tag = true
		} else if c == `>` && in_tag {
			in_tag = false
		} else if !in_tag {
			out << c
		}
	}
	return out.bytestr().replace_each(['&lt;', '<', '&gt;', '>', '&quot;', '"', '&#39;', "'", '&amp;',
		'&']).trim_space()
}
