+++
title = "Referências"
source = "docs.md#references"
translation_of_hash = "166c2336011c410b"
+++

# Referências {#references}

Ponteiros para valores concretos podem ser passados a parâmetros de interface opcionais quando os
seus tipos implementam a interface. O option guarda um valor de interface que aponta para o objeto
original. Camadas extras de ponteiro, como `&&Record`, precisam ser desreferenciadas antes de
passar o objeto. Ponteiros para valores de interface, como `&Named`, também precisam ser
desreferenciados antes. Parênteses em volta de um valor concreto ou de um ponteiro também
funcionam ao atribuir ou retornar uma interface option ou result; a conversão é aplicada uma vez
só.

Retornar um campo que guarda um ponteiro retorna o valor desse ponteiro. Isso não toma emprestado
o armazenamento da struct que o contém, ao contrário de pegar o endereço de um dos seus campos.

```v
struct Foo {}

fn (foo Foo) bar_method() {
	// ...
}

fn bar_function(foo Foo) {
	// ...
}
```

Se um argumento de função é imutável (como `foo` nos exemplos acima), o V pode passá-lo por
valor ou por referência. O compilador decide, e quem programa não precisa pensar nisso.

Você não precisa mais lembrar se deve passar a struct por valor ou por referência.

Para garantir que a struct seja sempre passada por referência, acrescente `&`:

```v
struct Foo {
	abc int
}

fn (foo &Foo) bar() {
	println(foo.abc)
}
```

`foo` continua imutável e não pode ser alterado. Para isso, é preciso usar `(mut foo Foo)`.

Quando parâmetros que são referências imutáveis a structs são comparados com `==` ou `!=`, o V
compara os endereços, não os campos. Para comparar os valores, desreferencie os parâmetros de
forma explícita:

```v
struct Point {
	x int
}

fn same_reference(a &Point, b &Point) bool {
	return a == b
}

fn same_value(a &Point, b &Point) bool {
	return *a == *b
}

a := Point{
	x: 1
}
b := Point{
	x: 1
}
assert !same_reference(a, b)
assert same_reference(a, a)
assert same_value(a, b)
```

Essa regra de comparar endereços vale também quando os parâmetros referência são capturados
por uma closure ou quando os seus tipos referência são escritos com aliases. Um operador `==`
definido pelo usuário tem prioridade sobre a comparação padrão de endereço ou de valor.

Em geral, as referências do V são parecidas com os ponteiros do Go e as referências do C++.
Por exemplo, a definição de uma árvore genérica ficaria assim:

```v
struct Node[T] {
	val   T
	left  &Node[T]
	right &Node[T]
}
```

Para desreferenciar uma referência, use o operador `*`, igual em C.
