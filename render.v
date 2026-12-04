module main

// Renderizacao: transforma []Page em HTML usando templates/*.html.
//
// Todas as paginas de conteudo ficam em <lingua>/<area>/<pagina>.html (profundidade
// fixa 2), entao os links relativos sao constantes:
//   outra pagina da mesma lingua : ../<area>/<pagina>.html
//   inicio da lingua             : ../index.html
//   a mesma pagina em outra lingua: ../../<lingua>/<area>/<pagina>.html
//   raiz do site (assets)        : ../../
// A home da lingua (<lingua>/index.html) tem profundidade 1; as variaveis `root`
// e `up` carregam os prefixos certos para cada tipo de pagina.
import time
import markdown
import mdutil

const edit_base_url = 'https://github.com/luizcmarin/vlang-docs/edit/main/content'
const repo_url = 'https://github.com/luizcmarin/vlang-docs/tree/main'
// modulos mostrados no cartao "API" da home
const home_api_modules = ['builtin', 'os', 'strings', 'time', 'json2', 'net.http']

// Links usados pelos templates (textos ja escapados).
struct NavLink {
	title  string
	url    string
	active bool
	en     bool // pagina ainda sem traducao (so no PT)
	count  int
	unit   string    // o que `count` conta (home: "paginas", "modulos")
	items  []NavLink // paginas da secao (usado na home)
	subs   []NavLink // subtopicos (titulos nivel 2) da pagina, na barra lateral
}

fn (n NavLink) has_url() bool {
	return n.url.len > 0
}

fn (n NavLink) current() string {
	return if n.active { ' aria-current="page"' } else { '' }
}

// badge marca, no PT, as paginas que ainda estao em ingles.
fn (n NavLink) badge(ui UI) string {
	return if n.en {
		' <span class="badge-en" title="${esc(ui.untranslated_badge)}">${esc(ui.search_en_only)}</span>'
	} else {
		''
	}
}

struct TocItem {
	level int
	id    string
	title string
}

struct LangLink {
	code    string
	short   string
	name    string
	url     string
	current bool
}

fn (l LangLink) current() string {
	return if l.current { ' aria-current="true"' } else { '' }
}

struct Site {
	sections    []Section
	ui          map[string]UI
	commit      string
	vversion    string
	update_time time.Time
	site_root   string
	api         ApiData
}

fn (s Site) alert_labels(ui UI) map[string]string {
	return {
		'NOTE':      ui.alert_note
		'TIP':       ui.alert_tip
		'IMPORTANT': ui.alert_important
		'WARNING':   ui.alert_warning
		'CAUTION':   ui.alert_caution
	}
}

fn esc(s string) string {
	return s.replace('&', '&amp;').replace('<', '&lt;').replace('>', '&gt;').replace('"', '&quot;')
}

// ui_json: textos que o JavaScript precisa (busca, botoes de codigo).
fn (ui UI) js() string {
	pairs := {
		'search_no_results': ui.search_no_results
		'search_loading':    ui.search_loading
		'search_hint':       ui.search_hint
		'search_en_only':    ui.search_en_only
		'code_try':          ui.code_try
		'code_try_title':    ui.code_try_title
		'code_copy_title':   ui.code_copy_title
		'code_copied':       ui.code_copied
		'close':             ui.close
	}
	mut parts := []string{}
	for k, v in pairs {
		parts << '${json_str(k)}:${json_str(v)}'
	}
	parts.sort()
	return '{' + parts.join(',') + '}'
}

fn (s Site) section_title(sec Section, lang Lang) string {
	return sec.titles[lang.code] or { sec.titles['en'] }
}

// section_links lista as secoes (abas do cabecalho); `prefix` leva a pasta da lingua.
fn (s Site) section_links(pages []Page, lang Lang, active_area string, prefix string) []NavLink {
	mut links := []NavLink{}
	for sec in s.sections {
		first := pages.filter(it.area == sec.id)
		if first.len == 0 {
			continue
		}
		links << NavLink{
			title:  esc(s.section_title(sec, lang))
			url:    prefix + first[0].url()
			active: sec.id == active_area
			count:  first.len
		}
	}
	if s.api.enabled() {
		links << NavLink{
			title:  esc(s.ui[lang.code].api_title)
			url:    prefix + 'api/index.html'
			active: active_area == 'api'
			count:  s.api.modules.len
		}
	}
	return links
}

fn (s Site) lang_links(lang Lang, tail string) []LangLink {
	mut links := []LangLink{}
	for l in all_langs {
		links << LangLink{
			code:    l.code
			short:   l.short
			name:    l.name
			url:     '${tail}${l.code}/'
			current: l.code == lang.code
		}
	}
	return links
}

fn (s Site) build_lang(lang Lang, pages []Page, out string) ! {
	ui := s.ui[lang.code]
	ui_json_text := ui.js()
	mut known := map[string]string{} // "area/pagina.md" -> "area/pagina.html"
	for p in pages {
		known[p.rel] = p.url()
	}
	for index, page in pages {
		prev := if index > 0 { pages[index - 1] } else { Page{} }
		next := if index + 1 < pages.len { pages[index + 1] } else { Page{} }
		html := s.render_page(lang, ui, ui_json_text, pages, page, prev, next, known)
		write_output_file(out, '${lang.code}/${page.url()}', html)!
	}
	write_output_file(out, '${lang.code}/index.html', s.render_home(lang, ui, ui_json_text, pages))!
	mut extra := []SearchEntry{}
	if s.api.enabled() {
		extra = s.build_api(lang, ui, ui_json_text, pages, out)!
	}
	write_output_file(out, '${lang.code}/search-index.json', build_search_index(pages, lang, extra))!
}

