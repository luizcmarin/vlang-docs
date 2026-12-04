module main

// Indice de busca: um arquivo JSON por lingua (output/<lingua>/search-index.json),
// carregado pelo navegador so na primeira busca. Uma entrada por secao
// (titulos nivel 1 a 3), com o texto da secao sem a sintaxe do Markdown.
//
// Formato: [{"t":"titulo da secao","p":"titulo da pagina","u":"area/pagina.html#id","x":"texto","e":0|1}]
//   u: relativo a pasta da lingua; e=1: texto em ingles (pagina nao traduzida).
import mdutil

const search_max_text = 6000

struct SearchEntry {
	title string
	page  string
	url   string
	text  string
	en    bool
}

fn build_search_index(pages []Page, lang Lang, extra []SearchEntry) string {
	mut entries := []SearchEntry{}
	for p in pages {
		lines := p.body.split('\n')
		// secoes: do inicio ao proximo titulo de nivel <= 3
		mut starts := []mdutil.Heading{}
		for h in p.headings {
			if h.level <= 3 {
				starts << h
			}
		}
		if starts.len == 0 || starts[0].line > 0 {
			starts.prepend(mdutil.Heading{
				level: 1
				text:  p.title
				line:  -1
				id:    ''
			})
		}
		for i, h in starts {
			from := if h.line < 0 { 0 } else { h.line + 1 }
			to := if i + 1 < starts.len { starts[i + 1].line } else { lines.len }
			if from > to {
				continue
			}
			text := plain_text(lines[from..to])
			frag := if h.id == '' { '' } else { '#${h.id}' }
			entries << SearchEntry{
				title: if h.line < 0 { p.title } else { mdutil.plain_title(h.text) }
				page:  p.title
				url:   p.url() + frag
				text:  text
				en:    p.fallback && lang.code != 'en'
			}
		}
	}
	entries << extra
	mut sb := []string{cap: entries.len}
	for e in entries {
		sb << '{"t":${json_str(e.title)},"p":${json_str(e.page)},"u":${json_str(e.url)},"x":${json_str(e.text)},"e":${if e.en {
			1
		} else {
			0
		}}}'
	}
	return '[\n' + sb.join(',\n') + '\n]\n'
}

// plain_text tira a sintaxe do Markdown: mantem o texto e o codigo, descarta
// cercas, marcas de enfase, tags HTML e a parte `(url)` dos links.
fn plain_text(lines []string) string {
	mut fence := mdutil.FenceState{}
	mut out := []string{}
	for line in lines {
		was_inside := fence.inside()
		in_code := fence.feed(line)
		if in_code {
			if was_inside && fence.inside() {
				out << line.trim_space()
			}
			continue
		}
		mut t := line.trim_space().trim_left('>').trim_left('#').trim_space()
		t = strip_inline(t)
		if t != '' {
			out << t
		}
	}
	mut text := out.join(' ')
	for text.contains('  ') {
		text = text.replace('  ', ' ')
	}
	if text.len > search_max_text {
		text = text[..search_max_text]
		// nao corta no meio de um caractere UTF-8
		for text.len > 0 && (text[text.len - 1] & 0xC0) == 0x80 {
			text = text[..text.len - 1]
		}
	}
	return text
}

fn strip_inline(s string) string {
	mut out := ''
	mut i := 0
	mut in_code := false
	for i < s.len {
		c := s[i]
		if c == `\`` {
			in_code = !in_code
			i++
			continue
		}
		if in_code {
			// dentro de `codigo` tudo e texto (ex.: `new_lru[K, V]()`)
			out += c.ascii_str()
			i++
			continue
		}
		if c == `<` {
			// tag HTML
			if end := s.index_after('>', i) {
				i = end + 1
				continue
			}
		}
		if c == `]` && i + 1 < s.len && s[i + 1] == `(` {
			// [texto](url): descarta o (url)
			if end := s.index_after(')', i) {
				i = end + 1
				continue
			}
		}
		if c == `\`` || c == `[` || c == `]` || c == `*` {
			i++
			continue
		}
		out += c.ascii_str()
		i++
	}
	return out
}

// json_str escapa uma string para JSON (UTF-8 passa direto).
fn json_str(s string) string {
	mut sb := []u8{cap: s.len + 2}
	sb << `"`
	for c in s.bytes() {
		match c {
			`"` {
				sb << `\\`
				sb << `"`
			}
			`\\` {
				sb << `\\`
				sb << `\\`
			}
			`\n` {
				sb << `\\`
				sb << `n`
			}
			`\r` {
				sb << `\\`
				sb << `r`
			}
			`\t` {
				sb << `\\`
				sb << `t`
			}
			else {
				if c < 0x20 {
					sb << `\\`
					sb << `u`
					sb << '00'.bytes()
					sb << '${c:02x}'.bytes()
				} else {
					sb << c
				}
			}
		}
	}
	sb << `"`
	return sb.bytestr()
}
