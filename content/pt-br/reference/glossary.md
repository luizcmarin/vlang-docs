+++
title = "Glossário"
translation_of_hash = "75aa9948d69cbcd5"
+++

# Glossário {#glossary}

As palavras usadas na documentação do V, em ordem alfabética, cada uma com um link para onde é
explicada. Muitas ficam em inglês, como os programadores de V as usam.

**Array.** Uma lista ordenada de valores do mesmo tipo, como `[]int`. Cresce com `<<`.
Veja [Arrays](../language/v-types.md#arrays).

**Atributo.** Uma anotação em `@[...]` acima de uma declaração que muda como o V a trata, como
`@[required]` num campo ou `@['/todos'; get]` numa rota do veb.
Veja [Atributos](../language/attributes.md).

**Autofree.** Um modo experimental (`-autofree`) em que o compilador insere o código que libera
a memória, no lugar do coletor de lixo.
Veja [Gerenciamento de memória](../advanced/memory-management.md).

**Backend.** A parte do compilador que produz o código final. O principal produz C; outros
produzem JavaScript, WebAssembly ou código de máquina direto (`-b`).

**Channel.** Uma fila tipada (`chan int`) usada para passar valores entre threads com segurança.
Veja [Concorrência](../language/concurrency.md).

**Checker.** A etapa do compilador que confere tipos, mutabilidade e nomes, e que produz a
maioria das mensagens de erro. Veja [Erros do compilador](compiler-errors.md).

**Closure.** Uma função anônima que captura variáveis de onde foi criada, listadas entre `[]`:
`fn [x] () { println(x) }`. Veja [Closures](../language/functions-2.md#closures).

**Coletor de lixo (GC).** A parte do runtime que libera a memória que não é mais usada.
Ligado por padrão; `-gc none` o desliga.
Veja [Gerenciamento de memória](../advanced/memory-management.md).

**Comptime.** Código que roda durante a compilação, escrito com `$`: `$if`, `$for`,
`$embed_file`. Veja [Compilação condicional](../language/conditional-compilation.md).

**Embutir.** Colocar uma struct dentro de outra sem nome de campo, para que os campos e os
métodos dela fiquem disponíveis direto.
Veja [Structs embutidas](../language/structs.md#embedded-structs).

**Enum.** Um tipo com um conjunto fixo de valores com nome, como `enum Color { red green }`.
Veja [Enums](../language/type-declarations.md#enums).

**Genéricos (generics).** Funções e tipos que funcionam com qualquer tipo, escritos com `[T]`:
`fn first[T](a []T) T`. Veja [Generics](../language/type-declarations.md#generics).

**Imutável.** Que não pode ser alterado. No V, variáveis, argumentos e campos são imutáveis, a
não ser que sejam marcados com `mut`.

**Interface.** Um tipo definido pelos métodos (e campos) que um valor precisa ter. Um tipo
implementa uma interface só por tê-los. Veja
[Interfaces](../language/type-declarations.md#interfaces).

**Interop com C.** Chamar funções e usar tipos do C a partir do V, com `C.nome`.
Veja [V e C](../advanced/v-and-c.md).

**Map.** Uma coleção de pares chave-valor, como `map[string]int`.
Veja [Maps](../language/v-types.md#maps).

**Módulo.** Uma pasta de arquivos `.v` que compartilham um nome de `module` e são importados
juntos. Veja [Módulos](../language/modules.md).

**`mut`.** A palavra-chave que torna mutável uma variável, um argumento, um receiver ou um campo.

**Option (`?T`).** Um tipo que guarda um valor de `T` ou `none`. Usado quando um valor pode faltar.
Veja [Options e results](../language/type-declarations.md#optionresult-types-and-error-handling).

**ORM.** A sintaxe `sql db { ... }`, que lê e grava tabelas do banco de dados como structs do V.
Veja [ORM e SQLite](../guides/orm-sqlite.md).

**Pacote.** Um módulo (ou um conjunto deles) com um arquivo `v.mod`, compartilhado pelo VPM ou
pelo git. Veja [Gerenciamento de pacotes](../tools/package-management.md).

**`pub`.** A palavra-chave que torna uma função, um tipo, uma constante ou um campo visível fora
do módulo. Veja [Visibilidade de símbolos](../language/symbol-visibility.md).

**Receiver.** O valor sobre o qual um método é chamado, escrito antes do nome do método:
`fn (u User) name() string`. Um `mut` no receiver deixa o método alterá-lo.

**Recarga a quente (hot code reloading).** Ver uma mudança num programa em execução sem
recompilá-lo à mão. Hoje, o `v watch run .` recompila e reinicia o programa quando um arquivo
muda. Veja [Hot code reloading](../language/other-v-features.md#hot-code-reloading).

**Referência (`&T`).** Um ponteiro para um valor do tipo `T`, que nunca pode ser `nil` em código
seguro. Veja [Referências](../language/references.md).

**Result (`!T`).** Um tipo que guarda um valor de `T` ou um erro. Usado quando uma operação pode
falhar. Veja
[Options e results](../language/type-declarations.md#optionresult-types-and-error-handling).

**Shadowing.** Declarar num bloco interno uma variável com o mesmo nome de uma de fora.
O V não permite.

**`shared`.** Uma variável compartilhada entre threads; ler e gravar nela exige `rlock` e
`lock`. Veja [Concorrência](../language/concurrency.md).

**Slice.** Um pedaço de um array, `a[1..3]`. Veja
[Slices de array](../language/v-types.md#array-slices).

**`spawn`.** Inicia uma função numa thread nova. Veja
[Concorrência](../language/concurrency.md).

**Struct.** Um tipo que agrupa campos com nome, e ao qual se ligam métodos.
Veja [Structs](../language/structs.md).

**Sum type.** Um tipo cujo valor é um entre vários tipos: `type Shape = Circle | Square`.
O `match` e o `is` dizem qual. Veja [Sum types](../language/type-declarations.md#sum-types).

**TCC.** O Tiny C Compiler, que o V usa por padrão para compilar rápido durante o
desenvolvimento. O `-prod` usa no lugar dele um compilador C que otimiza.

**`unsafe`.** Um bloco onde o V permite o que normalmente proíbe, como `nil` e aritmética de
ponteiros. Veja [Código inseguro](../advanced/memory-unsafe-code.md).

**`v.mod`.** O arquivo que marca a raiz de um projeto ou pacote e o descreve: nome, versão,
dependências.

**`veb`.** O framework web do V. Veja [Uma API JSON com veb](../guides/web-api-with-veb.md).

**`vet`.** O `v vet`, a ferramenta que aponta problemas de estilo e de documentação.
Veja [V eficaz](../style/effective-v.md).

**vfmt.** O formatador, rodado como `v fmt`. Ele dá a todo código V o mesmo layout.

**VPM.** O repositório de pacotes do V, <https://vpm.vlang.io/>, usado pelo `v install`.
