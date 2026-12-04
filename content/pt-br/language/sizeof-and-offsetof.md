+++
title = "sizeof e __offsetof"
source = "docs.md#sizeof-and-__offsetof"
translation_of_hash = "9412d91a2897b1e5"
+++

# sizeof e __offsetof {#sizeof-and-__offsetof}

* `sizeof(Type)` dá o tamanho de um tipo em bytes.
* `sizeof(value)` dá o tamanho do tipo V do valor, inclusive quando o valor é guardado no heap.
  Expressões de valor como `sizeof(values[0])` e `sizeof(record.field)` usam a variável local
  ou o parâmetro visível, mesmo quando ele esconde uma constante do módulo com o mesmo nome.
* `__offsetof(Struct, field_name)` dá a posição, em bytes, de um campo dentro da struct.

```v
struct Foo {
	a int
	b int
}

assert sizeof(Foo) == 8
assert __offsetof(Foo, a) == 0
assert __offsetof(Foo, b) == 4
```
