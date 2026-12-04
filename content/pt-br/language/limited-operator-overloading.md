+++
title = "Sobrecarga limitada de operadores"
source = "docs.md#limited-operator-overloading"
translation_of_hash = "77b98bb0547a85a7"
+++

# Sobrecarga limitada de operadores {#limited-operator-overloading}

A sobrecarga de operadores define o comportamento de certos operadores binários para certos
tipos. Tipos em módulos diferentes podem definir os próprios operadores mesmo quando têm o mesmo
nome.

```v
struct Vec {
	x int
	y int
}

fn (a Vec) str() string {
	return '{${a.x}, ${a.y}}'
}

fn (a Vec) + (b Vec) Vec {
	return Vec{a.x + b.x, a.y + b.y}
}

fn (a Vec) - (b Vec) Vec {
	return Vec{a.x - b.x, a.y - b.y}
}

fn main() {
	a := Vec{2, 3}
	b := Vec{4, 5}
	mut c := Vec{1, 2}

	println(a + b) // "{6, 8}"
	println(a - b) // "{-2, -2}"
	c += a
	//^^ gerado automaticamente a partir da sobrecarga de +
	println(c) // "{3, 5}"
}
```

> A sobrecarga de operadores vai contra a filosofia de simplicidade e previsibilidade do V.
> Mas, como aplicações científicas e gráficas estão entre os domínios do V,
> a sobrecarga de operadores é um recurso importante para melhorar a legibilidade:
>
> `a.add(b).add(c.mul(d))` é bem menos legível que `a + b + c * d`.

A sobrecarga é possível para estes operadores binários:
`+, -, *, **, /, %, <, ==`.

A indexação também pode ser sobrecarregada:

```v oksyntax
struct Buffer {
mut:
	data []int
}

fn (b Buffer) [] (index int) int {
	return b.data[index]
}

fn (mut b Buffer) []= (index int, value int) {
	b.data[index] = value
}
```

Tipos próprios também podem aceitar a sintaxe multidimensional e de slice, recebendo
`SliceIndex` ou `[]SliceIndex`:

```v
struct Tensor {}

fn (t Tensor) [] (parts []SliceIndex) Tensor {
	return t
}

fn main() {
	t := Tensor{}
	_ = t[1..3, ..]
	_ = t[2, 4..8]
}
```

## Sobrecargas geradas implicitamente {#implicitly-generated-overloads}

- `==` é gerado automaticamente pelo compilador, mas pode ser substituído.

- `!=`, `>`, `<=` e `>=` são gerados automaticamente quando `==` e `<` estão definidos.
  Eles não podem ser substituídos explicitamente.
- Os operadores de atribuição (`*=`, `**=`, `+=`, `/=` etc.) são gerados automaticamente quando
  o operador correspondente está definido e os operandos são do mesmo tipo.
  Eles não podem ser substituídos explicitamente.

## Restrições {#restriction}

Para ganhar segurança e facilidade de manutenção, a sobrecarga de operadores é limitada.

### Restrições de tipo {#type-restrictions}

- Ao substituir `<` e `==`, o tipo de retorno tem que ser exatamente `bool`.
- Enums e interfaces não podem sobrecarregar operadores, mas um alias de enum pode.
- Os dois argumentos precisam ser do mesmo tipo (como em todos os operadores do V).
- Operadores sobrecarregados têm que retornar o mesmo tipo do argumento
  (as exceções são `<` e `==`).
- Sobrecargas de `[]` e `[]=` só são permitidas em structs e aliases de tipo.
- `[]` precisa receber exatamente um parâmetro e retornar um valor.
- `[]=` precisa receber exatamente um parâmetro e um valor, usar um receiver `mut` e não
  retornar nada.
- Use `SliceIndex` ou `[]SliceIndex` para sintaxe de slice, como `tensor[1..3]`,
  ou multidimensional, como `tensor[1, ..]`.

### Outras restrições {#other-restrictions}

- Os argumentos não podem ser alterados dentro das sobrecargas.
- Chamar outras funções dentro das funções de operador não é permitido (**planejado**).
