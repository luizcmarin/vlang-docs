module main

// API da vlib: carga dos dados.
//
// Entrada: um arquivo JSON por modulo, gerado por
//   <vroot>/v doc -m -f json -os cross -no-timestamp -o <dir> vlib
// mais o README.md de cada modulo, lido direto de <vroot>/vlib/<modulo>/.
// (O `-comments` do v doc poria o README no JSON, mas gera JSON invalido em
// alguns modulos; por isso o README e lido aqui, como o proprio vdoc faz.)
//
// O JSON traz os comentarios crus de cada simbolo. As funcoes `merge_*`,
// `last_comment_block` e `node_examples` abaixo reproduzem o que o vdoc faz
// com eles (cmd/tools/vdoc/document/{node,utils}.v e html.v), para o texto
// ficar igual ao do modules.vlang.io.
import os
import json2
import toml

// ---------------------------------------------------------------- JSON do vdoc

struct VdocPos {
	line_nr int
}

struct VdocComment {
	text     string
	is_multi bool
	pos      VdocPos
}

struct VdocNode {
	name        string
	content     string
	comments    []VdocComment
	pos         VdocPos
	file_path   string
	kind        string
	tags        []string
	parent_name string
	children    []VdocNode
	platforms   []string
	variants    []VdocNode
}

struct VdocModule {
	module_name string
	contents    []VdocNode
}

// ------------------------------------------------------------------- modelo

struct ApiSymbol {
	id         string // ancora na pagina do modulo
	name       string // nome exibido: read_file, File, File.close, pi
	kind       string // fn, method, struct, enum, interface, type, const
	sig        string // declaracao (sem as linhas de atributo, que vao em `attrs`)
	attrs      []string
	deprecated []string
	doc        string // markdown
	examples   []string
	platforms  []string
	file       string      // caminho relativo ao vroot (vlib/os/os.v)
	line       int         // 1 = primeira linha
	variants   []ApiSymbol // outras declaracoes (com -os cross)
	own_docs   bool        // as variantes tem comentarios proprios
	methods    []ApiSymbol
}

struct ApiModule {
	name        string
	dir         string // relativo ao vroot: vlib/net/http
	readme      string // markdown do README (sem front matter), ou ''
	readme_path string // relativo ao vroot
	consts      []ApiSymbol
	fns         []ApiSymbol
	types       []ApiSymbol
	methods     []ApiSymbol // metodos de tipos declarados em outro modulo
	area        string
}

fn (m ApiModule) is_empty() bool {
	return m.consts.len + m.fns.len + m.types.len + m.methods.len == 0
}

// all_symbols devolve todos os simbolos, metodos inclusive, na ordem da pagina.
fn (m ApiModule) all_symbols() []ApiSymbol {
	mut out := []ApiSymbol{}
	out << m.consts
	out << m.fns
	for t in m.types {
		out << t
		out << t.methods
	}
	out << m.methods
	return out
}

struct ApiArea {
	id       string
	titles   map[string]string
	prefixes []string
}

struct ApiData {
	areas   []ApiArea
	modules []ApiModule       // em ordem: por area (ordem do api.toml), depois por nome
	links   map[string]string // "os.read_file" -> "os.html#read_file" (autolink)
}

fn (a ApiData) enabled() bool {
	return a.modules.len > 0
}

fn (a ApiData) area_title(id string, lang string) string {
	for ar in a.areas {
		if ar.id == id {
			return ar.titles[lang] or { ar.titles['en'] }
		}
	}
	return id
}

// ------------------------------------------------------------------- carga

