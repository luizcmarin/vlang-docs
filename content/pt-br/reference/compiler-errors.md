+++
title = "Erros do compilador"
translation_of_hash = "66e5491e5118dd77"
+++

# Erros do compilador {#compiler-errors}

Esta página explica os erros que quem está começando com o V mais encontra. Para cada um: a
mensagem que o V mostra, por que ela aparece, o código que a causa e como corrigir. As mensagens
são as reais do V 0.5.2 e ficam em inglês, como o compilador as escreve.

## Como ler uma mensagem {#how-to-read-a-message}

```text
immut.v:3:2: error: `a` is immutable, declare it with `mut` to make it mutable
    1 | fn main() {
    2 |     a := 1
    3 |     a = 2
      |     ^
    4 |     println(a)
    5 | }
```

`immut.v:3:2` é o arquivo, a linha e a coluna. Depois vem o tipo da mensagem:

- `error`: o programa não é compilado.
- `warning`: o programa é compilado, mas provavelmente há algo errado. Com `-prod`, alguns
  avisos viram erros; com `-W`, todos viram.
- `notice`: uma dica, por exemplo sobre uma função sem uso.

Abaixo da mensagem, o V mostra as linhas em volta do problema e marca o ponto exato.
Quando há vários erros, corrija o primeiro e compile de novo: os outros muitas vezes são
consequência dele.

## `is immutable, declare it with mut` {#is-immutable-declare-it-with-mut}

```text
error: `a` is immutable, declare it with `mut` to make it mutable
```

**Por quê:** no V, as variáveis não mudam, a não ser que sejam declaradas com `mut`.
Isso vale também para acrescentar a um array com `<<`.

```v failcompile
fn main() {
	nums := [1, 2]
	nums << 3
	println(nums)
}
```

**Correção:** declare a variável com `mut`.

```v
fn main() {
	mut nums := [1, 2]
	nums << 3
	println(nums)
}
```

## `field ... of struct ... is immutable` {#field--of-struct--is-immutable}

```text
error: field `name` of struct `Config` is immutable
```

**Por quê:** os campos de uma struct também são imutáveis, a não ser que estejam numa seção
`mut:`. Alterar um campo exige também que a variável seja `mut`.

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

**Correção:** coloque o campo sob `mut:` e declare a variável com `mut`.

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

## `parameter ... is mut, so use mut ... instead` {#parameter--is-mut-so-use-mut--instead}

```text
error: function `add_one` parameter `nums` is `mut`, so use `mut nums` instead
```

**Por quê:** quando uma função pode alterar um argumento, a chamada também precisa dizer isso.
Assim, quem lê a chamada sabe que o valor pode mudar.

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

**Correção:** escreva `mut` também na chamada: `add_one(mut nums)`.

## `cannot use int ... as string` {#cannot-use-int--as-string}

```text
error: infix expr: cannot use `int` (right expression) as `string`
```

**Por quê:** o V não converte tipos sozinho. O `+` junta duas strings, mas não uma string e um
número.

```v failcompile
fn main() {
	age := 30
	msg := 'age: ' + age
	println(msg)
}
```

**Correção:** use interpolação de string, que converte o valor para você.

```v
fn main() {
	age := 30
	msg := 'age: ${age}'
	println(msg)
}
```

A mesma regra dá `cannot assign to name: expected string, not int literal` quando você guarda
um valor de outro tipo numa variável que já existe.

## `returns !T, so it should have either an or {} block, or ! at the end` {#returns-t-so-it-should-have-either-an-or--block-or--at-the-end}

```text
error: os.read_file() returns `!string`, so it should have either an `or {}` block, or `!` at the end
```

**Por quê:** uma função que retorna `!T` (um result) pode falhar, e o V obriga você a decidir
o que fazer quando ela falha. Se você usa o valor, é erro; se o ignora, é aviso.

```v failcompile
import os

fn main() {
	text := os.read_file('a.txt')
	println(text.len)
}
```

**Correção:** trate o erro com `or { }`, ou repasse-o com `!` (dentro de uma função que também
retorna um result, ou no `main`, onde ele para o programa com a mensagem).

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

## `cannot access fields of an Option` {#cannot-access-fields-of-an-option}

```text
error: cannot access fields of an Option, handle the error with `or {...}` or propagate it with `?`
```

**Por quê:** uma função que retorna `?T` (um option) pode devolver `none` em vez de um valor.
Você precisa dizer o que acontece nesse caso antes de usar o valor.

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

**Correção:** dê um valor padrão com `or`, ou confira com `if`.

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

## `missing return at end of function` {#missing-return-at-end-of-function}

