/*
 * Modo "v" do CodeMirror 5 (realce de sintaxe dos exemplos).
 * Vem do v-docs.js do site oficial (vlang/docs, branch generator). O cm-lang-v.js que
 * acompanhava o gerador foi removido: falhava ("Mode v failed to advance stream") em
 * 198 dos 379 blocos de codigo do guia; este modo le todos sem erro.
 */
function vdocs_init_mode(config){
	//Creates a CM5 Language Mode
	//(substitui o antigo cm-lang-v.js, removido)

	//Keywords
	var A = new Set([
		"as", "asm", "assert", "atomic", "break", "const", "continue", "defer", "else", "enum", "fn", "for", "go", "goto", "if", "import", "in", "interface", "is", "isreftype", "lock", "match", "module", "mut", "none", "or", "pub", "return", "rlock", "select", "shared", "sizeof", "static", "struct", "spawn", "type", "typeof", "union", "unsafe", "volatile", "__global", "__offsetof",
	]);
	//Atoms
	var B = new Set(["true", "false", "nil", "print", "println", "exit", "panic", "error", "dump"]);

	//builtin
	var W = new Set(["bool", "string", "i8", "i16", "int", "i64", "i128", "u8", "u16", "u32", "u64", "u128", "rune", "f32", "f64", "isize", "usize", "voidptr", "any"]);

	var N = new Set(["sql", "chan", "thread"]);

	const VATTRS = [
		"params",	"noinit",	"required",	"skip",
		"assert_continues",	"unsafe", "manualfree", "heap",
		"nonnull", "primary", "inline", "direct_array_access", "live", "flag",
		"noinline", "noreturn", "typedef", "console", "sql", "table",
		"deprecated", "deprecated_after", "export", "callconv",
	];

	let U = "[\\w_]+";
	let Y = `(${U}: ${U})`;

	//RegEx to match attributes
	let Q = new RegExp(`^(${VATTRS.join("|")})]$`);
	let G = new RegExp(`^(${VATTRS.join("|")}(; ?)?){2,}]$`);
	let Z = new RegExp(`^${Y}]$`);
	let J = new RegExp(`^((${Y})(; )?){2,}]$`);
	let X = new RegExp(`^if ${U} \\??]`);

var y;
	let e = (y = config.indentUnit) != null ? y : 0;
	let t = /[+\-*&^%:=<>!?|\/]/;
	let n = null;

	function r(i) {
		return i.eatWhile(/[\w$_\xa1-\uffff]/), i.current();
	}
	function a(i, o) {
		return i.match("}") ? ((o.tokenize = g(o.context.stringQuote)), "end-interpolation") : ((o.tokenize = tokenBase), o.tokenize(i, o));
	}
	function d(i, o) {
		let s = i.next();
		if (s === " ") return (o.tokenize = g(o.context.stringQuote)), o.tokenize(i, o);
		if (s === ".") return "operator";
		let h = r(i);
		if (h[0].toLowerCase() === h[0].toUpperCase()) return (o.tokenize = g(o.context.stringQuote)), o.tokenize(i, o);
		let c = i.next();
		return i.backUp(1), c === "." ? (o.tokenize = d) : (o.tokenize = g(o.context.stringQuote)), "variable";
	}
	function p(i, o) {
		let s = i.next();
		return s === "$" && i.eat("{") ? ((o.tokenize = a), "start-interpolation") : s === "$" ? ((o.tokenize = d), "start-interpolation") : "string";
	}
	function g(i) {
		return function (o, s) {
			(s.context.insideString = !0), (s.context.stringQuote = i);
			let h = "",
				c = !1,
				x = !1;
			for (; (h = o.next()) != null; ) {
				if (h === i && !c) {
					x = !0;
					break;
				}
				if (h === "$" && !c && o.eat("{")) return (s.tokenize = p), o.backUp(2), "string";
				if (h === "$" && !c) return (s.tokenize = p), o.backUp(1), "string";
				c = !c && h === "\\";
			}
			return (x || c) && (s.tokenize = tokenBase), (s.context.insideString = !1), (s.context.stringQuote = null), "string";
		};
	}
	function f(i, o) {
		let s = !1,
			h;
		for (; (h = i.next()); ) {
			if (h === "/" && s) {
				o.tokenize = tokenBase;
				break;
			}
			s = h === "*";
		}
		return "comment";
	}
	function b(state, column, type) {
		return (state.context = new vState(state.indention, column, type, null, state.context));
	}
	function m(state) {
		if (!state.context.prev) return;
		let o = state.context.type;
		return (o === ")" || o === "]" || o === "}") && (state.indention = state.context.indentation), (state.context = state.context.prev), state.context;
	}

	function tokenBase(stream, state) {
		let s = stream.next();
		if (s === null) return null;

		if (state.context.insideString && s === "}") return stream.eat("}"), (state.tokenize = g(state.context.stringQuote)), "end-interpolation";

		//Is literal string...
		if (s === '"' || s === "'" || s === "`") return (state.tokenize = g(s)), state.tokenize(stream, state);

		//Is operator
		if (s === "." && !stream.match(/^[0-9]+([eE][\-+]?[0-9]+)?/)) return "operator";

		//Is attribute?
		if (s === "[" && (stream.match(Q) || stream.match(Z) || stream.match(G) || stream.match(J) || stream.match(X))) return "attribute";

		if (/[\d.]/.test(s)) return s === "0" ? stream.match(/^[xX][0-9a-fA-F_]+/) || stream.match(/^o[0-7_]+/) || stream.match(/^b[0-1_]+/) : stream.match(/^[0-9_]*\.?[0-9_]*([eE][\-+]?[0-9_]+)?/), "number";

		if (/[\[\]{}(),;:.]/.test(s)) return (n = s), null;

		if (s === "/") {
			if (stream.eat("*")) return (state.tokenize = f), f(stream, state);
			if (stream.eat("/")) return stream.skipToEnd(), "comment";
		}

		if (t.test(s)) return stream.eatWhile(t), "operator";
		if (s === "@") return r(stream), "at-identifier";
		if (s === "$") {
			let M = r(stream).slice(1);
			return A.has(M) ? "keyword" : "compile-time-identifier";
		}
		stream.backUp(2);
		let h = stream.next() === ".";
		stream.next();

		let c = r(stream);
		if ((c === "import" && (state.context.expectedImportName = !0), A.has(c) || N.has(c))) return "keyword";
		if (B.has(c)) return "atom";
		if (W.has(c)) return "builtin";
		if (c.length > 0 && c[0].toUpperCase() === c[0]) return "type";
		let x = stream.peek();
		if (x === "(" || x === "<") return "function";
		if (x === "[") {
			stream.next();
			let M = stream.next();
			if ((stream.backUp(2), M != null && M.match(/[A-Z]/i))) return "function";
		}
		return h
			? "property"
			: state.context.expectedImportName && stream.peek() != "."
			? ((state.context.expectedImportName = !1), state.context.knownImports === void 0 && (state.context.knownImports = new Set()), state.context.knownImports.add(c), "import-name")
			: state.context.knownImports.has(c) && stream.peek() == "."
			? "import-name"
			: "variable";
	}

	class vState {
		constructor(e, t, n, r, l) {
			this.indentation = e;
			this.column = t;
			this.type = n;
			this.align = r;
			this.prev = l;
			this.insideString = !1;
			this.stringQuote = null;
			this.expectedImportName = !1;
			this.knownImports = new Set();
		}
	};

	let vMode = {
		indent: function (stream, state) {
			if ((stream.tokenize !== l && stream.tokenize != null) || stream.context.type == "top") return 0;
			let s = stream.context,
				c = state.charAt(0) === s.type;
			return s.align ? s.column + (c ? 0 : 1) : s.indentation + (c ? 0 : e);
		},
		token: function (stream, state) {
			let s = state.context;
			if ((stream.sol() && (s.align == null && (s.align = !1), (state.indention = stream.indentation()), (state.startOfLine = !0)), stream.eatSpace())) return null;
			n = null;
			let h = (state.tokenize || tokenBase)(stream, state);
			return (
				h === "comment" ||
					(s.align == null && (s.align = !0),
					n === "{" ? b(state, stream.column(), "}") : n === "[" ? b(state, stream.column(), "]") : n === "(" ? b(state, stream.column(), ")") : ((n === "}" && s.type === "}") || n === s.type) && m(state),
					(state.startOfLine = !1)),
				h
			);
		},
		electricChars: "{}):",
		closeBrackets: "()[]{}''\"\"``",
		fold: "brace",
		blockCommentStart: "/*",
		blockCommentEnd: "*/",
		lineComment: "//",
		startState: function () {
			return { tokenize: null, context: new vState(0, 0, "top", !1), indention: 0, startOfLine: !0 };
		},
	};

	return vMode;



}



CodeMirror.defineMode("v", vdocs_init_mode);
