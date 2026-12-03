+++
title = "Funções embutidas"
source = "docs.md#builtin-functions"
translation_of_hash = "2e08548c832d375c"
+++

# Funções embutidas {#builtin-functions}

Algumas funções são embutidas, como `println`. Esta é a lista completa:

```v ignore
fn print(s string) // imprime qualquer coisa na stdout
fn println(s string) // imprime qualquer coisa e uma quebra de linha na stdout

fn eprint(s string) // igual a print(), mas usa a stderr
fn eprintln(s string) // igual a println(), mas usa a stderr

fn exit(code int) // encerra o programa com um código de erro escolhido
fn panic(s string) // imprime uma mensagem e o backtrace na stderr e encerra o programa com código de erro 1
fn recover() ?string // interrompe um panic a partir de um bloco `defer`, veja [Recovering from panics](#recovering-from-panics)
fn print_backtrace() // imprime o backtrace na stderr
```

> [!NOTE]
> Embora as funções `print` recebam uma string, o V aceita também outros tipos
> imprimíveis. Veja os detalhes abaixo.

Há também uma função embutida especial chamada [`dump`](#dumping-expressions-at-runtime).

## println {#println}

`println` é uma função embutida simples, mas poderosa, que imprime qualquer coisa: strings,
números, arrays, maps, structs.

```v
struct User {
	name string
	age  int
}

println(1) // "1"
println('hi') // "hi"
println([1, 2, 3]) // "[1, 2, 3]"
println(User{ name: 'Bob', age: 20 }) // "User{name:'Bob', age:20}"
```

Veja também [Interpolação de strings](v-types.md#string-interpolation).

<a id='custom-print-of-types'></a>

## Imprimindo tipos próprios {#printing-custom-types}

A conversão automática para string funciona também com valores cujo nome local foi usado para
uma referência num escopo anterior.

Sum types recursivos imprimem os valores aninhados, inclusive tipos repetidos e conteúdos
compartilhados. Uma referência circular de verdade aparece como `<circular>`.

Se você quer definir como o seu tipo é impresso, basta definir um método `str() string`:

```v
struct Color {
	r int
	g int
	b int
}

pub fn (c Color) str() string {
	return '{${c.r}, ${c.g}, ${c.b}}'
}

red := Color{
	r: 255
	g: 0
	b: 0
}
println(red)
```

**Atenção:** dentro de um método `str()` próprio, não é permitido chamar `.str()` no receiver
sem alterações, nem num alias dele sem alterações, porque isso causa recursão infinita. Em vez
disso, use interpolação de strings com os campos individuais, ou, para aliases de tipo, converta
primeiro para o tipo de base:

```v failcompile
struct Color {
	r int
	g int
	b int
}

fn (c Color) str() string {
	return c.str() // error: cannot call `str()` method recursively
}
```

## Inspecionando expressões em tempo de execução {#dumping-expressions-at-runtime}

Você pode inspecionar (rastrear) o valor de qualquer expressão do V com `dump(expr)`.
Por exemplo, salve este código como `factorial.v` e rode com `v run factorial.v`:

```v
fn factorial(n u32) u32 {
	if dump(n <= 1) {
		return dump(1)
	}
	return dump(n * factorial(n - 1))
}

fn main() {
	println(factorial(5))
}
```

O resultado será:

```
[factorial.v:2] n <= 1: false
[factorial.v:2] n <= 1: false
[factorial.v:2] n <= 1: false
[factorial.v:2] n <= 1: false
[factorial.v:2] n <= 1: true
[factorial.v:3] 1: 1
[factorial.v:5] n * factorial(n - 1): 2
[factorial.v:5] n * factorial(n - 1): 6
[factorial.v:5] n * factorial(n - 1): 24
[factorial.v:5] n * factorial(n - 1): 120
120
```

Repare que `dump(expr)` mostra a posição no código-fonte, a própria expressão e o valor dela.