// api_json_dir devolve a pasta com os JSON do vdoc. Sem --api-json, gera em
// .cache/api/<commit>/ (uma vez por commit do V; demora uns 20-30 s).
fn api_json_dir(arg string, vroot string, commit string) !string {
	if arg != '' {
		if !os.is_dir(arg) {
			return error('--api-json: a pasta ${arg} nao existe')
		}
		return arg
	}
	dir := os.join_path('.cache', 'api', commit#[..12])
	if os.is_dir(dir) && os.exists(os.join_path(dir, '.ok')) {
		return dir
	}
	os.rmdir_all(dir) or {}
	os.mkdir_all(dir)!
	vexe := os.join_path(os.real_path(vroot), if os.user_os() == 'windows' { 'v.exe' } else { 'v' })
	eprintln('> gerando o JSON da API com ${vexe} doc (uma vez por commit do V)...')
	res := os.exec([vexe, 'doc', '-m', '-f', 'json', '-os', 'cross', '-no-timestamp', '-o',
		os.real_path(dir), 'vlib'])
	if res.exit_code != 0 {
		return error('v doc falhou (${res.exit_code}):\n${res.output#[-2000..]}')
	}
	// Varias pastas declaram `module builtin` (builtin/js, builtin/wasm_bare...). O
	// `v doc -m` grava todas em builtin.json, em paralelo, e o arquivo sai corrompido.
	// Gerar so vlib/builtin de novo deixa o builtin.json certo.
	res2 := os.exec([vexe, 'doc', '-f', 'json', '-os', 'cross', '-no-timestamp', '-o',
		os.real_path(dir), os.join_path(os.real_path(vroot), 'vlib', 'builtin')])
	if res2.exit_code != 0 {
		return error('v doc vlib/builtin falhou (${res2.exit_code}):\n${res2.output#[-2000..]}')
	}
	os.write_file(os.join_path(dir, '.ok'), commit)!
	return dir
}

fn load_api_areas(path string) ![]ApiArea {
	doc := toml.parse_file(path)!
	mut areas := []ApiArea{}
	for a in doc.value('area').array() {
		mut titles := map[string]string{}
		for l in all_langs {
			t := a.value('title.${l.code}').string()
			if t != '' {
				titles[l.code] = t
			}
		}
		id := a.value('id').string()
		if 'en' !in titles {
			return error('${path}: a area "${id}" nao tem titulo em en')
		}
		areas << ApiArea{
			id:       id
			titles:   titles
			prefixes: a.value('modules').array().map(it.string())
		}
	}
	if areas.len == 0 || areas.last().prefixes.len > 0 {
		return error('${path}: a ultima area deve ter `modules = []` (recebe o que sobrar)')
	}
	return areas
}

fn area_of(areas []ApiArea, name string) string {
	for a in areas {
		for p in a.prefixes {
			if name == p || name.starts_with(p + '.') {
				return a.id
			}
		}
	}
	return areas.last().id
}

// skip_module: modulos que o vdoc encontra mas que sao fixtures de teste do V.
fn skip_module(name string) bool {
	if name == 'main' || name.contains('..') {
		return true
	}
	for part in name.split('.') {
		if part in ['compiler_tests', 'slow_tests', 'tests', 'testdata'] {
			return true
		}
	}
	return false
}

fn load_api(json_dir string, vroot string, areas_path string) !ApiData {
	areas := load_api_areas(areas_path)!
	vroot_abs := os.real_path(vroot).replace('\\', '/').trim_right('/') + '/'
	mut files := os.ls(json_dir)!.filter(it.ends_with('.json'))
	files.sort()
	mut mods := []ApiModule{}
	for f in files {
		text := os.read_file(os.join_path(json_dir, f))!
		vm := json2.decode[VdocModule](text) or { return error('${f}: ${err}') }
		if skip_module(vm.module_name) {
			continue
		}
		m := build_module(vm, vroot, vroot_abs, areas)
		if m.is_empty() && m.readme == '' {
			continue
		}
		mods << m
	}
	// ordem: area (como no api.toml), depois nome
	mut ordered := []ApiModule{}
	for a in areas {
		mut list := mods.filter(it.area == a.id)
		list.sort(a.name < b.name)
		ordered << list
	}
	mut links := map[string]string{}
	for m in ordered {
		// submodulo (`db.sqlite`) -> pagina do modulo; um nome sem ponto (`os`) e
		// ambiguo demais no texto para virar link
		if m.name.contains('.') {
			links[m.name] = '${m.name}.html'
		}
	}
	for m in ordered {
		for s in m.all_symbols() {
			key := '${m.name}.${s.name}'
			// a primeira declaracao ganha (constantes por plataforma repetem o nome)
			if !s.name.starts_with('C.') && key !in links {
				links[key] = '${m.name}.html#${s.id}'
			}
		}
	}
	// apelido pelo ultimo nome, como no codigo (`import net.http` -> `http.get`), so
	// quando nao e ambiguo: um unico modulo termina assim e nao ha modulo de topo igual
	mut by_last := map[string][]string{}
	for m in ordered {
		by_last[m.name.all_after_last('.')] << m.name
	}
	for m in ordered {
		short := m.name.all_after_last('.')
		if short == m.name || by_last[short].len != 1 {
			continue
		}
		for s in m.all_symbols() {
			key := '${short}.${s.name}'
			if !s.name.starts_with('C.') && key !in links {
				links[key] = '${m.name}.html#${s.id}'
			}
		}
	}
	return ApiData{
		areas:   areas
		modules: ordered
		links:   links
	}
}

fn rel_path(path string, vroot_abs string) string {
	p := path.replace('\\', '/')
	if p.starts_with(vroot_abs) {
		return p[vroot_abs.len..]
	}
	return p
}

fn build_module(vm VdocModule, vroot string, vroot_abs string, areas []ApiArea) ApiModule {
	// pasta do modulo: vlib/<a>/<b>; se nao existir, a pasta do primeiro arquivo
	mut dir := 'vlib/' + vm.module_name.replace('.', '/')
	if !os.is_dir(os.join_path(vroot, dir)) {
		for n in vm.contents {
			f := if n.file_path != '' {
				n.file_path
			} else if n.children.len > 0 {
				n.children[0].file_path
			} else {
				''
			}
			if f != '' {
				dir = os.dir(rel_path(f, vroot_abs))
				break
			}
		}
	}
	readme, readme_path := read_readme(vroot, dir)
	mut ids := map[string]bool{}
	mut consts := []ApiSymbol{}
	mut fns := []ApiSymbol{}
	mut types := []ApiSymbol{}
	mut methods := []ApiSymbol{}
	for n in vm.contents {
		match n.kind {
			'const_group' {
				for c in n.children {
					consts << make_symbol(c, 'const', '', vroot_abs, mut ids)
				}
			}
			'function' {
				fns << make_symbol(n, 'fn', '', vroot_abs, mut ids)
			}
			'method' {
				methods << make_symbol(n, 'method', n.parent_name, vroot_abs, mut ids)
			}
			else {
				kind := if n.kind == 'typedef' { 'type' } else { n.kind }
				mut t := make_symbol(n, kind, '', vroot_abs, mut ids)
				mut ms := []ApiSymbol{}
				for c in n.children {
					if c.kind == 'method' {
						ms << make_symbol(c, 'method', n.name, vroot_abs, mut ids)
					}
				}
				ms.sort(a.name < b.name)
				types << ApiSymbol{
					...t
					methods: ms
				}
			}
		}
	}
	consts.sort(a.name < b.name)
	fns.sort(a.name < b.name)
	types.sort(a.name < b.name)
	methods.sort(a.name < b.name)
	return ApiModule{
		name:        vm.module_name
		dir:         dir
		readme:      readme
		readme_path: readme_path
		consts:      consts
		fns:         fns
		types:       types
		methods:     methods
		area:        area_of(areas, vm.module_name)
	}
}

// read_readme le README.md (ou readme.md) da pasta do modulo, sem o front matter `---`.
// Uma pasta `src` sem README usa o da pasta de cima (como o vdoc).
fn read_readme(vroot string, dir string) (string, string) {
	for name in ['readme.md', 'README.md'] {
		p := os.join_path(vroot, dir, name)
		if os.exists(p) {
			mut text := (os.read_file(p) or { '' }).replace('\r\n', '\n')
			if text.starts_with('---\n') {
				if end := text.index('\n---\n') {
					text = text[end + 5..]
				}
			}
			return text.trim_space(), '${dir}/${name}'
		}
	}
	if dir.ends_with('/src') {
		return read_readme(vroot, dir.all_before_last('/'))
	}
	return '', ''
}

fn const_name(content string) string {
	mut c := content.trim_space()
	for c.starts_with('@[') {
		c = c.all_after('\n').trim_space()
	}
	c = c.trim_string_left('pub ').trim_string_left('const ').trim_space()
	mut end := 0
	for end < c.len && (c[end].is_letter() || c[end].is_digit() || c[end] == `_`) {
		end++
	}
	return c[..end]
}

fn make_symbol(n VdocNode, kind string, parent string, vroot_abs string, mut ids map[string]bool) ApiSymbol {
	name := match kind {
		'const' { const_name(n.content) }
		'method' {
			if parent != '' { '${parent}.${n.name}' } else { n.name }
		}
		else { n.name }
	}
	mut id := name
	if id == '' || ids[id] {
		mut i := 2
		for ids['${name}-${i}'] {
			i++
		}
		id = '${name}-${i}'
	}
	ids[id] = true
	doc := merge_comments_without_examples(n.comments)
	mut variants := []ApiSymbol{}
	mut own := false
	for v in n.variants {
		vdoc := merge_comments_without_examples(v.comments)
		if v.comments.len > 0 && vdoc != doc {
			own = true
		}
		variants << ApiSymbol{
			sig:       v.content
			doc:       vdoc
			platforms: v.platforms
			file:      rel_path(v.file_path, vroot_abs)
			line:      v.pos.line_nr + 1
		}
	}
	has_variants := variants.len > 0
	return ApiSymbol{
		id:         id
		name:       name
		kind:       kind
		sig:        if has_variants { n.content } else { without_attribute_lines(n.content) }
		attrs:      if has_variants { [] } else { n.tags.filter(!is_deprecated_attr(it)) }
		deprecated: if has_variants { [] } else { n.tags.filter(is_deprecated_attr(it)) }
		doc:        doc
		examples:   node_examples(n.comments)
		platforms:  n.platforms
		file:       rel_path(n.file_path, vroot_abs)
		line:       n.pos.line_nr + 1
		variants:   variants
		own_docs:   own
	}
}

fn is_deprecated_attr(tag string) bool {
	return tag.trim_string_left('@[').starts_with('deprecated')
}

fn without_attribute_lines(content string) string {
	if !content.starts_with('@[') {
		return content
	}
	lines := content.split('\n')
	mut i := 0
	for i < lines.len && lines[i].starts_with('@[') {
		i++
	}
	return lines[i..].join('\n')
}

// ------------------------------------------- comentarios (porta do vdoc)

const example_prefix = '\x01 Example: '
const highlight_keys = ['note:', 'fixme:', 'todo:']
const horizontal_rule_chars = ['-', '=', '*', '_', '~']

fn (c VdocComment) is_example() bool {
	return c.text.trim_space().starts_with(example_prefix)
}

fn (c VdocComment) is_multi_line_example() bool {
	return c.text.trim_space() == '\x01 Example:'
}

fn (c VdocComment) has_triple_backtick() bool {
	return c.text.starts_with('\x01 ```')
}

// last_comment_block: os comentarios de linha do ultimo grupo de linhas seguidas.
fn last_comment_block(comments []VdocComment) []VdocComment {
	mut block := []VdocComment{}
	for i := comments.len - 1; i >= 0; i-- {
		if comments[i].is_multi {
			continue
		}
		block << comments[i]
		if i > 0 && comments[i - 1].pos.line_nr + 1 < comments[i].pos.line_nr {
			break
		}
	}
	return block.reverse()
}

fn merge_comments_without_examples(all []VdocComment) string {
	comments := last_comment_block(all)
	mut sans := []VdocComment{cap: comments.len}
	for i := 0; i < comments.len; i++ {
		if comments[i].is_example() {
			continue
		}
		if comments[i].is_multi_line_example() {
			if i + 1 == comments.len || !comments[i + 1].has_triple_backtick() {
				sans << comments[i]
				continue
			}
			i += 2
			for i < comments.len && !comments[i].has_triple_backtick() {
				i++
			}
		} else {
			sans << comments[i]
		}
	}
	return prepare_markdown(merge_comment_lines(sans))
}

fn node_examples(comments []VdocComment) []string {
	mut out := []string{}
	for i := 0; i < comments.len; i++ {
		c := comments[i]
		if c.is_example() {
			out << c.text.all_after(example_prefix)
		} else if c.is_multi_line_example() {
			i++
			if i + 2 < comments.len && comments[i].has_triple_backtick() {
				i++
				mut ex := ''
				for i < comments.len && !comments[i].has_triple_backtick() {
					if ex.len > 0 {
						ex += '\n'
					}
					s := comments[i].text
					if s.len > 2 {
						ex += s[2..]
					}
					i++
				}
				out << ex
			}
		}
	}
	return out
}

fn merge_comment_lines(comments []VdocComment) string {
	mut comment := ''
	mut next_on_newline := true
	mut is_codeblock := false
	mut trimmed_indent := ''
	for cmt in comments.map(it.text) {
		line_loop: for line in cmt.split_into_lines() {
			l_normalized := line.trim_left('\x01')
			l := l_normalized.trim_space()
			last_ends_with_lb := comment.ends_with('\n')
			if l == '' {
				comment += if last_ends_with_lb { '\n' } else { '\n\n' }
				next_on_newline = true
				continue
			}
			has_codeblock_quote := l.starts_with('```')
			if is_codeblock {
				comment += l_normalized.trim_string_left(trimmed_indent) + '\n'
				if has_codeblock_quote {
					is_codeblock = false
				}
				continue
			}
			if has_codeblock_quote {
				if !last_ends_with_lb {
					comment += '\n'
				}
				comment += l + '\n'
				is_codeblock = true
				trimmed_indent = l_normalized.all_before(l)
				next_on_newline = true
				continue
			}
			if l.starts_with('>') {
				if !last_ends_with_lb {
					comment += '\n'
				}
				comment += l + '\n'
				next_on_newline = true
				continue
			}
			is_list := l.len > 1 && ((l[1] == ` ` && l[0] in [`-`, `*`, `+`])
				|| (l.len > 2 && l[2] == ` ` && l[1] == `.` && l[0].is_digit()))
			line_before_spaces := l.before(' ')
			if is_list || (l.starts_with('|') && l.ends_with('|'))
				|| (l.starts_with('#') && line_before_spaces.count('#') == line_before_spaces.len) {
				if comment != '' && !last_ends_with_lb {
					comment += '\n'
				}
				comment += l + '\n'
				next_on_newline = true
				continue
			}
			lower := l.to_lower_ascii()
			mut highlighted := false
			for key in highlight_keys {
				if lower.starts_with(key) {
					comment += '\n\n${key.title()}${l[key.len..]}'
					highlighted = true
					break
				}
			}
			if highlighted {
				continue
			}
			line_no_spaces := l.replace(' ', '')
			for ch in horizontal_rule_chars {
				if line_no_spaces.starts_with(ch.repeat(3))
					&& line_no_spaces.count(ch) == line_no_spaces.len {
					comment += '\n' + l + '\n'
					next_on_newline = true
					continue line_loop
				}
			}
			if !next_on_newline {
				comment += ' '
			}
			comment += l
			next_on_newline = false
		}
	}
	return comment
}

// prepare_markdown junta linhas que continuam o paragrafo anterior e poe quebra
// forcada nas citacoes de varias linhas (html.v: prepare_markdown_for_html).
fn prepare_markdown(text string) string {
	if !text.contains('\n') {
		return text
	}
	lines := text.split_into_lines()
	mut prepared := []string{cap: lines.len}
	mut is_codeblock := false
	mut prev_line := ''
	for i, line in lines {
		trimmed := line.trim_space()
		if trimmed.starts_with('```') {
			prepared << line
			is_codeblock = !is_codeblock
			prev_line = line
			continue
		}
		if is_codeblock {
			prepared << line
			prev_line = line
			continue
		}
		if line_continues_previous_block(prev_line, line) && prepared.len > 0 {
			prepared[prepared.len - 1] += ' ' + trimmed
			prev_line = line
			continue
		}
		next_line := if i + 1 < lines.len { lines[i + 1] } else { '' }
		if blockquote_line_needs_hard_break(line, next_line) {
			prepared << line + '  '
		} else {
			prepared << line
		}
		prev_line = line
	}
	return prepared.join('\n')
}

fn line_continues_previous_block(prev_line string, line string) bool {
	prev_trimmed := prev_line.trim_space()
	trimmed := line.trim_space()
	if prev_trimmed == '' || trimmed == '' {
		return false
	}
	if prev_trimmed.starts_with('>') || trimmed.starts_with('>') {
		return false
	}
	if prev_trimmed.starts_with('```') || trimmed.starts_with('```') {
		return false
	}
	if markdown_line_starts_new_block(line) {
		return false
	}
	if prev_trimmed.starts_with('#') || prev_trimmed.starts_with('|')
		|| markdown_line_is_horizontal_rule(prev_trimmed) {
		return false
	}
	return true
}

fn markdown_line_starts_new_block(line string) bool {
	trimmed := line.trim_space()
	if trimmed == '' {
		return false
	}
	if trimmed.starts_with('#') || trimmed.starts_with('>') || trimmed.starts_with('|')
		|| trimmed.starts_with('```') || markdown_line_is_horizontal_rule(trimmed) {
		return true
	}
	if markdown_indent_width(line) >= 4 {
		return true
	}
	return markdown_line_is_list_item(trimmed)
}

fn markdown_line_is_list_item(line string) bool {
	if line.len > 1 && line[1] == ` ` && line[0] in [`-`, `*`, `+`] {
		return true
	}
	return line.len > 2 && line[2] == ` ` && line[1] == `.` && line[0].is_digit()
}

fn markdown_line_is_horizontal_rule(line string) bool {
	line_no_spaces := line.replace(' ', '')
	if line_no_spaces.len < 3 {
		return false
	}
	for ch in horizontal_rule_chars {
		if line_no_spaces.starts_with(ch.repeat(3))
			&& line_no_spaces.count(ch) == line_no_spaces.len {
			return true
		}
	}
	return false
}

fn markdown_indent_width(line string) int {
	mut width := 0
	for ch in line {
		if ch == ` ` {
			width++
		} else if ch == `\t` {
			width += 4
		} else {
			break
		}
	}
	return width
}

fn blockquote_line_needs_hard_break(line string, next_line string) bool {
	if line.ends_with('  ') {
		return false
	}
	payload := blockquote_payload(line) or { return false }
	if payload == '' {
		return false
	}
	next_payload := blockquote_payload(next_line) or { return false }
	if next_payload == '' {
		return false
	}
	return !blockquote_payload_starts_new_block(next_payload)
}

fn blockquote_payload(line string) ?string {
	trimmed := line.trim_space()
	if !trimmed.starts_with('>') {
		return none
	}
	return trimmed[1..].trim_space()
}

fn blockquote_payload_starts_new_block(payload string) bool {
	if payload == '' || payload.starts_with('```') || payload.starts_with('>')
		|| payload.starts_with('|') {
		return true
	}
	if markdown_line_is_list_item(payload) {
		return true
	}
	if !payload.starts_with('#') {
		return false
	}
	line_before_spaces := payload.before(' ')
	return line_before_spaces.count('#') == line_before_spaces.len
}
