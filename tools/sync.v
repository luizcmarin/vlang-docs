// tools/sync.v: importa e acompanha o doc/docs.md do upstream.
//
// O docs.md do V e um arquivo unico de ~12 mil linhas. O portal guarda o
// conteudo dividido: um arquivo por secao `##`, em content/en/<area>/<slug>.md,
// com um cabecalho TOML (+++ ... +++) que registra de onde veio e o hash da
// secao no momento da importacao.
//
// Uso (a partir da raiz do branch portal):
//
//   v run tools/sync.v --docs ../vlang/doc/docs.md            # relatorio, nada e gravado
//   v run tools/sync.v --docs ../vlang/doc/docs.md --write    # grava secoes novas (e nav.toml, se faltar)
//   v run tools/sync.v --docs ../vlang/doc/docs.md --write --update-changed
//                                                            # tambem regrava secoes que mudaram no upstream
//   v run tools/sync.v --docs ../vlang/doc/docs.md --report sync.md
//                                                            # grava o relatorio em Markdown, so se algo mudou
//                                                            # (o workflow semanal abre a issue com ele)
//
// Sem --update-changed, paginas que mudaram no upstream so sao listadas:
// elas podem ter edicoes locais (e traducoes PT-BR) que nao devem ser perdidas.
module main

import os
import flag
import crypto.sha256
import mdutil

// secoes do docs.md que nao viram pagina (o sumario e gerado pelo nav)
const skipped_titles = ['Table of Contents']

// area (pasta em content/en/) de cada secao `##` do docs.md. Secao que nao
// estiver aqui cai em `language` e gera um aviso.
const area_of = {
	'Introduction':                                  'learn'
	'Installing V from source':                      'learn'
	'Upgrading V to latest version':                 'learn'
	'Project-local compiler versions with `.vvmrc`': 'learn'
	'The default compiler':                          'learn'
	'Packaging V for distribution':                  'learn'
	'Getting started':                               'learn'
	'Hello World':                                   'learn'
	'Running a project folder with several files':   'learn'
	'Other online resources':                        'learn'
	'Testing':                                       'tools'
	'Writing Documentation':                         'tools'
	'Tools':                                         'tools'
	'Package management':                            'tools'
	'Debugger':                                      'tools'
	'Call stack':                                    'tools'
	'Trace':                                         'tools'
	'Debugging':                                     'tools'
	'Memory management':                             'advanced'
	'Memory-unsafe code':                            'advanced'
	'Performance tuning':                            'advanced'
	'Cross compilation':                             'advanced'
	'Compiling for iOS':                             'advanced'
	'V and C':                                       'advanced'
}

// ordem das areas no nav.toml e seus titulos
const areas = [
	['learn', 'Learn', 'Aprender'],
	['language', 'Language', 'Linguagem'],
	['tools', 'Tools', 'Ferramentas'],
	['advanced', 'Advanced Topics', 'Tópicos avançados'],
]

struct Section {
mut:
	title      string
	start_line int      // linha (base 1) do `## ` no docs.md
	lines      []string // do `## Titulo` ate antes da proxima secao
	area       string
	slug       string
	hash       string
	body       string           // markdown final da pagina (titulos promovidos, links reescritos)
	headings   []mdutil.Heading // titulos da pagina (ja promovidos)
}

// DocHeading e um titulo do docs.md inteiro, com o id global (GitHub).
struct DocHeading {
	section int // -1 = antes da primeira secao `##`
	ordinal int // posicao entre os titulos da secao
	id      string
}

struct Options {
	docs           string @[required]
	content        string = 'content/en'
	nav            string = 'nav.toml'
	write          bool
	update_changed bool
	report         string
	upstream       string // so entra no relatorio: de onde veio o docs.md (ex.: vlang/vlang@abc123)
}

