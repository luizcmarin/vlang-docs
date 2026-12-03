+++
title = "Variáveis"
source = "docs.md#variables"
translation_of_hash = "aea1d3dc01828437"
+++

# Variáveis {#variables}

```v
name := 'Bob'
age := 20
large_number := i64(9999999999)
println(name)
println(age)
println(large_number)
```

Variáveis são declaradas e inicializadas com `:=`. Esse é o único
jeito de declarar variáveis em V. Isso significa que uma variável sempre tem um valor
inicial.

O tipo da variável é deduzido a partir do valor do lado direito.
Para escolher outro tipo, use conversão de tipo:
a expressão `T(v)` converte o valor `v` para o
tipo `T`.

Ao contrário da maioria das linguagens, o V só permite definir variáveis dentro de funções.
Por padrão, o V não permite **variáveis globais**. Veja mais [detalhes](global-variables.md).

Para manter a consistência entre bases de código diferentes, todos os nomes de variáveis e de
funções devem usar o estilo `snake_case`, ao contrário dos nomes de tipos, que devem usar
`PascalCase`.

## Variáveis mutáveis {#mutable-variables}

```v
mut age := 20
println(age)
age = 21
println(age)
```

Para mudar o valor da variável, use `=`. Em V, as variáveis são imutáveis por padrão. Para
poder mudar o valor da variável, você precisa declará-la com `mut`.

Tente compilar o programa acima depois de tirar o `mut` da primeira linha.

## Inicialização e atribuição {#initialization-vs-assignment}

Repare na diferença (importante) entre `:=` e `=`.
`:=` serve para declarar e inicializar; `=` serve para atribuir.

```v failcompile
fn main() {
	age = 21
}
```

Esse código não compila, porque a variável `age` não foi declarada.
Toda variável precisa ser declarada em V.

```v
fn main() {
	age := 21
}
```

Os valores de várias variáveis podem ser mudados numa linha só.
Assim, dá para trocar os valores entre elas sem uma variável intermediária.

```v
mut a := 0
mut b := 1
println('${a}, ${b}') // 0, 1
a, b = b, a
println('${a}, ${b}') // 1, 0
```

## Avisos e erros de declaração {#warnings-and-declaration-errors}

Em modo de desenvolvimento, o compilador avisa que você não usou a variável (você recebe o
aviso "unused variable"). Isso inclui variáveis declaradas em laços `for`. Use `_` para um
índice, chave ou valor de laço de que você não precisa. Em modo de produção (ativado passando
a opção `-prod` ao v: `v -prod foo.v`), o código nem compila (como em Go). O compilador também
emite um aviso informativo para funções e constantes privadas de nível superior no módulo
`main` que nunca são usadas.
```v
fn main() {
	a := 10
	// warning: unused variable `a`
}
```

O compilador também avisa sobre condições obviamente constantes, por exemplo
comparações de algo consigo mesmo, como `if x == x { ... }`, ou ramos de `match` que nunca
podem ser alcançados. Esses avisos ajudam a encontrar cedo verificações redundantes e ramos
mortos.

Para ignorar valores retornados por uma função, use `_`
```v
fn foo() (int, int) {
	return 2, 3
}

fn main() {
	c, _ := foo()
	println(c)
	// nenhum aviso sobre variável não usada retornada por foo.
}
```

Ao contrário da maioria das linguagens, não é permitido sombrear variáveis (shadowing).
Declarar uma variável com um nome que já está em uso num escopo externo causa erro de
compilação.
```v failcompile nofmt
fn main() {
	a := 10
	{
		a := 20 // error: redefinition of `a`
	}
}
```
Embora sombrear variáveis não seja permitido, sombrear campos é.
```v
pub struct Dimension {
	width  int = -1
	height int = -1
}

pub struct Test {
	Dimension
	width int = 100
	// height int
}

fn main() {
	test := Test{}
	println('${test.width} ${test.height} ${test.Dimension.width}') // 100 -1 -1
}
```
