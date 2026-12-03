// Utilitarios de Markdown compartilhados entre o gerador (main.v) e a
// ferramenta de sincronizacao (tools/sync.v).
//
// Os dois precisam concordar, byte a byte, sobre dois assuntos:
//   1. onde ha um titulo (ignorando o que esta dentro de blocos de codigo);
//   2. qual e o id (ancora) de cada titulo.
// Por isso a logica vive num lugar so.
module mdutil

import encoding.utf8

// Heading e um titulo ATX (`# ...` ate `###### ...`) fora de blocos de codigo.
pub struct Heading {
pub:
	level    int
	text     string // texto bruto do titulo, sem os `#` e sem o sufixo `{#id}`
	line     int    // indice (base 0) da linha dentro do texto analisado
	explicit string // id escrito pelo autor com `{#id}` (vazio se nao houver)
pub mut:
	id string // ancora, no estilo do GitHub, unica dentro do texto analisado
}

// split_explicit_id separa o sufixo `{#id}` de um titulo: "Ola, Mundo {#hello-world}"
// vira ("Ola, Mundo", "hello-world"). Serve para uma traducao manter a mesma ancora do
// original (os links entre paginas apontam para o id em ingles).
pub fn split_explicit_id(text string) (string, string) {
	t := text.trim_space()
	if !t.ends_with('}') {
		return t, ''
	}
	open := t.last_index(' {#') or { return t, '' }
	id := t[open + 3..t.len - 1]
	if id == '' || id.contains(' ') || id.contains('}') {
		return t, ''
	}
	return t[..open].trim_space(), id
}

// strip_explicit_ids remove os sufixos `{#id}` dos titulos (fora de blocos de codigo),
// para o Markdown ser renderizado sem eles.
pub fn strip_explicit_ids(md string) string {
	mut fence := FenceState{}
	mut lines := []string{}
	for line in md.split('\n') {
		if fence.feed(line) {
			lines << line
			continue
		}
		level, text := parse_heading(line) or {
			lines << line
			continue
		}
		clean, id := split_explicit_id(text)
		if id == '' {
			lines << line
		} else {
			lines << '${'#'.repeat(level)} ${clean}'
		}
	}
	return lines.join('\n')
}

// FenceState acompanha se estamos dentro de um bloco de codigo cercado.
// Uma cerca de abertura com N crases so fecha com uma linha de >= N crases.
pub struct FenceState {
mut:
	marker u8
	len    int
}

// inside diz se ja abrimos uma cerca que ainda nao foi fechada.
pub fn (f FenceState) inside() bool {
	return f.len > 0
}

// feed processa uma linha e devolve true se ela pertence a um bloco de codigo
// (inclusive as proprias linhas de cerca).
pub fn (mut f FenceState) feed(line string) bool {
	t := line.trim_left(' \t')
	if t.len >= 3 && (t[0] == `\`` || t[0] == `~`) {
		mut n := 0
		for n < t.len && t[n] == t[0] {
			n++
		}
		if n >= 3 {
			if f.len == 0 {
				// abertura (a linha de info, ex. "v failcompile", e permitida)
				// crases na linha de info invalidam a cerca com crases
				if t[0] == `\`` && t[n..].contains('\`') {
					return false
				}
				f.marker = t[0]
				f.len = n
				return true
			} else if t[0] == f.marker && n >= f.len && t[n..].trim_space() == '' {
				f.len = 0
				f.marker = 0
				return true
			}
		}
	}
	return f.len > 0
}

// parse_heading reconhece `## Titulo` (ate 3 espacos de recuo).
pub fn parse_heading(line string) ?(int, string) {
	mut i := 0
	for i < line.len && i < 3 && line[i] == ` ` {
		i++
	}
	mut level := 0
	for i + level < line.len && line[i + level] == `#` {
		level++
	}
	if level == 0 || level > 6 {
		return none
	}
	rest := line[i + level..]
	if rest.len == 0 {
		return level, ''
	}
	if rest[0] != ` ` && rest[0] != `\t` {
		return none
	}
	mut text := rest.trim_space()
	// remove a sequencia de fechamento opcional ("## titulo ##")
	if text.ends_with('#') {
		stripped := text.trim_right('#')
		if stripped == '' || stripped.ends_with(' ') {
			text = stripped.trim_space()
		}
	}
	return level, text
}

