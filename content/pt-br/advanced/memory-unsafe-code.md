+++
title = "Código inseguro para a memória"
source = "docs.md#memory-unsafe-code"
translation_of_hash = "87750b893aca21e8"
+++

# Código inseguro para a memória {#memory-unsafe-code}

Às vezes, por eficiência, você pode querer escrever código de baixo nível que pode corromper a
memória ou ficar vulnerável a ataques. O V permite escrever esse código, mas não por padrão.

O V exige que toda operação potencialmente insegura para a memória seja marcada de propósito.
Marcá-las também avisa a quem lê o código que pode haver violações de segurança de memória
se houver algum erro.

Exemplos de operações potencialmente inseguras para a memória:

* Aritmética de ponteiros
* Indexação de ponteiros
* Conversão para ponteiro a partir de um tipo incompatível
* Chamar certas funções C, como `free`, `strlen` e `strncmp`.

Para marcar operações potencialmente inseguras para a memória, coloque-as num bloco `unsafe`:

```v wip
// aloca 2 bytes não inicializados e retorna uma referência a eles
mut p := unsafe { malloc(2) }
p[0] = `h` // Error: pointer indexing is only allowed in `unsafe` blocks
unsafe {
    p[0] = `h` // OK
    p[1] = `i`
}
p++ // Error: pointer arithmetic is only allowed in `unsafe` blocks
unsafe {
    p++ // OK
}
assert *p == `i`
```

Diferente do C, arrays fixos não viram ponteiros automaticamente. Para fazer aritmética de
ponteiros sobre um array fixo, pegue o endereço de um elemento (ou converta o endereço do array)
dentro do `unsafe`. Subtrair dois ponteiros dá a distância em elementos:

```v
values := [3, 5, 7]!
p := unsafe { &values[0] + 2 }
assert unsafe { *p } == 7
assert unsafe { p - &values[0] } == 2
q := unsafe { &int(&values) + 1 }
assert unsafe { *q } == 5
```

A boa prática é evitar colocar expressões seguras para a memória dentro de um bloco `unsafe`,
para que o motivo de usar `unsafe` fique o mais claro possível. Em geral, todo código que você
acha que é seguro para a memória não deve ficar dentro de um bloco `unsafe`, para que o
compilador possa verificá-lo.

Se você suspeita que o seu programa viola a segurança de memória, já tem por onde começar a
procurar a causa: olhe os blocos `unsafe` (e como eles interagem com o código em volta).

> [!NOTE]
> Isto ainda está em desenvolvimento.
