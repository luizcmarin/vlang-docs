+++
title = "V eficaz"
translation_of_hash = "e5e87f371ba2df08"
+++

# V eficaz {#effective-v}

Esta página reúne as regras que fazem um código V parecer código V. Cada regra diz quem a
impõe, porque isso mostra o quanto ela pesa:

| Quem impõe | O que acontece quando você quebra a regra |
|---|---|
| **checker** | O compilador para com um `error`, ou mostra um `warning` |
| **fmt** | O `v fmt -w` reescreve o código; o `v fmt -verify` falha |
| **vet** | O `v vet` aponta (como erro, aviso ou nota) |
| **convenção** | Nada impede você, mas os outros programadores de V esperam isso |

Todas as mensagens citadas aqui são as reais do V 0.5.2.

## Nomes {#naming}

| Regra | Quem impõe |
|---|---|
| Funções, métodos, variáveis, campos, constantes e módulos usam `snake_case` | checker (erro) |
| Structs, enums, interfaces, sum types e apelidos de tipo começam com maiúscula | checker (erro) |
| O nome de um módulo é o nome da pasta dele | checker (erro quando o módulo é importado) |
| Nomes curtos para escopos curtos (`i`, `s`), nomes descritivos para os longos | convenção |

```v failcompile
const MaxSize = 10 // error: const names cannot contain uppercase letters, use snake_case instead

struct point { // error: struct name `point` must begin with capital letter
	x int
}

fn MyFunc() {} // error: function name `MyFunc` cannot contain uppercase letters, ...
```

O V não abre exceção para constantes: `max_size`, e não `MAX_SIZE`.

## Formatação {#formatting}

Existe um único layout oficial, e o `v fmt` o produz. Rode `v fmt -w .` antes de cada commit,
ou deixe o editor rodá-lo ao salvar. No CI, `v fmt -verify .` falha se algum arquivo não estiver
formatado.

| Regra | Quem impõe |
|---|---|
| Tabs na indentação | fmt; vet (erro: `Looks like you are using spaces for indentation.`) |
| Nenhum espaço no fim da linha | vet (erro) |
| Aspas simples nas strings: `'oi'`, e não `"oi"` | fmt |
| Campos de struct e pares `chave: valor` alinhados em colunas | fmt |
| Sem parênteses em volta da condição do `if` | checker (aviso) |

## Mutabilidade {#mutability}

| Regra | Quem impõe |
|---|---|
| Tudo é imutável, a não ser que seja declarado com `mut` | checker (erro) |
| A função que altera um argumento diz isso: `fn f(mut a []int)`, chamada como `f(mut a)` | checker (erro) |
| Declare `mut` só quando o valor muda de fato | convenção |
| O método que altera a struct recebe um receiver `mut`: `fn (mut c Counter) inc()` | checker (erro) |

A imutabilidade é o padrão porque é a escolha segura. Quando você vê `mut`, sabe que aquele
valor muda em algum ponto abaixo.

## Erros {#errors}

| Regra | Quem impõe |
|---|---|
| O retorno de uma função que devolve `!T` ou `?T` é tratado com `or {}` ou `!` | checker (erro quando o valor é usado, aviso quando é ignorado) |
| Retorne `error('...')` para uma falha que quem chama pode tratar; `panic` só para bugs | convenção |
| Use `?T` para "pode não haver valor" e `!T` para "isto pode falhar" | convenção |
| No `main` e nos testes, `!` serve: ele para o programa com a mensagem | convenção |

```v
import os

fn read_config(path string) !string {
	text := os.read_file(path) or { return error('cannot read ${path}: ${err}') }
	return text.trim_space()
}

fn main() {
	cfg := read_config('app.conf') or {
		eprintln(err)
		exit(1)
	}
	println(cfg)
}
```

## Código sem uso {#unused-code}

| Regra | Quem impõe |
|---|---|
| Nenhuma variável sem uso | checker (aviso; erro com `-prod` ou `-W`) |
| Nenhum import sem uso (ou escreva `import os as _` de propósito) | checker (aviso) |
| Parâmetros sem uso e funções privadas sem uso são apontados | checker (nota) |
| `_ = valor` descarta um valor de propósito | convenção |

O `-W` transforma todo aviso em erro. Use no CI para manter o código limpo.

## Documentação {#documentation}

| Regra | Quem impõe |
|---|---|
| Toda `pub fn` tem um comentário logo acima | vet (aviso: `Function documentation seems to be missing`) |
| Esse comentário começa com o nome da função: `// slug turns a title into ...` | vet (aviso: `A function name is missing from the documentation`) |
| Um módulo tem um `README.md` na pasta; o `v doc` mostra esse arquivo primeiro | convenção |

O `v doc -comments .` mostra no terminal a documentação do módulo atual.

## Código mais simples {#simpler-code}

O `v vet` também aponta código que tem uma forma mais simples:

| Em vez de | Escreva | Quem impõe |
|---|---|---|
| `s.len == 0` | `s == ''` | vet (nota) |
| `x in [a]` | `x == a` | vet (erro) |
| `'a' + b + 'c'` | `'a${b}c'` | convenção |
| `if x { return a } else { return b }` | `return if x { a } else { b }` | convenção |
| Um laço que acrescenta a um array vazio | `[]T{cap: n}` quando o tamanho é conhecido | convenção |

## Segurança {#safety}

| Regra | Quem impõe |
|---|---|
| `nil` só dentro de `unsafe { }` | checker (erro: `nil is only allowed in unsafe code`) |
| Aritmética de ponteiros só dentro de `unsafe { }` | checker (aviso) |
| Nada de variáveis globais, a não ser compilando com `-enable-globals` | checker (erro) |
| Mantenha os blocos `unsafe` pequenos e diga num comentário por que são seguros | convenção |
| Compartilhe dados entre threads com `shared` + `lock`, ou com channels | convenção |

## Organização do código {#code-organization}

| Regra | Quem impõe |
|---|---|
| Um módulo por pasta; todo arquivo dela começa com a mesma linha `module` | checker (erro quando o módulo é importado) |
| Os testes ficam ao lado do código, em arquivos que terminam em `_test.v` | o executor de testes do V (`v test`) |
| Código de um só sistema vai num arquivo terminado em `_windows.c.v`, `_linux.c.v`, `_nix.c.v`... | o compilador escolhe o arquivo |
| Funções pequenas, com uma tarefa só; o `v vet -F` lista as longas | convenção |
| Prefira structs pequenas passadas por valor; use `&T` para as grandes ou para estado compartilhado | convenção |

## Uma lista antes de cada commit {#a-checklist-before-each-commit}

Na pasta de uma aplicação:

```bash
v fmt -w .
v vet .
v -W -check .
v test .
```

O `-check` só confere o código, sem compilar, e o `-W` faz qualquer aviso falhar.
Quando os quatro passam, o código está formatado, documentado, sem avisos e testado.