fn (s Site) render_page(lang Lang, ui UI, ui_json_text string, pages []Page, page Page, prev_page Page, next_page Page, known map[string]string) string {
	root := '../../'
	up := '../'
	title := esc(page.title)
	sec := s.sections.filter(it.id == page.area)[0]
	section_title := esc(s.section_title(sec, lang))

	sections := s.section_links(pages, lang, page.area, up)
	mut tree := []NavLink{}
	for p in pages {
		if p.area == page.area {
			tree << NavLink{
				title:  esc(p.title)
				url:    '${p.slug}.html'
				active: p.slug == page.slug
				en:     p.fallback && lang.code != 'en'
				subs:   p.headings.filter(it.level == 2).map(NavLink{
					title: esc(mdutil.plain_title(it.text))
					url:   '${p.slug}.html#${it.id}'
				})
			}
		}
	}
	mut toc := []TocItem{}
	for h in page.headings {
		if h.level == 2 || h.level == 3 {
			toc << TocItem{
				level: h.level
				id:    h.id
				title: esc(mdutil.plain_title(h.text))
			}
		}
	}
	prev := NavLink{
		title: esc(prev_page.title)
		url:   if prev_page.slug == '' { '' } else { '${up}${prev_page.url()}' }
	}
	next := NavLink{
		title: esc(next_page.title)
		url:   if next_page.slug == '' { '' } else { '${up}${next_page.url()}' }
	}
	langs := s.lang_links(lang, root).map(LangLink{
		...it
		url: '${root}${it.code}/${page.url()}'
	})
	section_url := sections.filter(it.active)[0].url

	mut notice := ''
	if page.fallback && lang.code != 'en' {
		notice = '<div class="notice notice-untranslated" role="note"><p>${esc(ui.notice_untranslated)}</p></div>'
	} else if page.stale {
		notice = '<div class="notice notice-stale" role="note"><p>${esc(ui.notice_stale)} <a href="${root}en/${page.url()}" hreflang="en">${esc(ui.notice_original)}</a></p></div>'
	}

	mut transformer := HTMLTransformer{
		content:    markdown.to_html(mdutil.strip_explicit_ids(page.body))
		headings:   page.headings
		area:       page.area
		known:      known
		slug:       page.slug
		alerts:     s.alert_labels(ui)
		api_links:  s.api.links
		api_prefix: '../api/'
	}
	content := transformer.process()
	edit_url := '${edit_base_url}/${page.src_lang}/${page.rel}'
	edit_label := ui.edit_on_github
	commit_full := s.commit
	commit_short := s.commit#[..7]
	vversion := s.vversion
	update_date := s.update_time.ymmdd()
	return $tmpl('templates/page.html')
}

fn (s Site) render_home(lang Lang, ui UI, ui_json_text string, pages []Page) string {
	root := '../'
	up := ''
	title := esc(ui.home_title)
	sections := s.section_links(pages, lang, '', up)
	mut cards := []NavLink{}
	for sec in s.sections {
		list := pages.filter(it.area == sec.id)
		if list.len == 0 {
			continue
		}
		mut items := []NavLink{}
		for p in list#[..6] {
			items << NavLink{
				title: esc(p.title)
				url:   p.url()
				en:    p.fallback && lang.code != 'en'
			}
		}
		cards << NavLink{
			title: esc(s.section_title(sec, lang))
			url:   list[0].url()
			count: list.len
			unit:  esc(ui.home_pages)
			items: items
		}
	}
	if s.api.enabled() {
		mut items := []NavLink{}
		for name in home_api_modules {
			if s.api.modules.any(it.name == name) {
				items << NavLink{
					title: esc(name)
					url:   'api/${name}.html'
				}
			}
		}
		cards << NavLink{
			title: esc(ui.api_title)
			url:   'api/index.html'
			count: s.api.modules.len
			unit:  esc(ui.api_modules)
			items: items
		}
	}
	langs := s.lang_links(lang, root)
	commit_full := s.commit
	commit_short := s.commit#[..7]
	vversion := s.vversion
	update_date := s.update_time.ymmdd()
	return $tmpl('templates/home.html')
}

// render_404 e bilingue e nao depende de JavaScript: o servidor pode entregar
// a pagina em qualquer profundidade, por isso usa caminhos absolutos (site_root).
fn (s Site) render_404() string {
	root := s.site_root
	en := s.ui['en']
	pt := s.ui['pt-br']
	return $tmpl('templates/404.html')
}

// root_index decide a lingua da primeira visita (escolha salva ou idioma do
// navegador) e leva para <lingua>/. Sem JavaScript, mostra os dois links.
fn root_index() string {
	return '<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>V Docs</title>
<link rel="icon" href="assets/images/brand/favicon.ico">
<link rel="stylesheet" href="assets/styles/vdocs.css">
<script>
(function () {
  var saved = null;
  try { saved = localStorage.getItem("lang"); } catch (e) {}
  var lang = saved;
  if (lang !== "en" && lang !== "pt-br") {
    var prefs = navigator.languages || [navigator.language || "en"];
    lang = "en";
    for (var i = 0; i < prefs.length; i++) {
      if (/^pt/i.test(prefs[i])) { lang = "pt-br"; break; }
      if (/^en/i.test(prefs[i])) { break; }
    }
  }
  location.replace(lang + "/");
})();
</script>
</head>
<body class="root-pick">
<main class="root-pick-box">
<img src="assets/images/brand/v-logo.svg" alt="" width="64" height="64">
<h1>V Docs</h1>
<p><a href="en/">English</a> &middot; <a href="pt-br/">Português (Brasil)</a></p>
</main>
</body>
</html>
'
}
