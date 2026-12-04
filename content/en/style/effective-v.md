+++
title = "Effective V"
+++

# Effective V

This page collects the rules that make V code look like V code. Each rule says who
enforces it, because that tells you how much it matters:

| Enforced by | What happens when you break the rule |
|---|---|
| **checker** | The compiler stops with an `error`, or prints a `warning` |
| **fmt** | `v fmt -w` rewrites the code; `v fmt -verify` fails |
| **vet** | `v vet` reports it (as an error, a warning or a notice) |
| **convention** | Nothing stops you, but other V programmers expect it |

All the messages quoted here are the real ones from V 0.5.2.

## Naming

| Rule | Enforced by |
|---|---|
| Functions, methods, variables, fields, constants and modules use `snake_case` | checker (error) |
| Structs, enums, interfaces, sum types and aliases start with a capital letter | checker (error) |
| A module's name is the name of its folder | checker (error when the module is imported) |
| Short names for short scopes (`i`, `s`), descriptive names for wide ones | convention |

```v failcompile
const MaxSize = 10 // error: const names cannot contain uppercase letters, use snake_case instead

struct point { // error: struct name `point` must begin with capital letter
	x int
}

fn MyFunc() {} // error: function name `MyFunc` cannot contain uppercase letters, ...
```

V has no exceptions for constants: `max_size`, not `MAX_SIZE`.

## Formatting

There is one official layout, and `v fmt` produces it. Run `v fmt -w .` before every commit,
or let your editor run it on save. In CI, `v fmt -verify .` fails if a file is not formatted.

| Rule | Enforced by |
|---|---|
| Tabs for indentation | fmt; vet (error: `Looks like you are using spaces for indentation.`) |
| No trailing whitespace | vet (error) |
| Single quotes for strings: `'hi'`, not `"hi"` | fmt |
| Struct fields and `key: value` pairs aligned in columns | fmt |
| No parentheses around `if` conditions | checker (warning) |

## Mutability

| Rule | Enforced by |
|---|---|
| Everything is immutable unless declared with `mut` | checker (error) |
| A function that changes an argument says so: `fn f(mut a []int)`, called as `f(mut a)` | checker (error) |
| Declare `mut` only when the value really changes | convention |
| A method that changes its struct takes a `mut` receiver: `fn (mut c Counter) inc()` | checker (error) |

Immutability is the default because it is the safe choice. When you see `mut`, you know
that value changes somewhere below.

## Errors

| Rule | Enforced by |
|---|---|
| The result of a function that returns `!T` or `?T` is handled with `or {}` or `!` | checker (error when the value is used, warning when it is ignored) |
| Return `error('...')` for a failure the caller can handle; `panic` only for bugs | convention |
| Use `?T` for "there may be no value" and `!T` for "this can fail" | convention |
| In `main` and in tests, `!` is fine: it stops with the message | convention |

```v
import os

fn read_config(path string) !string {
	text := os.read_file(path) or { return error('cannot read ${path}: ${err}') }
	return text.trim_space()
}

fn main() {
	cfg := read_config('app.conf') or {
		eprintln(err)
		exit(1)
	}
	println(cfg)
}
```

## Unused code

| Rule | Enforced by |
|---|---|
| No unused variables | checker (warning; error with `-prod` or `-W`) |
| No unused imports (or write `import os as _` on purpose) | checker (warning) |
| Unused parameters and private functions are reported | checker (notice) |
| `_ = value` discards a value on purpose | convention |

`-W` turns every warning into an error. Use it in CI to keep the code clean.

## Documentation

| Rule | Enforced by |
|---|---|
| Every `pub fn` has a comment right above it | vet (warning: `Function documentation seems to be missing`) |
| That comment starts with the function's name: `// slug turns a title into ...` | vet (warning: `A function name is missing from the documentation`) |
| A module has a `README.md` in its folder; `v doc` shows it first | convention |

`v doc -comments .` shows the documentation of the current module in the terminal.

## Simpler code

`v vet` also points out code that has a simpler form:

| Instead of | Write | Enforced by |
|---|---|---|
| `s.len == 0` | `s == ''` | vet (notice) |
| `x in [a]` | `x == a` | vet (error) |
| `'a' + b + 'c'` | `'a${b}c'` | convention |
| `if x { return a } else { return b }` | `return if x { a } else { b }` | convention |
| A loop that appends to an empty array | `[]T{cap: n}` when the size is known | convention |

## Safety

| Rule | Enforced by |
|---|---|
| `nil` only inside `unsafe { }` | checker (error: `nil is only allowed in unsafe code`) |
| Pointer arithmetic only inside `unsafe { }` | checker (warning) |
| No global variables, unless built with `-enable-globals` | checker (error) |
| Keep `unsafe` blocks small and say in a comment why they are safe | convention |
| Share data between threads with `shared` + `lock`, or with channels | convention |

## Code organization

| Rule | Enforced by |
|---|---|
| One module per folder; every file in it starts with the same `module` line | checker (error when the module is imported) |
| Tests live next to the code, in files ending in `_test.v` | V's test runner (`v test`) |
| Code for one system goes in a file ending in `_windows.c.v`, `_linux.c.v`, `_nix.c.v`... | the compiler picks the file |
| Small functions with one job; `v vet -F` lists the long ones | convention |
| Prefer small structs passed by value; use `&T` for large ones or shared state | convention |

## A checklist before each commit

In the folder of an application:

```bash
v fmt -w .
v vet .
v -W -check .
v test .
```

`-check` only checks the code, without building it, and `-W` makes any warning fail.
When the four pass, the code is formatted, documented, free of warnings and tested.
