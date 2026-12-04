+++
title = "Compiler errors"
+++

# Compiler errors

This page explains the errors that people new to V meet most often. For each one: the message
V prints, why it happens, the code that causes it and how to fix it. The messages are the real
ones from V 0.5.2.

## How to read a message

```text
immut.v:3:2: error: `a` is immutable, declare it with `mut` to make it mutable
    1 | fn main() {
    2 |     a := 1
    3 |     a = 2
      |     ^
    4 |     println(a)
    5 | }
```

`immut.v:3:2` is the file, the line and the column. Then comes the kind of message:

- `error`: the program is not built.
- `warning`: the program is built, but something is probably wrong. With `-prod`, some
  warnings become errors; with `-W`, all of them do.
- `notice`: a hint, for example about an unused function.

Below the message, V shows the lines around the problem and marks the exact spot.
When there are several errors, fix the first one and build again: the others are often
consequences of it.

## `is immutable, declare it with mut`

```text
error: `a` is immutable, declare it with `mut` to make it mutable
```

**Why:** in V, variables cannot change unless they are declared with `mut`.
This also applies to adding to an array with `<<`.

```v failcompile
fn main() {
	nums := [1, 2]
	nums << 3
	println(nums)
}
```

**Fix:** declare the variable with `mut`.

```v
fn main() {
	mut nums := [1, 2]
	nums << 3
	println(nums)
}
```

## `field ... of struct ... is immutable`

```text
error: field `name` of struct `Config` is immutable
```

**Why:** struct fields are immutable too, unless they are in a `mut:` section.
Changing a field also needs the variable to be `mut`.

```v failcompile
struct Config {
	name string
}

fn main() {
	c := Config{
		name: 'a'
	}
	c.name = 'b'
	println(c)
}
```

**Fix:** put the field under `mut:` and declare the variable with `mut`.

```v
struct Config {
mut:
	name string
}

fn main() {
	mut c := Config{
		name: 'a'
	}
	c.name = 'b'
	println(c)
}
```

## `parameter ... is mut, so use mut ... instead`

```text
error: function `add_one` parameter `nums` is `mut`, so use `mut nums` instead
```

**Why:** when a function can change an argument, the call must say so too.
Anyone reading the call then knows that the value may change.

```v failcompile
fn add_one(mut nums []int) {
	nums << 1
}

fn main() {
	mut nums := [1, 2]
	add_one(nums)
	println(nums)
}
```

**Fix:** write `mut` in the call as well: `add_one(mut nums)`.

## `cannot use int ... as string`

```text
error: infix expr: cannot use `int` (right expression) as `string`
```

**Why:** V does not convert between types on its own. `+` joins two strings, but
not a string and a number.

```v failcompile
fn main() {
	age := 30
	msg := 'age: ' + age
	println(msg)
}
```

**Fix:** use string interpolation, which converts the value for you.

```v
fn main() {
	age := 30
	msg := 'age: ${age}'
	println(msg)
}
```

The same rule gives `cannot assign to name: expected string, not int literal`
when you store a value of another type in an existing variable.

## `returns !T, so it should have either an or {} block, or ! at the end`

```text
error: os.read_file() returns `!string`, so it should have either an `or {}` block, or `!` at the end
```

**Why:** a function that returns `!T` (a result) can fail, and V makes you decide what to do
when it does. If you use the value, this is an error; if you ignore it, a warning.

```v failcompile
import os

fn main() {
	text := os.read_file('a.txt')
	println(text.len)
}
```

**Fix:** handle the error with `or { }`, or pass it on with `!` (inside a function that also
returns a result, or in `main`, where it stops the program with the message).

```v
import os

fn main() {
	text := os.read_file('a.txt') or {
		eprintln('could not read the file: ${err}')
		return
	}
	println(text.len)
}
```

## `cannot access fields of an Option`

```text
error: cannot access fields of an Option, handle the error with `or {...}` or propagate it with `?`
```

**Why:** a function that returns `?T` (an option) may return `none` instead of a value.
You have to say what happens in that case before using the value.

