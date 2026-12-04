module main

// API da vlib: renderizacao.
//
//   <lingua>/api/index.html       indice por area (api.toml)
//   <lingua>/api/<modulo>.html    README do modulo + constantes, funcoes, tipos e metodos
//
// As paginas usam o mesmo templates/page.html do guia (profundidade 2, como
// <lingua>/<area>/<pagina>.html). O conteudo da API (README e comentarios dos
// simbolos) fica so em ingles, como vem do codigo do V: nao ha traducao. Nas outras
// linguas so a interface do portal e traduzida, e o texto em ingles leva lang="en".
import markdown
import mdutil

const v_fork_blob = 'https://github.com/luizcmarin/vlang/blob/'
const api_search_text = 600 // caracteres do README no indice de busca
const api_symbol_text = 160 // caracteres da descricao de um simbolo no indice de busca

// Plataformas que o `v doc -os cross` documenta juntas (document/doc.v: cross_platforms).
const cross_platforms = ['linux', 'macos', 'windows', 'freebsd', 'openbsd', 'netbsd', 'dragonfly',
	'android', 'termux', 'ios', 'solaris', 'haiku', 'serenity', 'vinix']

fn platform_name(p string) string {
	return match p {
		'ios' { 'iOS' }
		'macos' { 'macOS' }
		'linux' { 'Linux' }
		'windows' { 'Windows' }
		'freebsd' { 'FreeBSD' }
		'openbsd' { 'OpenBSD' }
		'netbsd' { 'NetBSD' }
		'dragonfly' { 'DragonFly BSD' }
		'js' { 'JavaScript' }
		'android' { 'Android' }
		'termux' { 'Termux' }
		'solaris' { 'Solaris' }
		'serenity' { 'SerenityOS' }
		'plan9' { 'Plan 9' }
		'vinix' { 'Vinix' }
		'haiku' { 'Haiku' }
		else { p }
	}
}

fn join_platforms(list []string, ui UI) string {
	names := list.map('<strong>${platform_name(it)}</strong>')
	if names.len == 1 {
		return names[0]
	}
	return names[..names.len - 1].join(', ') + ' ${ui.api_and} ' + names.last()
}

// platforms_note: "Disponivel apenas em Windows." etc. (vazio = todas as plataformas).
fn platforms_note(platforms []string, ui UI) string {
	if platforms.len == 0 {
		return ''
	}
	missing := cross_platforms.filter(it !in platforms)
	if missing == ['windows'] {
		return esc(ui.api_platforms_unix)
	}
	if missing.len < platforms.len {
		return esc(ui.api_platforms_except).replace('%s', join_platforms(missing, ui))
	}
	return esc(ui.api_platforms_only).replace('%s', join_platforms(platforms, ui))
}

// lang_attr: marca o texto em ingles nas paginas de outra lingua (leitor de tela,
// hifenizacao, tradutor do navegador).
fn lang_attr(lang Lang) string {
	return if lang.code == 'en' { '' } else { ' lang="en"' }
}

// first_line: a primeira linha descritiva do README, em texto puro (indice e home).
fn first_line(md string) string {
	mut fence := mdutil.FenceState{}
	mut para := []string{}
	for line in md.split_into_lines() {
		if fence.feed(line) {
			if para.len > 0 {
				break
			}
			continue
		}
		mut l := line.trim_space()
		if l == '' {
			if para.len > 0 {
				break
			}
			continue
		}
		if l.starts_with('#') || l.starts_with('|') || l.starts_with('<') || l.starts_with('![')
			|| l.starts_with('---') || l.starts_with('===') {
			if para.len > 0 {
				break
			}
			continue
		}
		l = l.trim_left('>').trim_space()
		if l.starts_with('[!') || l == '' {
			continue
		}
		para << l
	}
	return clip_sentence(strip_inline(para.join(' ')), 200)
}

// clip_sentence: ate o fim da primeira frase (". "), sem passar de `max` bytes.
fn clip_sentence(text string, max int) string {
	mut t := text.trim_space()
	mut from := 0
	for {
		i := t.index_after('. ', from) or { break }
		before := t[..i + 1]
		if before.ends_with('e.g.') || before.ends_with('i.e.') || before.ends_with('etc.')
			|| before.ends_with('vs.') || i < 20 {
			from = i + 2
			continue
		}
		t = before
		break
	}
	if t.len > max {
		t = utf8_cut(t, max).all_before_last(' ').trim_right(',;:') + '…'
	}
	return t
}

// first_sentence: o comeco da descricao de um simbolo, em texto puro.
fn first_sentence(doc string) string {
	return clip_sentence(strip_inline(doc.all_before('\n\n').replace('\n', ' ')), api_symbol_text)
}