fn main() {
	opt_, _ := flag.to_struct[Options](os.args, skip: 1) or {
		eprintln('erro: ${err}')
		eprintln('uso: v run tools/sync.v --docs <docs.md> [--write] [--update-changed]')
		exit(2)
	}
	docs_abs := os.real_path(opt_.docs)
	opt := Options{
		...opt_
		docs: docs_abs
	}
	os.chdir(os.dir(os.dir(@FILE))) or { panic(err) }
	raw := os.read_file(opt.docs) or {
		eprintln('nao consegui ler ${opt.docs}: ${err}')
		exit(1)
	}
	text := raw.replace('\r\n', '\n')

	mut sections, doc_headings := split_sections(text)
	assign_areas_and_slugs(mut sections)
	build_pages(mut sections, doc_headings)
	skipped := sections.filter(it.title in skipped_titles).len
	sections = sections.filter(it.title !in skipped_titles)

	mut st := Stats{}
	for s in sections {
		st.handle(s, opt)
	}
	st.report_orphans(sections, opt)
	nav_state := if opt.write {
		write_nav_if_missing(sections, opt)
	} else {
		'nao verificado (sem --write)'
	}

	println('')
	println('=== sync: ${opt.docs} ===')
	println('secoes no docs.md : ${sections.len} (+ ${skipped} ignorada(s))')
	println('novas             : ${st.new_pages.len}')
	println('mudaram           : ${st.changed.len}')
	println('iguais            : ${st.same}')
	println('removidas         : ${st.removed.len}')
	println('nav.toml          : ${nav_state}')
	for t in st.new_pages {
		println('  nova no upstream: ${t}')
	}
	for t in st.changed {
		println('  mudou no upstream: ${t}')
	}
	for t in st.removed {
		println('  sem secao no docs.md: ${t}')
	}
	if !opt.write && (st.new_pages.len > 0 || st.changed.len > 0) {
		println('(relatorio apenas; use --write para gravar)')
	}
	if opt.report != '' {
		if os.exists(opt.report) {
			os.rm(opt.report) or { panic(err) }
		}
		if st.new_pages.len + st.changed.len + st.removed.len > 0 {
			os.write_file(opt.report, st.markdown(opt)) or { panic(err) }
			println('relatorio         : ${opt.report}')
		}
	}
}

