+++
title = "Structs com campos de referência"
source = "docs.md#structs-with-reference-fields"
translation_of_hash = "0bbcf97f01ffa8ba"
+++

# Structs com campos de referência {#structs-with-reference-fields}

Structs com referências exigem que o valor inicial seja definido explicitamente com uma
referência, a menos que a própria struct já declare um valor inicial para o campo.

Referências com valor zero, ou ponteiros nulos, **NÃO** serão suportadas no futuro. Por
enquanto, estruturas de dados como listas ligadas ou árvores binárias, que dependem de campos de
referência, podem usar o valor `0`, sabendo que isso é inseguro e pode fazer o programa abortar
com `panic`.

Uma referência nula tem que ser escrita como `unsafe { nil }`: fora de `unsafe`, o compilador
recusa as constantes `nil`, `0` e `voidptr(0)` diretas onde se espera uma referência que não é
option. A mesma regra vale para inicializadores de globais com tipo explícito, quando as globais
estão habilitadas. Destinos `voidptr` crus, declarações C, arquivos `.c.v` e código traduzido
mantêm as regras de interoperação com C. Comparações com valores nulos e referências option
continuam aceitas.

```v
struct Node {
	a &Node
	b &Node = unsafe { nil } // Inicializado automaticamente com nil, use com cuidado!
}

// Campos de referência precisam ser inicializados, a não ser que tenham valor inicial declarado.
// Nil é aceito, mas use com cuidado: é um ponteiro nulo.
foo := Node{
	a: unsafe { nil }
}
bar := Node{
	a: &foo
}
baz := Node{
	a: unsafe { nil }
	b: unsafe { nil }
}
qux := Node{
	a: &foo
	b: &bar
}
println(baz)
println(qux)
```