```text
error: missing return at end of function `sign`
```

**Por quê:** uma função que retorna um valor precisa retornar em todos os caminhos. Aqui nada é
retornado quando `n <= 0`.

```v failcompile
fn sign(n int) int {
	if n > 0 {
		return 1
	}
}
```

**Correção:** acrescente o `return` que falta, ou faça do `if` uma expressão.

```v
fn sign(n int) int {
	return if n > 0 { 1 } else { 0 }
}
```

## `undefined ident` e `unknown function` {#undefined-ident-and-unknown-function}

```text
error: undefined ident: `total`
error: unknown function: prnt
```

**Por quê:** o nome não existe onde é usado. Em geral é um erro de digitação, uma variável
declarada dentro de outro bloco (`if`, `for`) ou uma função de um módulo que não foi importado.

```v failcompile
fn main() {
	if true {
		total := 10
	}
	println(total)
}
```

**Correção:** corrija o nome, declare a variável no bloco onde ela é usada ou acrescente o
`import` que falta. Uma função de um módulo é chamada com o nome do módulo: `os.read_file`.

## `expected 2 arguments, but got 1` {#expected-2-arguments-but-got-1}

```text
error: expected 2 arguments, but got 1
```

**Por quê:** o V não tem valor padrão para parâmetros de função, então todos os argumentos
precisam ser passados.

**Correção:** passe todos os argumentos. Para configurações opcionais, use uma struct com
valores padrão nos campos e o atributo `@[params]`, como mostra
[Argumentos struct no fim da chamada](../language/structs.md#trailing-struct-literal-arguments).

## `field ... must be initialized` {#field--must-be-initialized}

```text
error: field `User.name` must be initialized
```

**Por quê:** o campo tem o atributo `@[required]`, então todo `User{...}` precisa dar um valor
a ele.

```v failcompile
struct User {
	name string @[required]
}

fn main() {
	u := User{}
	println(u)
}
```

**Correção:** dê um valor ao campo: `User{name: 'Ana'}`.

## `nil is only allowed in unsafe code` {#nil-is-only-allowed-in-unsafe-code}

```text
error: `nil` is only allowed in `unsafe` code
```

**Por quê:** uma referência do V (`&T`) sempre aponta para um valor. O `nil` existe só para
conversar com C e para código de baixo nível.

**Correção:** em geral, use um option no lugar de uma referência que pode ficar vazia:
`next ?&Node`. Se você precisa mesmo de `nil`, escreva `unsafe { nil }` e garanta que o código
confere esse caso.

## `redefinition of` {#redefinition-of}

```text
error: redefinition of `a`
```

**Por quê:** o V não deixa declarar de novo um nome num bloco interno (shadowing), porque isso
esconde a variável de fora e causa bugs.

**Correção:** use outro nome, ou atribua com `=` (e `mut`) se a intenção era alterar a
variável de fora.

## `unused variable` (aviso) {#unused-variable-warning}

```text
warning: unused variable: `x`
```

**Por quê:** a variável é declarada mas nunca lida. É um aviso durante o desenvolvimento e um
erro com `-prod`.

**Correção:** remova, use, ou descarte de propósito com `_ = x`.

## `module ... is imported but never used` (aviso) {#module--is-imported-but-never-used-warning}

```text
warning: module 'os' is imported but never used. Use `import os as _`, to silence this warning, ...
```

**Correção:** remova a linha do `import`. Se você precisa do módulo só pelos efeitos dele,
escreva `import os as _`.

## `function name ... cannot contain uppercase letters` {#function-name--cannot-contain-uppercase-letters}

```text
error: function name `MyFunc` cannot contain uppercase letters, use snake_case instead
```

**Por quê:** o V impõe o estilo dos nomes. Funções, variáveis, campos, constantes e módulos
são `snake_case`; tipos começam com maiúscula. Veja [V eficaz](../style/effective-v.md).

**Correção:** renomeie: `my_func`.

## Quando o erro vem do compilador C {#when-the-error-comes-from-the-c-compiler}

O V transforma o seu programa em C e o entrega a um compilador C. Se um erro cita um arquivo
`.c`, `cc`, `tcc`, `gcc` ou `clang`, ele vem dessa etapa. Esses erros são raros em código V
puro. Em geral significam:

- falta uma biblioteca C (por exemplo `sqlite3.h` para o `db.sqlite`; veja o README do módulo);
- um bug no V. Rode `v doctor` e informe com o menor código que mostre o problema.

Para ver o comando que o V executa e a saída completa do compilador C, compile com
`-showcc -show-c-output`.