fn kind_keyword(kind string) string {
	return match kind {
		'method' { 'fn' }
		else { kind }
	}
}

fn src_url(commit string, file string, line int) string {
	if file == '' {
		return ''
	}
	return '${v_fork_blob}${commit}/${file}#L${line}'
}

// doc_html: markdown de um comentario -> HTML. Os blocos de codigo ficam estaticos
// (sem editor) e os titulos viram h5, para nao competir com os da pagina.
fn doc_html(md string, link_base string, la string) string {
	if md.trim_space() == '' {
		return ''
	}
	mut h := markdown.to_html(md)
	h = h.replace('<code class="language-v">', '<code class="cm-static">')
	for n in 1 .. 5 {
		h = h.replace('<h${n}>', '<h5>').replace('</h${n}>', '</h5>')
	}
	h = rebase_links(h, link_base)
	return '<div class="api-doc"${la}>\n${h}</div>\n'
}

fn code_block(code string) string {
	return '<pre class="api-sig"><code class="cm-static">${esc(code)}</code></pre>\n'
}

fn (s Site) symbol_html(sym ApiSymbol, level int, ui UI, link_base string, la string) string {
	mut b := []string{}
	src := src_url(s.commit, sym.file, sym.line)
	src_link := if src == '' {
		''
	} else {
		' <a class="api-src" href="${src}" target="_blank" rel="noreferrer" title="${esc(ui.api_source)}" aria-label="${esc(ui.api_source)}"><svg width="14" height="14" viewBox="0 0 24 24" aria-hidden="true"><path d="M8 6l-6 6 6 6M16 6l6 6-6 6" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/></svg></a>'
	}
	b << '<section class="api-sym api-${sym.kind}">'
	b << '<h${level} id="${sym.id}" class="api-title"><span class="api-kw">${kind_keyword(sym.kind)}</span> <span class="api-name">${esc(sym.name)}</span> <a href="#${sym.id}" class="header-anchor" aria-hidden="true">#</a>${src_link}</h${level}>'
	note := platforms_note(sym.platforms, ui)
	if note != '' {
		b << '<p class="api-platforms">${note}</p>'
	}
	for d in sym.deprecated {
		b << '<p class="api-deprecated"><strong>${esc(ui.api_deprecated)}</strong> <code>${esc(d)}</code></p>'
	}
	if sym.attrs.len > 0 {
		b << '<p class="api-attrs">' + sym.attrs.map('<code>${esc(it)}</code>').join(' ') + '</p>'
	}
	b << code_block(sym.sig)
	if sym.own_docs {
		b << doc_html(sym.doc, link_base, la)
	}
	for v in sym.variants {
		vnote := platforms_note(v.platforms, ui)
		if vnote != '' {
			b << '<p class="api-platforms">${vnote}</p>'
		}
		b << code_block(v.sig)
		if sym.own_docs && v.doc != sym.doc {
			b << doc_html(v.doc, link_base, la)
		}
	}
	if !sym.own_docs {
		b << doc_html(sym.doc, link_base, la)
	}
	if sym.examples.len > 0 {
		label := if sym.examples.len > 1 { ui.api_examples } else { ui.api_example }
		b << '<p class="api-ex-title">${esc(label)}</p>'
		for ex in sym.examples {
			b << code_block(ex)
		}
	}
	b << '</section>'
	return b.join('\n') + '\n'
}

// api_nav: o que muda entre as paginas da API e o resto do site.
fn (s Site) api_tree(area string, current string) []NavLink {
	mut tree := []NavLink{}
	for m in s.api.modules {
		if m.area == area {
			tree << NavLink{
				title:  esc(m.name)
				url:    '${m.name}.html'
				active: m.name == current
			}
		}
	}
	return tree
}

fn (s Site) build_api(lang Lang, ui UI, ui_json_text string, pages []Page, out string) ![]SearchEntry {
	mods := s.api.modules
	for i, m in mods {
		prev := if i > 0 { mods[i - 1].name } else { '' }
		next := if i + 1 < mods.len { mods[i + 1].name } else { '' }
		html := s.render_api_module(lang, ui, ui_json_text, pages, m, prev, next)
		write_output_file(out, '${lang.code}/api/${m.name}.html', html)!
	}
	write_output_file(out, '${lang.code}/api/index.html', s.render_api_index(lang, ui,
		ui_json_text, pages))!
	eprintln('> ${lang.code}: API com ${mods.len} modulos')
	return s.api_search_entries(lang, ui)
}

