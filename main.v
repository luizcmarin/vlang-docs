module main

// Gerador do portal de documentacao do V.
//
// Entrada : nav.toml + i18n/<lingua>.toml + content/<lingua>/<secao>/<pagina>.md
//           (ver tools/sync.v, que mantem content/en/ a partir do docs.md do V)
// Saida   : output/ (HTML estatico), deterministico: mesma entrada + mesmos
//           argumentos produzem exatamente os mesmos bytes.
//
//   v run . [--content content] [--nav nav.toml] [--i18n i18n] [--out output]
//           [--vroot ../vlang] [--commit <hash>] [--commit-time <unix>]
//           [--vversion <x.y.z>] [--site-root /vlang-docs/]
//           [--api-json <pasta>] [--api-areas api.toml] [--no-api]
//
// --commit, --commit-time e --vversion identificam a versao do V documentada.
// Se omitidos, sao lidos de <vroot> (git HEAD e vlib/v/util/version/version.v).
// --site-root e o caminho do site no servidor (so o 404.html usa; o resto e relativo).
// A API (<lingua>/api/) vem do JSON do `v doc` da vlib de <vroot>: com --api-json,
// le a pasta dada; senao gera uma vez por commit em .cache/api/ (ver api.v).
// --no-api pula a API (build mais rapido ao mexer so no guia).
// O gerador nao acessa a rede.
import os
import flag
import time

const template_path = 'templates'

struct Args {
	content     string = 'content'
	nav         string = 'nav.toml'
	i18n        string = 'i18n'
	out         string = 'output'
	vroot       string = '../vlang'
	commit      string
	commit_time i64
	vversion    string
	site_root   string = '/'
	api_json    string
	api_areas   string = 'api.toml'
	no_api      bool
}

fn main() {
	args_, _ := flag.to_struct[Args](os.args, skip: 1) or {
		eprintln('erro: ${err}')
		exit(2)
	}
	os.chdir(os.dir(@FILE))!
	mut args := args_
	if args.commit == '' {
		args = Args{
			...args
			commit: git_out(args.vroot, ['rev-parse', 'HEAD'])
		}
	}
	if args.commit_time == 0 {
		args = Args{
			...args
			commit_time: git_out(args.vroot, ['log', '-1', '--format=%ct', 'HEAD']).i64()
		}
	}
	if args.vversion == '' {
		args = Args{
			...args
			vversion: read_v_version(args.vroot)
		}
	}
	site_root := if args.site_root.ends_with('/') { args.site_root } else { args.site_root + '/' }

	sections := load_nav(args.nav)!
	ui := load_ui(args.i18n, all_langs)!
	en := load_en(args.content, sections)!
	api := if args.no_api {
		ApiData{}
	} else {
		load_api(api_json_dir(args.api_json, args.vroot, args.commit)!, args.vroot, args.api_areas)!
	}

	clean_output_directory(args.out)!
	create_output_directory(args.out)!

	site := Site{
		sections:    sections
		ui:          ui
		commit:      args.commit
		vversion:    args.vversion
		update_time: time.unix(args.commit_time)
		site_root:   site_root
		api:         api
	}
	for lang in all_langs {
		pages := if lang.code == 'en' {
			en
		} else {
			load_translated(args.content, lang.code, en)!
		}
		os.mkdir_all(os.join_path(args.out, lang.code))!
		for sec in sections {
			os.mkdir_all(os.join_path(args.out, lang.code, sec.id))!
		}
		if api.enabled() {
			os.mkdir_all(os.join_path(args.out, lang.code, 'api'))!
		}
		site.build_lang(lang, pages, args.out)!
		translated := pages.filter(!it.fallback).len
		eprintln('> ${lang.code}: ${pages.len} paginas (${translated} no idioma, ${pages.len - translated} em fallback EN, ${pages.filter(it.stale).len} desatualizadas)')
	}
	copy_assets_to_output(args.out)!
	write_output_file(args.out, 'index.html', root_index())!
	write_output_file(args.out, '404.html', site.render_404())!
	write_output_file(args.out, '.nojekyll', '')!
}

fn git_out(vroot string, git_args []string) string {
	mut cmd := ['git', '-C', vroot]
	cmd << git_args
	res := os.exec_or_exit(cmd)
	return res.output.trim_space()
}

// read_v_version le `pub const v_version = '0.5.2'` do fonte do V (sem executar nada).
fn read_v_version(vroot string) string {
	path := os.join_path(vroot, 'vlib', 'v', 'util', 'version', 'version.v')
	text := os.read_file(path) or { return '' }
	for line in text.split_into_lines() {
		if line.contains('v_version') && line.contains('=') && line.contains("'") {
			return line.all_after("'").all_before("'")
		}
	}
	return ''
}
