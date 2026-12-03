+++
title = "Funções"
source = "docs.md#functions"
translation_of_hash = "ff057f88be9a0432"
+++

# Funções {#functions}

```v
fn main() {
	println(add(77, 33))
	println(sub(100, 50))
}

fn add(x int, y int) int {
	return x + y
}

fn sub(x int, y int) int {
	return x - y
}
```

De novo, o tipo vem depois do nome do argumento.

Quando a assinatura de uma função ocupa várias linhas, as vírgulas entre os parâmetros são
opcionais:

```v nofmt
fn greet(
	salutation string
	name string
) string {
	return 'Hey, ${salutation} ${name}!'
}
```

Assim como em Go e em C, funções não podem ser sobrecarregadas.
Isso simplifica o código e o deixa mais fácil de manter e de ler.

## Hoisting (usar antes de declarar) {#hoisting}

Funções podem ser usadas antes de serem declaradas: `add` e `sub` são declaradas depois de
`main`, mas mesmo assim podem ser chamadas a partir de `main`. Isso vale para todas as
declarações em V e elimina a necessidade de arquivos de cabeçalho e de se preocupar com a ordem
dos arquivos e das declarações.

## Retornar vários valores {#returning-multiple-values}

```v
fn foo() (int, int) {
	return 2, 3
}

a, b := foo()
println(a) // 2
println(b) // 3
c, _ := foo() // ignora valores usando `_`
```

Uma chamada que retorna vários valores pode preencher parâmetros consecutivos de uma função
ou método não variádico. Ela pode aparecer antes ou depois dos argumentos comuns, desde que os
valores expandidos correspondam aos parâmetros que os recebem. A função que retorna os valores
é avaliada uma só vez.

```v
fn pair() (int, int) {
	return 2, 3
}

fn digits(a int, b int, c int) int {
	return a * 100 + b * 10 + c
}

assert digits(pair(), 4) == 234
assert digits(1, pair()) == 123
```