fn (s Site) render_api_module(lang Lang, ui UI, ui_json_text string, pages []Page, m ApiModule, prev_name string, next_name string) string {
	root := '../../'
	up := '../'
	page := Page{
		area: 'api'
		slug: m.name
	}
	title := esc(m.name)
	section_title := esc(s.api.area_title(m.area, lang.code))
	sections := s.section_links(pages, lang, 'api', up)
	section_url := 'index.html#area-${m.area}'
	tree := s.api_tree(m.area, m.name)

	// introducao: o README do modulo, em ingles
	mut intro_md := m.readme
	if mdutil.scan_headings(intro_md).any(it.level == 1) {
		intro_md = mdutil.demote_headings(intro_md)
	}
	la := lang_attr(lang)
	notice := if la != '' && (m.readme != '' || !m.is_empty()) {
		'<div class="notice notice-api-en" role="note"><p>${esc(ui.api_notice_en)}</p></div>'
	} else {
		''
	}

	link_base := 'https://github.com/vlang/v/blob/master/${m.dir}/'
	mut toc := []TocItem{}
	mut body := []string{}
	body << '<h1 class="main">${esc(m.name)} <span class="api-badge">${esc(ui.api_module)}</span></h1>'
	if intro_md != '' {
		mut tr := HTMLTransformer{
			content:       markdown.to_html(intro_md)
			area:          'api'
			slug:          m.name
			link_base:     link_base
			alerts:        s.alert_labels(ui)
			ids_from_html: true
		}
		body << '<div class="api-readme"${la}>\n${tr.process()}</div>'
		for h in tr.found {
			if h.level == 2 {
				toc << TocItem{
					level: 2
					id:    h.id
					title: esc(mdutil.plain_title(h.text))
				}
			}
		}
	}
	groups := [
		ApiGroup{'api-constants', ui.api_constants, m.consts},
		ApiGroup{'api-functions', ui.api_functions, m.fns},
		ApiGroup{'api-types', ui.api_types, m.types},
		ApiGroup{'api-methods', ui.api_methods, m.methods},
	]
	for g in groups {
		if g.syms.len == 0 {
			continue
		}
		body << '<h2 id="${g.id}">${esc(g.title)} <a href="#${g.id}" class="header-anchor" aria-hidden="true">#</a></h2>'
		toc << TocItem{
			level: 2
			id:    g.id
			title: esc(g.title)
		}
		for sym in g.syms {
			body << s.symbol_html(sym, 3, ui, link_base, la)
			if g.id != 'api-constants' {
				toc << TocItem{
					level: 3
					id:    sym.id
					title: esc(sym.name)
				}
			}
			for meth in sym.methods {
				body << s.symbol_html(meth, 4, ui, link_base, la)
			}
		}
	}
	content := autolink(body.join('\n'), s.api.links, '')

	prev := NavLink{
		title: esc(prev_name)
		url:   if prev_name == '' { '' } else { '${prev_name}.html' }
	}
	next := NavLink{
		title: esc(next_name)
		url:   if next_name == '' { '' } else { '${next_name}.html' }
	}
	langs := s.lang_links(lang, root).map(LangLink{
		...it
		url: '${root}${it.code}/${page.url()}'
	})
	edit_url := '${v_fork_blob}${s.commit}/${if m.readme_path != '' { m.readme_path } else { m.dir }}'
	edit_label := ui.api_view_source
	commit_full := s.commit
	commit_short := s.commit#[..7]
	vversion := s.vversion
	update_date := s.update_time.ymmdd()
	return $tmpl('templates/page.html')
}

struct ApiGroup {
	id    string
	title string
	syms  []ApiSymbol
}

fn (s Site) render_api_index(lang Lang, ui UI, ui_json_text string, pages []Page) string {
	root := '../../'
	up := '../'
	page := Page{
		area: 'api'
		slug: 'index'
	}
	title := esc(ui.api_title)
	section_title := esc(ui.api_title)
	sections := s.section_links(pages, lang, 'api', up)
	section_url := 'index.html'
	mut tree := []NavLink{}
	mut toc := []TocItem{}
	mut body := []string{}
	body << '<h1 class="main">${esc(ui.api_title)}</h1>'
	body << '<p class="api-lead">${esc(ui.api_lead)}</p>'
	la := lang_attr(lang)
	for a in s.api.areas {
		list := s.api.modules.filter(it.area == a.id)
		if list.len == 0 {
			continue
		}
		at := esc(s.api.area_title(a.id, lang.code))
		tree << NavLink{
			title: at
			url:   '#area-${a.id}'
		}
		toc << TocItem{
			level: 2
			id:    'area-${a.id}'
			title: at
		}
		body << '<h2 id="area-${a.id}">${at} <a href="#area-${a.id}" class="header-anchor" aria-hidden="true">#</a></h2>'
		body << '<table class="api-index"><tbody>'
		for m in list {
			desc := first_line(m.readme)
			body << '<tr><td><a href="${m.name}.html"><code>${esc(m.name)}</code></a></td><td${la}>${esc(desc)}</td></tr>'
		}
		body << '</tbody></table>'
	}
	content := body.join('\n')
	notice := if la != '' {
		'<div class="notice notice-api-en" role="note"><p>${esc(ui.api_notice_en)}</p></div>'
	} else {
		''
	}
	prev := NavLink{}
	next := NavLink{}
	langs := s.lang_links(lang, root).map(LangLink{
		...it
		url: '${root}${it.code}/api/index.html'
	})
	edit_url := '${repo_url}/api.toml'
	edit_label := ui.edit_on_github
	commit_full := s.commit
	commit_short := s.commit#[..7]
	vversion := s.vversion
	update_date := s.update_time.ymmdd()
	return $tmpl('templates/page.html')
}