// scan_headings lista os titulos de um texto Markdown, ja com ids unicos.
pub fn scan_headings(md string) []Heading {
	mut result := []Heading{}
	mut fence := FenceState{}
	for idx, line in md.split('\n') {
		if fence.feed(line) {
			continue
		}
		level, raw := parse_heading(line) or { continue }
		text, explicit := split_explicit_id(raw)
		result << Heading{
			level:    level
			text:     text
			line:     idx
			explicit: explicit
		}
	}
	assign_ids(mut result)
	return result
}

// assign_ids calcula os ids no estilo do GitHub: repetidos ganham -1, -2, ...
pub fn assign_ids(mut headings []Heading) {
	mut seen := map[string]int{}
	// ids explicitos tem prioridade: reservam o nome antes dos calculados
	for h in headings {
		if h.explicit != '' {
			seen[h.explicit] = 1
		}
	}
	for mut h in headings {
		if h.explicit != '' {
			h.id = h.explicit
			continue
		}
		base := gh_slug(h.text)
		n := seen[base]
		seen[base] = n + 1
		h.id = if n == 0 { base } else { '${base}-${n}' }
	}
}

// gh_slug reproduz o algoritmo de ancoras do GitHub: minusculas, remove
// pontuacao (mantem letras, digitos, `-` e `_`), espacos viram `-`.
// Links `[texto](url)` contam so pelo texto.
pub fn gh_slug(text string) string {
	t := strip_links(text).to_lower()
	mut out := []rune{}
	for r in t.runes() {
		if r == ` ` {
			out << `-`
		} else if r == `-` || r == `_` || utf8.is_letter(r) || utf8.is_number(r) {
			out << r
		}
	}
	return out.string()
}

fn strip_links(text string) string {
	mut out := ''
	mut rest := text
	for {
		open := rest.index('[') or { break }
		mid := rest.index_after('](', open) or { break }
		close := rest.index_after(')', mid) or { break }
		out += rest[..open] + rest[open + 1..mid]
		rest = rest[close + 1..]
	}
	return out + rest
}

// plain_title tira a formatacao inline simples de um titulo, para uso como
// texto puro (menus, <title>).
pub fn plain_title(text string) string {
	return strip_links(text).replace('`', '').replace('**', '').replace('*', '')
}

// slugify gera nomes de arquivo ASCII seguros a partir de um titulo.
pub fn slugify(title string) string {
	mut out := ''
	mut pending_dash := false
	for c in plain_title(title).to_lower().bytes() {
		if (c >= `a` && c <= `z`) || (c >= `0` && c <= `9`) {
			if pending_dash && out != '' {
				out += '-'
			}
			pending_dash = false
			out += c.ascii_str()
		} else {
			pending_dash = true
		}
	}
	return out
}

// promote_headings sobe todos os titulos um nivel (`##` vira `#`), ignorando
// blocos de codigo. Titulos de nivel 1 nao mudam.
pub fn promote_headings(md string) string {
	mut fence := FenceState{}
	mut lines := []string{}
	for line in md.split('\n') {
		if fence.feed(line) {
			lines << line
			continue
		}
		level, _ := parse_heading(line) or {
			lines << line
			continue
		}
		if level > 1 {
			// remove um `#` (ha no maximo 3 espacos antes do primeiro)
			pos := line.index('#') or { 0 }
			lines << line[..pos] + line[pos + 1..]
		} else {
			lines << line
		}
	}
	return lines.join('\n')
}

// demote_headings e o inverso de promote_headings.
pub fn demote_headings(md string) string {
	mut fence := FenceState{}
	mut lines := []string{}
	for line in md.split('\n') {
		if fence.feed(line) {
			lines << line
			continue
		}
		_, _ := parse_heading(line) or {
			lines << line
			continue
		}
		pos := line.index('#') or { 0 }
		lines << line[..pos] + '#' + line[pos..]
	}
	return lines.join('\n')
}
