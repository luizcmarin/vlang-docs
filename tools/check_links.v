// tools/check_links.v: confere os links internos do site gerado.
//
//   v run tools/check_links.v [output]
//
// Para cada `href="..."` e `src="..."` relativo em todo .html de output/ (inclusive
// subpastas), resolve o caminho a partir da pasta do arquivo e exige que o destino
// exista; se o link tem `#ancora`, exige que o id exista na pagina de destino.
// Links absolutos (http, mailto, "/...") nao sao conferidos. Falha (exit 1) se algum quebrar.
module main

import os

fn main() {
	dir := os.real_path(if os.args.len > 1 { os.args[1] } else { 'output' })
	mut files := os.walk_ext(dir, '.html').map(it.replace('\\', '/'))
	files.sort()
	base := dir.replace('\\', '/')

	mut ids := map[string]map[string]bool{}
	for f in files {
		txt := os.read_file(f) or { continue }
		mut set := map[string]bool{}
		for part in txt.split(' id="')#[1..] {
			set[part.all_before('"')] = true
		}
		ids[f] = set.move()
	}

	mut total := 0
	mut bad := 0
	for f in files {
		txt := os.read_file(f) or { continue }
		from_dir := os.dir(f)
		for attr in ['href="', 'src="'] {
			for part in txt.split(attr)#[1..] {
				link := part.all_before('"')
				if link == '' || link.starts_with('http') || link.starts_with('mailto:')
					|| link.starts_with('/') || link.starts_with('data:') {
					continue
				}
				path, id := if link.starts_with('#') {
					'', link[1..]
				} else {
					link.all_before('#'), link.all_after('#')
				}
				target := if path == '' {
					f
				} else {
					norm_path('${from_dir}/${path.all_before('?')}')
				}
				total++
				if !target.starts_with(base) {
					eprintln('link sai do site: ${link}  (em ${f.trim_string_left(base)})')
					bad++
					continue
				}
				if target.ends_with('/') {
					// "pasta/": o servidor entrega o index.html dela
					t := target + 'index.html'
					if t !in ids {
						eprintln('pagina ausente: ${link}  (em ${f.trim_string_left(base)})')
						bad++
					}
					continue
				}
				if target.ends_with('.html') {
					if target !in ids {
						eprintln('pagina ausente: ${link}  (em ${f.trim_string_left(base)})')
						bad++
					} else if link.contains('#') && id != '' && id !in ids[target] {
						eprintln('ancora ausente: ${link}  (em ${f.trim_string_left(base)})')
						bad++
					}
				} else if !os.exists(target) {
					eprintln('arquivo ausente: ${link}  (em ${f.trim_string_left(base)})')
					bad++
				}
			}
		}
	}
	println('paginas: ${files.len}, links internos verificados: ${total}, quebrados: ${bad}')
	if bad > 0 {
		exit(1)
	}
}

// norm_path resolve "." e ".." de um caminho com barras normais.
fn norm_path(p string) string {
	mut out := []string{}
	for seg in p.split('/') {
		match seg {
			'.' {}
			'..' {
				if out.len > 0 {
					out.delete_last()
				}
			}
			else {
				out << seg
			}
		}
	}
	return out.join('/')
}