// api_search_entries: um item por modulo e um por simbolo (menos os do compilador
// e os tipos C.*), no mesmo formato do indice do guia.
fn (s Site) api_search_entries(lang Lang, ui UI) []SearchEntry {
	mut entries := []SearchEntry{}
	for m in s.api.modules {
		mut text := plain_text(m.readme.split('\n'))
		if text.len > api_search_text {
			text = utf8_cut(text, api_search_text)
		}
		entries << SearchEntry{
			title: m.name
			page:  '${ui.api_title} · ${ui.api_module}'
			url:   'api/${m.name}.html'
			text:  text
			en:    lang.code != 'en'
		}
		if m.area == 'compiler' {
			continue
		}
		for sym in m.all_symbols() {
			if sym.name == '' || sym.name.starts_with('C.') {
				continue
			}
			sig := sym.sig.all_before('\n').trim_space()
			entries << SearchEntry{
				title: '${m.name}.${sym.name}'
				page:  m.name
				url:   'api/${m.name}.html#${sym.id}'
				text:  (sig + ' ' + first_sentence(sym.doc)).trim_space()
				en:    lang.code != 'en' && sym.doc != ''
			}
		}
	}
	return entries
}

fn utf8_cut(s string, n int) string {
	mut t := s[..n]
	for t.len > 0 && (t[t.len - 1] & 0xC0) == 0x80 {
		t = t[..t.len - 1]
	}
	if t.len > 0 && t[t.len - 1] >= 0xC0 {
		t = t[..t.len - 1]
	}
	return t
}

// autolink: `<code>os.read_file</code>` (codigo inline, fora de <pre> e de <a>) vira
// link para o simbolo na pagina da API. Aceita tambem `os.read_file()`.
// `prefix` leva da pagina atual a pasta api/ ('' nas paginas da propria API).
fn autolink(html string, links map[string]string, prefix string) string {
	if links.len == 0 {
		return html
	}
	open_tag := '<code>'
	close_tag := '</code>'
	mut out := []u8{cap: html.len + 1024}
	mut pos := 0
	mut in_a := false
	for {
		i := html.index_after(open_tag, pos) or { break }
		seg := html[pos..i]
		ia := seg.last_index('<a ') or { -1 }
		ib := seg.last_index('</a>') or { -1 }
		if ia > ib {
			in_a = true
		} else if ib > ia {
			in_a = false
		}
		out << seg.bytes()
		j := html.index_after(close_tag, i + open_tag.len) or { break }
		code := html[i + open_tag.len..j]
		after_pre := i >= 5 && html[i - 5..i] == '<pre>'
		key := code.trim_string_right('()')
		target := if in_a || after_pre || !key.contains('.') { '' } else { links[key] or { '' } }
		whole := html[i..j + close_tag.len]
		if target != '' {
			out << '<a class="api-link" href="${prefix}${target}">${whole}</a>'.bytes()
		} else {
			out << whole.bytes()
		}
		pos = j + close_tag.len
	}
	out << html[pos..].bytes()
	return out.bytestr()
}

// rebase_links: links relativos de um comentario (ex.: "rate_limit.md") apontam para
// a pasta do modulo no GitHub; "#x", "http..." e "/..." ficam como estao.
fn rebase_links(h string, base string) string {
	pat := '<a href="'
	if !h.contains(pat) {
		return h
	}
	mut parts := h.split(pat)
	for i in 1 .. parts.len {
		p := parts[i]
		if !(p.starts_with('#') || p.starts_with('http://') || p.starts_with('https://')
			|| p.starts_with('/') || p.starts_with('mailto:')) {
			parts[i] = base + p
		}
	}
	return parts.join(pat)
}