```v failcompile
fn find(id int) ?string {
	if id == 1 {
		return 'Ana'
	}
	return none
}

fn main() {
	name := find(1)
	println(name.len)
}
```

**Fix:** give a default with `or`, or check it with `if`.

```v
fn find(id int) ?string {
	if id == 1 {
		return 'Ana'
	}
	return none
}

fn main() {
	name := find(1) or { 'nobody' }
	println(name.len)
	if n := find(2) {
		println(n)
	} else {
		println('not found')
	}
}
```

## `missing return at end of function`

```text
error: missing return at end of function `sign`
```

**Why:** a function that returns a value must return one on every path. Here nothing is
returned when `n <= 0`.

```v failcompile
fn sign(n int) int {
	if n > 0 {
		return 1
	}
}
```

**Fix:** add the missing `return`, or make the `if` an expression.

```v
fn sign(n int) int {
	return if n > 0 { 1 } else { 0 }
}
```

## `undefined ident` and `unknown function`

```text
error: undefined ident: `total`
error: unknown function: prnt
```

**Why:** the name does not exist where it is used. Usually a typo, a variable declared inside
another block (`if`, `for`), or a function from a module that was not imported.

```v failcompile
fn main() {
	if true {
		total := 10
	}
	println(total)
}
```

**Fix:** correct the name, declare the variable in the block where it is used, or add the
missing `import`. A function from a module is called with the module name: `os.read_file`.

## `expected 2 arguments, but got 1`

```text
error: expected 2 arguments, but got 1
```

**Why:** V has no default values for function parameters, so every argument must be passed.

**Fix:** pass all the arguments. For optional settings, use a struct with default field values
and the `@[params]` attribute, as shown in
[Trailing struct literal arguments](../language/structs.md#trailing-struct-literal-arguments).

## `field ... must be initialized`

```text
error: field `User.name` must be initialized
```

**Why:** the field has the `@[required]` attribute, so every `User{...}` must give it a value.

```v failcompile
struct User {
	name string @[required]
}

fn main() {
	u := User{}
	println(u)
}
```

**Fix:** give the field a value: `User{name: 'Ana'}`.

## `nil is only allowed in unsafe code`

```text
error: `nil` is only allowed in `unsafe` code
```

**Why:** a V reference (`&T`) always points to a value. `nil` exists only for talking to C and
for low-level code.

**Fix:** usually, use an option instead of a reference that can be empty: `next ?&Node`.
If you really need `nil`, write `unsafe { nil }` and make sure the code checks for it.

## `redefinition of`

```text
error: redefinition of `a`
```

**Why:** V does not allow a name to be declared again in an inner block (shadowing), because
it hides the outer variable and causes bugs.

**Fix:** use another name, or assign with `=` (and `mut`) if you meant to change the outer
variable.

## `unused variable` (warning)

```text
warning: unused variable: `x`
```

**Why:** the variable is declared but never read. It is a warning while you develop and an
error with `-prod`.

**Fix:** remove it, use it, or discard it on purpose with `_ = x`.

## `module ... is imported but never used` (warning)

```text
warning: module 'os' is imported but never used. Use `import os as _`, to silence this warning, ...
```

**Fix:** remove the `import` line. If you need the module only for its side effects, write
`import os as _`.

## `function name ... cannot contain uppercase letters`

```text
error: function name `MyFunc` cannot contain uppercase letters, use snake_case instead
```

**Why:** V enforces its naming style. Functions, variables, fields, constants and modules are
`snake_case`; types start with a capital letter. See [Effective V](../style/effective-v.md).

**Fix:** rename it: `my_func`.

## When the error comes from the C compiler

V turns your program into C and passes it to a C compiler. If an error mentions a `.c` file,
`cc`, `tcc`, `gcc` or `clang`, it comes from that step. These errors are rare in pure V code.
They usually mean:

- a C library is missing (for example `sqlite3.h` for `db.sqlite`; see the module's README);
- a bug in V. Run `v doctor` and report it with the smallest code that shows the problem.

To see the command V runs and the full output of the C compiler, build with
`-showcc -show-c-output`.