// markdown e o relatorio para a issue do workflow semanal (o texto e para o dono do fork).
fn (st Stats) markdown(opt Options) string {
	mut sb := []string{}
	origem := if opt.upstream != '' { '`${opt.upstream}`' } else { 'o docs.md' }
	sb << 'O `tools/sync.v` comparou as paginas de `content/en/` com ${origem}.'
	sb << ''
	lists := [
		['Secoes novas no upstream', 'nao existem em `content/en/`'],
		['Secoes que mudaram no upstream', 'o `source_hash` nao bate'],
		['Paginas sem secao no docs.md', 'removidas ou renomeadas no upstream'],
	]
	items := [st.new_pages, st.changed, st.removed]
	for i, l in lists {
		if items[i].len == 0 {
			continue
		}
		sb << '### ${l[0]} (${items[i].len})'
		sb << ''
		sb << '_${l[1]}_'
		sb << ''
		for t in items[i] {
			sb << '- `${t.all_before('  (')}`' + if t.contains('  (') {
				' ${t.all_after('  ')}'
			} else {
				''
			}
		}
		sb << ''
	}
	sb << '### Como trazer'
	sb << ''
	sb << '```sh'
	sb << 'v run tools/sync.v --docs ../vlang/doc/docs.md --write --update-changed'
	sb << '```'
	sb << ''
	sb << 'Depois: conferir o diff, acertar o `nav.toml` (pagina nova ou removida) e atualizar as'
	sb << 'traducoes em `content/pt-br/` que o build marcar como desatualizadas.'
	return sb.join('\n') + '\n'
}

// ---------------------------------------------------------------- leitura

fn split_sections(text string) ([]Section, []DocHeading) {
	mut sections := []Section{}
	mut doc_headings := []DocHeading{}
	mut raw_headings := []mdutil.Heading{}
	mut fence := mdutil.FenceState{}
	mut cur := -1
	mut ordinal := 0
	mut divider := ''
	for idx, line in text.split('\n') {
		if !fence.feed(line) {
			if level, title := mdutil.parse_heading(line) {
				if level == 1 && cur >= 0 {
					// divisor de parte (ex.: "# Advanced Topics"): nao e conteudo
					// de pagina. Vira o titulo da area no nav.
					divider = title
					raw_headings << mdutil.Heading{
						level: level
						text:  title
						line:  idx
					}
					doc_headings << DocHeading{
						section: -2
						ordinal: 0
					}
					eprintln('aviso: divisor de parte "${divider}" (linha ${idx + 1}) removido da pagina anterior')
					continue
				}
				raw_headings << mdutil.Heading{
					level: level
					text:  title
					line:  idx
				}
				if level == 2 {
					sections << Section{
						title:      title
						start_line: idx + 1
					}
					cur++
					ordinal = 0
				} else {
					ordinal++
				}
				doc_headings << DocHeading{
					section: cur
					ordinal: if level == 2 { 0 } else { ordinal }
				}
				if cur >= 0 {
					sections[cur].lines << line
				}
				continue
			}
		}
		if cur >= 0 {
			sections[cur].lines << line
		}
	}
	// ids globais (GitHub) para o documento inteiro
	mdutil.assign_ids(mut raw_headings)
	for i, mut dh in doc_headings {
		doc_headings[i] = DocHeading{
			...dh
			id: raw_headings[i].id
		}
	}
	return sections, doc_headings
}

fn assign_areas_and_slugs(mut sections []Section) {
	mut used := map[string]bool{}
	for mut s in sections {
		s.area = area_of[s.title] or { 'language' } // padrao: tudo que nao e de outra area
		mut slug := mdutil.slugify(s.title)
		if slug in used {
			mut n := 2
			for '${slug}-${n}' in used {
				n++
			}
			slug = '${slug}-${n}'
		}
		used[slug] = true
		s.slug = slug
	}
}

// ---------------------------------------------------------------- paginas

fn build_pages(mut sections []Section, doc_headings []DocHeading) {
	// 1. corpo promovido + ids locais de cada pagina
	for mut s in sections {
		// remove linhas em branco finais; o hash cobre o texto original da secao
		for s.lines.len > 0 && s.lines.last().trim_space() == '' {
			s.lines.delete_last()
		}
		raw := s.lines.join('\n') + '\n'
		s.hash = sha256.hexhash(raw)[..16]
		s.body = mdutil.promote_headings(s.lines.join('\n'))
		s.headings = mdutil.scan_headings(s.body)
	}
	// 2. mapa: id global do docs.md -> (secao, id local)
	mut target := map[string][2]string{} // id -> [indice da secao, id local]
	for dh in doc_headings {
		if dh.section < 0 {
			continue
		}
		hs := sections[dh.section].headings
		if dh.ordinal >= hs.len {
			continue
		}
		local := if dh.ordinal == 0 { '' } else { hs[dh.ordinal].id }
		target[dh.id] = [dh.section.str(), local]!
	}
	// 3. reescreve `](#ancora)` -> link relativo entre arquivos de content
	for i, mut s in sections {
		if s.title in skipped_titles {
			continue
		}
		s.body = rewrite_links(s.body, i, sections, target, s.title)
	}
}

fn rel_path(from Section, to Section) string {
	if from.area == to.area {
		return '${to.slug}.md'
	}
	return '../${to.area}/${to.slug}.md'
}

fn rewrite_links(body string, cur int, sections []Section, target map[string][2]string, title string) string {
	mut fence := mdutil.FenceState{}
	mut out := []string{}
	for line in body.split('\n') {
		if fence.feed(line) || !line.contains('](#') {
			out << line
			continue
		}
		mut res := ''
		mut rest := line
		for {
			i := rest.index('](#') or { break }
			res += rest[..i + 2]
			rest = rest[i + 3..]
			j := rest.index_any(') ') // fim do alvo (ignora "titulo" opcional)
			if j < 0 {
				res += '#'
				break
			}
			anchor := rest[..j]
			if t := target[anchor] {
				si := t[0].int()
				frag := if t[1] == '' { '' } else { '#${t[1]}' }
				if si == cur {
					res += if frag == '' { '#' + sections[si].headings[0].id } else { frag }
				} else {
					res += rel_path(sections[cur], sections[si]) + frag
				}
			} else {
				eprintln('aviso: link para ancora desconhecida "#${anchor}" na secao "${title}"')
				res += '#' + anchor
			}
			rest = rest[j..]
		}
		out << res + rest
	}
	return out.join('\n')
}

fn toml_str(s string) string {
	return '"' + s.replace('\\', '\\\\').replace('"', '\\"') + '"'
}

fn page_text(s Section) string {
	return '+++\ntitle = ${toml_str(s.title)}\nsource = ${toml_str('docs.md#' + mdutil.gh_slug(s.title))}\nsource_hash = ${toml_str(s.hash)}\n+++\n\n${s.body}\n'
}

// ---------------------------------------------------------------- gravacao

struct Stats {
mut:
	new_pages []string
	changed   []string
	removed   []string
	same      int
}

fn page_path(s Section, opt Options) string {
	return os.join_path(opt.content, s.area, '${s.slug}.md')
}

fn existing_hash(path string) string {
	txt := os.read_file(path) or { return '' }
	for line in txt.split('\n')#[..8] {
		if line.starts_with('source_hash') {
			return line.all_after('=').trim_space().trim('"')
		}
	}
	return ''
}

