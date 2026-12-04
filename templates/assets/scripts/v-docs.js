/*
 * Comportamento do portal de documentacao do V.
 * Sem dependencias externas alem do CodeMirror 5 (servido pelo proprio site).
 * Os textos traduzidos vem de window.vdocsI18n (gerado pelo build, por lingua).
 */
(function () {
	"use strict";

	var I18N = window.vdocsI18n || {};
	var body = document.body;
	var html = document.documentElement;
	var UP = body.getAttribute("data-up") || "";
	var PLAYGROUND = "https://play.vlang.io/?base64=";

	function $(sel, root) { return (root || document).querySelector(sel); }
	function $all(sel, root) { return Array.prototype.slice.call((root || document).querySelectorAll(sel)); }
	function store(key, value) { try { localStorage.setItem(key, value); } catch (e) { /* modo privado */ } }
	function escapeHtml(s) {
		return s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;");
	}

	/* ------------------------------------------------------------- tema */
	var editors = [];

	function currentTheme() { return html.getAttribute("data-theme") === "light" ? "light" : "dark"; }

	function setTheme(theme) {
		html.setAttribute("data-theme", theme);
		editors.forEach(function (ed) { ed.setOption("theme", theme); });
		$all("pre.cm-static-pre").forEach(function (pre) {
			pre.classList.remove("cm-s-dark", "cm-s-light");
			pre.classList.add("cm-s-" + theme);
		});
	}

	function initTheme() {
		var btn = $(".theme-btn");
		if (btn) {
			btn.addEventListener("click", function () {
				var next = currentTheme() === "dark" ? "light" : "dark";
				store("theme", next);
				setTheme(next);
			});
		}
	}

	/* ----------------------------------------------------------- idioma */
	function initLang() {
		$all(".lang-switch a").forEach(function (a) {
			a.addEventListener("click", function () { store("lang", a.getAttribute("data-lang")); });
		});
	}

	/* ------------------------------------------------------------- menu */
	function initSidebar() {
		var btn = $(".menu-btn");
		var scrim = $(".sidebar-scrim");
		var sidebar = $("#sidebar");
		if (!btn || !sidebar) { return; }

		function setOpen(open) {
			body.classList.toggle("sidebar-open", open);
			btn.setAttribute("aria-expanded", open ? "true" : "false");
			if (scrim) { scrim.hidden = !open; }
		}
		btn.addEventListener("click", function () { setOpen(!body.classList.contains("sidebar-open")); });
		if (scrim) { scrim.addEventListener("click", function () { setOpen(false); }); }
		sidebar.addEventListener("click", function (e) {
			if (e.target.closest && e.target.closest("a")) { setOpen(false); }
		});
		document.addEventListener("keydown", function (e) {
			if (e.key === "Escape" && body.classList.contains("sidebar-open")) { setOpen(false); btn.focus(); }
		});

		// so no desktop: no mobile a sidebar comeca fechada e o topo (secoes) deve ficar visivel
		var desktop = window.matchMedia("(min-width: 901px)").matches;
		var current = $("[aria-current]", sidebar.querySelector(".tree"));
		if (desktop && current && sidebar.scrollHeight > sidebar.clientHeight) {
			sidebar.scrollTop = Math.max(0, current.offsetTop - sidebar.clientHeight / 3);
		}
	}

	/* ---------------------------------- abas das secoes (cabecalho) */
	// Quando as abas nao cabem e rolam na horizontal, a da secao atual entra na tela.
	function initTopNav() {
		var nav = $(".top-nav");
		if (!nav) return;
		if (!nav.dataset.wheel) {
			nav.dataset.wheel = "1";
			// sem barra de rolagem visivel, a roda do mouse rola as abas para o lado
			nav.addEventListener("wheel", function (e) {
				if (nav.scrollWidth <= nav.clientWidth || Math.abs(e.deltaY) <= Math.abs(e.deltaX)) return;
				nav.scrollLeft += e.deltaY;
				e.preventDefault();
			}, { passive: false });
		}
		var current = $("[aria-current]", nav);
		if (!current || nav.scrollWidth <= nav.clientWidth) return;
		current.scrollIntoView({ block: "nearest", inline: "center" });
	}

	/* -------------------------------------------- "Nesta pagina" (spy) */
	function initToc() {
		var links = $all(".toc a");
		if (!links.length || !("IntersectionObserver" in window)) { return; }
		var byId = {};
		links.forEach(function (a) { byId[decodeURIComponent(a.getAttribute("href").slice(1))] = a; });
		var heads = Object.keys(byId).map(function (id) { return document.getElementById(id); }).filter(Boolean);
		var visible = {};

		function update() {
			var active = null;
			for (var i = 0; i < heads.length; i++) {
				if (visible[heads[i].id]) { active = heads[i].id; break; }
			}
			if (active === null) { return; }
			links.forEach(function (a) { a.classList.remove("is-active"); });
			byId[active].classList.add("is-active");
		}
		var io = new IntersectionObserver(function (entries) {
			entries.forEach(function (e) { visible[e.target.id] = e.isIntersecting; });
			update();
		}, { rootMargin: "-72px 0px -70% 0px" });
		heads.forEach(function (h) { io.observe(h); });
	}

	/* ------------------------------------------------------------ busca */
	var search = {
		input: null, panel: null, kbd: null,
		entries: null, loading: false, results: [], active: -1, timer: 0,

		init: function () {
			this.input = $("#search-input");
			this.panel = $("#search-panel");
			this.kbd = $("#search-kbd");
			if (!this.input || !this.panel) { return; }
			var self = this;

			if (this.kbd) { this.kbd.textContent = (navigator.platform || "").indexOf("Mac") >= 0 ? "⌘ K" : "Ctrl K"; }

			this.input.addEventListener("input", function () {
				clearTimeout(self.timer);
				self.timer = setTimeout(function () { self.run(); }, 80);
			});
			this.input.addEventListener("focus", function () {
				if (self.input.value.trim()) { self.run(); }
			});
			this.input.addEventListener("keydown", function (e) { self.onKey(e); });
			document.addEventListener("keydown", function (e) {
				if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === "k") {
					e.preventDefault();
					self.input.focus();
					self.input.select();
				}
			});
			document.addEventListener("click", function (e) {
				if (!e.target.closest || !e.target.closest(".search")) { self.close(); }
			});
		},

		norm: function (s) {
			// minusculas e sem acentos, preservando o tamanho (indices do snippet batem)
			return s.replace(/[^\u0000-\u007f]/g, function (c) { return c.normalize("NFD").charAt(0); }).toLowerCase();
		},

		load: function (done) {
			var self = this;
			if (this.entries) { return done(); }
			if (this.loading) { return; }
			this.loading = true;
			this.message(I18N.search_loading || "...");
			fetch(UP + "search-index.json").then(function (r) {
				if (!r.ok) { throw new Error(r.status); }
				return r.json();
			}).then(function (list) {
				list.forEach(function (e) {
					e.nt = self.norm(e.t);
					e.np = self.norm(e.p);
					e.nx = self.norm(e.x);
				});
				self.entries = list;
				self.loading = false;
				done();
			}).catch(function () {
				self.loading = false;
				self.message("Error");
			});
		},

		run: function () {
			var self = this;
			var q = this.norm(this.input.value.trim());
			if (!q) { return this.close(); }
			this.load(function () { self.query(q); });
		},

		query: function (q) {
			var terms = q.split(/\s+/).filter(Boolean);
			var out = [];
			this.entries.forEach(function (e) {
				var score = 0;
				for (var i = 0; i < terms.length; i++) {
					var t = terms[i];
					var inTitle = e.nt.indexOf(t) >= 0;
					var inPage = e.np.indexOf(t) >= 0;
					var at = e.nx.indexOf(t);
					if (!inTitle && !inPage && at < 0) { return; }
					score += (inTitle ? 10 : 0) + (inPage ? 3 : 0) + (at >= 0 ? 2 : 0);
				}
				if (e.nt === q) { score += 20; }
				// simbolo da API: "read_file" acha "os.read_file" primeiro
				var dot = e.nt.lastIndexOf(".");
				if (dot >= 0 && e.nt.slice(dot + 1) === q) { score += 15; }
				out.push({ e: e, score: score });
			});
			out.sort(function (a, b) { return b.score - a.score; });
			this.results = out.slice(0, 30).map(function (r) { return r.e; });
			this.render(terms, q);
		},

		snippet: function (e, terms) {
			var at = -1;
			for (var i = 0; i < terms.length && at < 0; i++) { at = e.nx.indexOf(terms[i]); }
			if (at < 0) { return ""; }
			var start = Math.max(0, at - 50);
			var raw = e.x.substr(start, 170);
			return (start > 0 ? "…" : "") + this.mark(raw, terms) + "…";
		},

		mark: function (text, terms) {
			var n = this.norm(text);
			var flags = new Array(text.length);
			terms.forEach(function (t) {
				var from = 0, i;
				while ((i = n.indexOf(t, from)) >= 0) {
					for (var k = i; k < i + t.length; k++) { flags[k] = true; }
					from = i + t.length;
				}
			});
			var out = "", open = false;
			for (var j = 0; j < text.length; j++) {
				if (flags[j] && !open) { out += "<mark>"; open = true; }
				if (!flags[j] && open) { out += "</mark>"; open = false; }
				out += escapeHtml(text.charAt(j));
			}
			return out + (open ? "</mark>" : "");
		},

		render: function (terms, q) {
			var self = this;
			if (!this.results.length) {
				return this.message((I18N.search_no_results || "No results for") + " “" + escapeHtml(this.input.value.trim()) + "”");
			}
			var rows = this.results.map(function (e, i) {
				var badge = e.e ? ' <span class="badge-en">' + escapeHtml(I18N.search_en_only || "EN") + "</span>" : "";
				return '<a class="search-result" id="sr-' + i + '" role="option" href="' + escapeHtml(UP + e.u) + '">' +
					'<span class="sr-title">' + self.mark(e.t, terms) + badge + "</span>" +
					(e.t !== e.p ? '<span class="sr-page">' + escapeHtml(e.p) + "</span>" : "") +
					'<span class="sr-snippet">' + self.snippet(e, terms) + "</span></a>";
			}).join("");
			this.panel.innerHTML = rows + '<div class="search-foot">' + escapeHtml(I18N.search_hint || "") + "</div>";
			this.panel.setAttribute("role", "listbox");
			this.panel.hidden = false;
			this.active = -1;
		},

		message: function (html_) {
			this.panel.removeAttribute("role");
			this.panel.innerHTML = '<div class="search-msg">' + html_ + "</div>";
			this.panel.hidden = false;
		},

		close: function () { this.panel.hidden = true; this.active = -1; },

		setActive: function (i) {
			var items = $all(".search-result", this.panel);
			if (!items.length) { return; }
			if (this.active >= 0 && items[this.active]) { items[this.active].classList.remove("is-active"); }
			this.active = (i + items.length) % items.length;
			var el = items[this.active];
			el.classList.add("is-active");
			el.scrollIntoView({ block: "nearest" });
			this.input.setAttribute("aria-activedescendant", el.id);
		},

		onKey: function (e) {
			if (e.key === "Escape") {
				if (!this.panel.hidden) { this.close(); } else { this.input.blur(); }
			} else if (e.key === "ArrowDown") {
				e.preventDefault();
				if (this.panel.hidden) { this.run(); } else { this.setActive(this.active + 1); }
			} else if (e.key === "ArrowUp") {
				e.preventDefault();
				this.setActive(this.active - 1);
			} else if (e.key === "Enter") {
				var items = $all(".search-result", this.panel);
				var target = items[this.active >= 0 ? this.active : 0];
				if (target) { e.preventDefault(); window.location.href = target.getAttribute("href"); }
			}
		}
	};

	/* ------------------------------------------- exemplos de codigo (V) */
	var ICON_RUN = '<svg width="14" height="14" viewBox="0 0 16 16" aria-hidden="true"><path d="M14.05 8.75 3.26 14.99c-.34.19-.75-.05-.75-.44V2.08c0-.39.42-.63.75-.44l10.8 6.24c.33.19.33.67 0 .87z" stroke-width="1.2"/></svg>';
	var ICON_COPY = '<svg width="14" height="14" viewBox="0 0 24 24" aria-hidden="true"><rect x="8" y="8" width="13" height="13" rx="2" stroke-width="2"/><path d="M16 8V5a2 2 0 0 0-2-2H5a2 2 0 0 0-2 2v9a2 2 0 0 0 2 2h3" stroke-width="2"/></svg>';

	function toBase64(text) {
		var bytes = new TextEncoder().encode(text);
		var bin = "";
		bytes.forEach(function (b) { bin += String.fromCharCode(b); });
		return btoa(bin);
	}

	function createEditor(el) {
		var code = el.textContent.replace(/\n$/, "");
		el.classList.add("v-code-example");
		el.textContent = "";

		var header = document.createElement("div");
		header.className = "v-code-example-header";
		header.innerHTML =
			'<button type="button" class="v-code-btn v-code-btn-run" title="' + escapeHtml(I18N.code_try_title || "") + '">' +
			ICON_RUN + "<span>" + escapeHtml(I18N.code_try || "Try it") + "</span></button>" +
			'<button type="button" class="v-code-btn v-code-btn-copy" title="' + escapeHtml(I18N.code_copy_title || "") + '" aria-label="' + escapeHtml(I18N.code_copy_title || "") + '">' +
			ICON_COPY + '<span class="v-code-copy-label"></span></button>';
		el.appendChild(header);

		var editor = CodeMirror(el, {
			value: code,
			theme: currentTheme(),
			mode: "v",
			lineNumbers: false,
			readOnly: false,
			viewportMargin: Infinity
		});
		editors.push(editor);

		$(".v-code-btn-run", el).addEventListener("click", function () {
			window.open(PLAYGROUND + encodeURIComponent(toBase64(editor.getValue())), "_blank", "noopener");
		});
		var copyBtn = $(".v-code-btn-copy", el);
		var label = $(".v-code-copy-label", el);
		copyBtn.addEventListener("click", function () {
			if (!navigator.clipboard) { return; }
			navigator.clipboard.writeText(editor.getValue()).then(function () {
				label.textContent = I18N.code_copied || "Copied!";
				copyBtn.classList.add("is-done");
				setTimeout(function () { label.textContent = ""; copyBtn.classList.remove("is-done"); }, 1800);
			});
		});
	}

	function initExamples() {
		if (typeof CodeMirror === "undefined") { return; }
		$all(".v-doc .language-v").forEach(createEditor);
	}

	/* ------------- codigo so para leitura (assinaturas e exemplos da API) */
	// Colore com o modo "v" do CodeMirror sem criar um editor (como o addon runmode).
	var NL = String.fromCharCode(10);

	function highlightStatic(code, mode) {
		var text = code.textContent;
		var state = CodeMirror.startState(mode);
		var out = "";
		text.split(NL).forEach(function (line, i) {
			if (i) { out += NL; }
			if (!line) {
				if (mode.blankLine) { mode.blankLine(state); }
				return;
			}
			var stream = new CodeMirror.StringStream(line, 4);
			while (!stream.eol()) {
				var style = mode.token(stream, state);
				var cur = escapeHtml(stream.current());
				out += style ? '<span class="' + style.replace(/(^|\s+)(\S)/g, "$1cm-$2") + '">' + cur + "</span>" : cur;
				stream.start = stream.pos;
			}
		});
		code.innerHTML = out;
	}

	function initStatic() {
		var codes = $all(".v-doc code.cm-static");
		if (!codes.length || typeof CodeMirror === "undefined" || !CodeMirror.getMode) { return; }
		var mode = CodeMirror.getMode({ indentUnit: 4 }, "v");
		var theme = currentTheme();
		var i = 0;
		// em blocos, para nao travar a pagina nos modulos grandes (builtin tem ~1500)
		function chunk() {
			var end = Math.min(i + 150, codes.length);
			for (; i < end; i++) {
				var pre = codes[i].parentNode;
				if (pre && pre.tagName === "PRE") { pre.classList.add("cm-static-pre", "cm-s-" + theme); }
				try { highlightStatic(codes[i], mode); } catch (e) { /* deixa o texto cru */ }
			}
			if (i < codes.length) { setTimeout(chunk, 0); }
		}
		chunk();
	}

	/* ------------------------------------------------------------- init */
	document.addEventListener("DOMContentLoaded", function () {
		initTheme();
		initLang();
		initSidebar();
		initTopNav();
		// a largura das abas muda quando a fonte Noto termina de carregar
		if (document.fonts && document.fonts.ready) document.fonts.ready.then(initTopNav);
		initToc();
		search.init();
		initExamples();
		initStatic();
	});
})();
