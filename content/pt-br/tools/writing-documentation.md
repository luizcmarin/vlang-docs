+++
title = "Escrevendo documentação"
source = "docs.md#writing-documentation"
translation_of_hash = "843c3cfab581d576"
+++

# Escrevendo documentação {#writing-documentation}

Funciona de forma muito parecida com o Go. É bem simples: não é preciso escrever a
documentação separada do código; o vdoc a gera a partir dos comentários de documentação
(docstrings) no código-fonte.

A documentação de cada função/tipo/constante deve ficar logo antes da declaração:

```v
// clearall clears all bits in the array
fn clearall() {
}
```

O comentário deve começar com o nome do que está sendo definido.

Às vezes uma linha não basta para explicar o que uma função faz. Nesse caso, o comentário
deve se estender até a função documentada, usando comentários de uma linha:

```v
// copy_all recursively copies all elements of the array by their value,
// if `dupes` is false all duplicate values are eliminated in the process.
fn copy_all(dupes bool) {
	// ...
}
```

Por convenção, prefere-se que os comentários sejam escritos no *tempo presente*.

A visão geral do módulo deve ficar no primeiro comentário, logo depois do nome do módulo.

Para gerar a documentação, use o vdoc, por exemplo `v doc net.http`.

Os formatos ANSI e HTML destacam valores de enum, atributos, tipos map, palavras-chave de tempo
de compilação e especificações de formato da interpolação de strings.

## Quebras de linha nos comentários de documentação {#newlines-in-documentation-comments}

Comentários de várias linhas são juntados com espaços, a não ser que

- a linha esteja vazia
- a linha tenha só 3 ou mais de `-`, `=`, `_`, `*`, `~` (linha horizontal)
- a linha comece com pelo menos um `#` seguido de espaço (título)
- a linha comece e termine com `|` (tabela)
- a linha comece com `- ` (lista)