fn (mut st Stats) handle(s Section, opt Options) {
	path := page_path(s, opt)
	if !os.exists(path) {
		st.new_pages << '${s.area}/${s.slug}'
		if opt.write {
			write_page(path, page_text(s))
		}
		return
	}
	if existing_hash(path) == s.hash {
		st.same++
		return
	}
	st.changed << '${s.area}/${s.slug}  (${s.title})'
	if opt.write && opt.update_changed {
		write_page(path, page_text(s))
	}
}

fn write_page(path string, text string) {
	os.mkdir_all(os.dir(path)) or { panic(err) }
	os.write_file(path, text) or { panic(err) }
}

fn (mut st Stats) report_orphans(sections []Section, opt Options) {
	mut known := map[string]bool{}
	for s in sections {
		known['${s.area}/${s.slug}'] = true
	}
	areas_dirs := os.ls(opt.content) or { return }
	for a in areas_dirs {
		dir := os.join_path(opt.content, a)
		if !os.is_dir(dir) {
			continue
		}
		for f in os.ls(dir) or { [] } {
			if !f.ends_with('.md') {
				continue
			}
			key := '${a}/${f.all_before_last('.md')}'
			// so paginas importadas do docs.md (tem `source = "docs.md#..."`)
			txt := os.read_file(os.join_path(dir, f)) or { continue }
			if txt.contains('source = "docs.md#') && key !in known {
				st.removed << key
			}
		}
	}
}

// ---------------------------------------------------------------- nav.toml

fn write_nav_if_missing(sections []Section, opt Options) string {
	if os.exists(opt.nav) {
		mut missing := []string{}
		nav := os.read_file(opt.nav) or { '' }
		for s in sections {
			if !nav.contains('"${s.slug}"') {
				missing << '${s.area}/${s.slug}'
			}
		}
		if missing.len > 0 {
			return 'ja existe; FALTAM no nav: ${missing.join(', ')}'
		}
		return 'ja existe (ok)'
	}
	mut sb := []string{}
	sb << '# Ordem e titulos das secoes e paginas do portal.'
	sb << '# Gerado por tools/sync.v na primeira importacao; a partir dai e editado a mao.'
	sb << '# `pages` lista os nomes de arquivo (sem .md) de content/<lingua>/<secao>/, na ordem de exibicao.'
	for a in areas {
		sb << ''
		sb << '[[section]]'
		sb << 'id = ${toml_str(a[0])}'
		sb << 'title = { en = ${toml_str(a[1])}, pt-br = ${toml_str(a[2])} }'
		mut pages := []string{}
		for s in sections {
			if s.area == a[0] {
				pages << toml_str(s.slug)
			}
		}
		sb << 'pages = [\n    ${pages.join(',\n    ')},\n]'
	}
	os.write_file(opt.nav, sb.join('\n') + '\n') or { return 'erro ao gravar: ${err}' }
	return 'criado'
}
