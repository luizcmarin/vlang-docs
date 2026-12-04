+++
title = "Variáveis estáticas"
source = "docs.md#static-variables"
translation_of_hash = "45ca5c0734530a9d"
+++

# Variáveis estáticas {#static-variables}

O V também tem *variáveis estáticas*. Elas são como *variáveis globais*, mas só existem
*dentro* de uma única função `unsafe` (pense nelas como globais com escopo próprio).

Nota: o uso delas também é desaconselhado, por motivos parecidos com os das globais. O recurso
existe para permitir traduzir código C de baixo nível para V com o `v translate`.

Nota: a função onde você usa uma variável estática precisa ser marcada com `@[unsafe]`. E, ao
contrário das globais, variáveis estáticas não exigem a flag `-enable-globals`, porque só
podem ser lidas e alteradas dentro de uma única função, que tem controle total sobre o estado
guardado nelas.

Um pequeno exemplo de uso de variáveis estáticas:
```v
@[unsafe]
fn counter() int {
	mut static x := 42
	// Nota: x é inicializado com 42 uma _única_ vez.
	x++
	return x
}

fn f() int {
	return unsafe { counter() }
}

println(f()) // prints 43
println(f()) // prints 44
println(f()) // prints 45
```
