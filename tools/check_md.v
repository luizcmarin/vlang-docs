// tools/check_md.v: roda o `v check-md` sobre content/**.
//
//   v run tools/check_md.v [content] [-- opcoes do check-md]
//
// O `v check-md` compila e formata cada bloco ```v, limita o tamanho das linhas e confere
// os links `](#ancora)` da propria pagina. Ele nao entende o `{#id}` dos titulos (o id
// explicito que mantem a ancora do original numa traducao): acusaria os links para essas
// ancoras e as linhas de titulo que so passam de 100 bytes por causa do sufixo.
//
// Por isso o check-md roda sobre uma copia de content/ em que, fora dos blocos de codigo,
// cada titulo perde o `{#id}` e o id vira um `<a id="..."/>` no fim do arquivo (o check-md
// aceita esse alvo). O cabecalho `+++ ... +++` vira linhas em branco. O numero das linhas
// nao muda, e a copia mora numa pasta `content/`: os erros apontam o arquivo e a linha
// certos.
//
// As paginas EN importadas do docs.md (`source = "docs.md#..."`) rodam sem o limite de linha
// (`-skip-line-length-check`): o texto e o do upstream, que ja confere o docs.md, e so
// cresceu porque o tools/sync.v trocou `](#ancora)` por `](pagina.md#ancora)`. Exemplos,
// formatacao e ancoras valem para todas. Sai com 1 se alguma rodada do check-md falhar.
module main

import os
import mdutil

fn main() {
	mut src := 'content'
	mut extra := []string{}
	for i := 1; i < os.args.len; i++ {
		if os.args[i] == '--' {
			extra << os.args[i + 1..]
			break
		}
		src = os.args[i]
	}
	src_abs := os.real_path(src)
	if !os.is_dir(src_abs) {
		eprintln('nao achei a pasta ${src}')
		exit(2)
	}
	work := os.join_path(os.vtmp_dir(), 'portal_check_md_${os.getpid()}')
	defer {
		os.rmdir_all(work) or {}
	}
	mut count := map[string]int{} // grupo -> arquivos
	mut ids := 0
	for f in os.walk_ext(src_abs, '.md') {
		rel := f[src_abs.len + 1..]
		text := os.read_file(f) or {
			eprintln('nao consegui ler ${f}: ${err}')
			exit(2)
		}
		// so o EN e texto do upstream: a traducao tambem tem `source`, mas o texto e nosso
		from_upstream := f.replace('\\', '/').contains('/en/')
			&& text.contains('\nsource = "docs.md#')
		group := if from_upstream { 'upstream' } else { 'portal' }
		out, k := prepare(text)
		target := os.join_path(work, group, 'content', rel)
		os.mkdir_all(os.dir(target)) or { panic(err) }
		os.write_file(target, out) or { panic(err) }
		count[group]++
		ids += k
	}
	println('> check-md: ${count['portal']} paginas do portal e ${count['upstream']} importadas do docs.md, de ${src} (${ids} ids {#...} viraram <a id>)')
	os.flush()
	mut failed := false
	for group in ['portal', 'upstream'] {
		if count[group] == 0 {
			continue
		}
		os.chdir(os.join_path(work, group)) or { panic(err) }
		mut cmd := [@VEXE, 'check-md']
		if group == 'upstream' {
			cmd << '-skip-line-length-check'
		}
		cmd << extra
		cmd << 'content'
		println('> ${group}: ${cmd[1..].join(' ')}')
		os.flush()
		if os.system_args(cmd) != 0 {
			failed = true
		}
	}
	exit(if failed { 1 } else { 0 })
}

// prepare devolve o texto para o check-md e quantos `{#id}` foram trocados.
fn prepare(text string) (string, int) {
	mut lines := text.replace('\r\n', '\n').split('\n')
	mut start := 0
	if lines.len > 0 && lines[0] == '+++' {
		for i := 1; i < lines.len; i++ {
			if lines[i] == '+++' {
				for j in 0 .. i + 1 {
					lines[j] = ''
				}
				start = i + 1
				break
			}
		}
	}
	mut fence := mdutil.FenceState{}
	mut anchors := []string{}
	for i in start .. lines.len {
		line := lines[i]
		if fence.feed(line) {
			continue
		}
		level, htext := mdutil.parse_heading(line) or { continue }
		clean, id := mdutil.split_explicit_id(htext)
		if id != '' {
			lines[i] = '${'#'.repeat(level)} ${clean}'
			// titulo que ja da a mesma ancora dispensa o alvo (seria alvo duplicado)
			if ref_link(clean) != id {
				anchors << '<a id="${id}"/>'
			}
		}
	}
	if anchors.len == 0 {
		return lines.join('\n'), 0
	}
	// o arquivo termina fora de bloco de codigo; os alvos vao depois do ultimo texto
	for lines.len > 0 && lines.last() == '' {
		lines.delete_last()
	}
	lines << ''
	lines << anchors
	return lines.join('\n') + '\n', anchors.len
}

// ref_link e a ancora que o check-md calcula para um titulo (o `create_ref_link` de
// cmd/tools/vcheck-md.v): letras e digitos ASCII em minuscula, espaco e hifen viram
// hifen, `_` fica, acima de 127 fica, o resto sai.
fn ref_link(s string) string {
	mut out := []u8{}
	for c in s.trim_space() {
		match c {
			`a`...`z`, `0`...`9`, `_` { out << c }
			`A`...`Z` { out << c + 32 }
			` `, `-` { out << `-` }
			else {
				if c > 127 {
					out << c
				}
			}
		}
	}
	return out.bytestr()
}
