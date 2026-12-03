+++
title = "Funções 2"
source = "docs.md#functions-2"
translation_of_hash = "c1edba6a1d11a5b8"
+++

# Funções 2 {#functions-2}

## Argumentos imutáveis por padrão {#immutable-function-args-by-default}

No V, os argumentos de função são imutáveis por padrão, e os argumentos mutáveis precisam ser
marcados na chamada.

Como também não há variáveis globais, os valores de retorno das funções dependem só dos seus
argumentos, e avaliá-las não tem efeitos colaterais (a não ser que a função faça E/S).

Os argumentos de função são imutáveis por padrão, mesmo quando se passam
[referências](references.md). Um array retornado a partir de um argumento imutável continua
imutável, inclusive quando é retornado por um valor de função local, por um ramo de `if` ou
`match` que estreitou o tipo, ou depois de uma guarda `if` que sai da função. Use `.clone()` para
ter uma cópia mutável.

Um map clonado tem o próprio armazenamento de entradas. Depois de trocar o campo map de uma struct
copiada por um clone, substituir entradas não altera o map original. O compilador pode rejeitar
essas escritas se uma referência à struct que contém o campo puder religá-lo, incluindo
referências tomadas antes do clone. Uma callback que pode religar um map também impede que as
escritas de entradas seguintes sejam tratadas como independentes do original; uma callback que
esconde o nome da função que a contém continua contando como callback.

Um ponteiro retornado por uma callback ainda pode apontar para um argumento imutável, mesmo que a
callback retorne `voidptr`. Converter esse resultado para uma referência tipada não torna o
objeto mutável. Tipos apontados diferentes não provam que o armazenamento é separado: um
`voidptr` pode apagar o tipo de uma referência existente. Para uma busca em contêiner opaco que
garante armazenamento mutável separado para o componente, coloque a conversão em
`unsafe { ... }`. Quem chama precisa garantir que o ponteiro retornado não dê acesso mutável a
um argumento imutável.

Quando uma função de leitura retorna um ponteiro guardado para armazenamento separado, ou
armazenamento recém-alocado que não contém referências nem outro armazenamento compartilhado
dos seus argumentos, a referência retornada não toma emprestado o objeto que a contém nem os
outros argumentos da função. Um novo objeto externo ainda pode tomar emprestado um argumento por
um campo que guarda referência, como `&Box{item: item}`.

Um escalar passado por valor para uma callback é independente do armazenamento de quem chama. Se
um parâmetro da callback é uma referência, um escalar referenciado implicitamente continua
emprestado do seu argumento imutável; o tipo da expressão do escalar, sozinho, não garante uma
cópia por valor. Campos escalares passados com a sintaxe de argumento de struct resumida e
elementos escalares decompostos em parâmetros por valor também são copiados. Campos e elementos
ponteiro ainda podem compartilhar armazenamento.

> [!NOTE]
> Mesmo assim, o V não é uma linguagem puramente funcional.

Existe uma opção do compilador para ativar variáveis globais (`-enable-globals`), mas ela é
pensada para aplicações de baixo nível, como kernels e drivers.

## Argumentos mutáveis {#mutable-arguments}

É possível modificar argumentos de função declarando-os com a palavra-chave `mut`:

Um método com receiver `mut` exige um receiver de valor mutável, mesmo que só altere campos
privados em outro módulo. Um parâmetro de valor imutável não pode chamar esse método: as
mudanças iriam para a cópia e se perderiam no retorno da função. Declare o parâmetro ou o
receiver com `mut` quando as mudanças precisarem chegar a quem chamou.

Um `mut param &T` explícito recebe armazenamento de ponteiro mutável. Passar `mut &value` cria um
armazenamento de ponteiro temporário para aquela chamada, inclusive quando `value` é um
parâmetro `mut value T`. Mudanças nos campos chegam a `value`; religar o ponteiro temporário
não religa o valor de quem chamou.

```v
struct User {
	name string
mut:
	is_registered bool
}

fn (mut u User) register() {
	u.is_registered = true
}

mut user := User{}
println(user.is_registered) // "false"
user.register()
println(user.is_registered) // "true"
```

Neste exemplo, o receiver (que é só o primeiro argumento) está marcado explicitamente como
mutável, então `register()` pode alterar o objeto `user`. O mesmo funciona com argumentos que
não são receiver:

```v
fn multiply_by_2(mut arr []int) {
	for i in 0 .. arr.len {
		arr[i] *= 2
	}
}

mut nums := [1, 2, 3]
multiply_by_2(mut nums)
println(nums)
// "[2, 4, 6]"
```

Repare que é preciso colocar `mut` antes de `nums` ao chamar a função. Isso deixa claro que a
função chamada vai modificar o valor.

Uma chamada de tempo de compilação `app.$method(...)` também exige `mut` ao passar uma variável
ponteiro para um parâmetro explícito `mut param &T`.

Um parâmetro struct mutável se refere à struct de quem chamou. Convertê-lo para inteiro dá o
endereço dessa struct.

É melhor retornar valores do que modificar argumentos, por exemplo `user = register(user)` (ou
`user.register()`) em vez de `register(mut user)`. Modificar argumentos só deve ser feito nas
partes da aplicação em que o desempenho é crítico, para reduzir alocações e cópias.

Por isso o V não permite modificar argumentos de tipos primitivos (por exemplo, inteiros).
Só tipos mais complexos, como arrays e maps, podem ser modificados.

## Número variável de argumentos {#variable-number-of-arguments}
O V aceita funções que recebem uma quantidade qualquer de argumentos, indicada com o prefixo
`...`. Abaixo, `a ...int` indica uma quantidade qualquer de parâmetros, que serão reunidos num
array chamado `a`.

Métodos de structs genéricas também podem receber esses argumentos. O tipo do receiver define a
especialização, e os argumentos são reunidos no array do parâmetro.
O tipo dos elementos mantém o módulo onde foi declarado quando o método é chamado de outro
módulo.

```v
fn sum(a ...int) int {
	mut total := 0
	for x in a {
		total += x
	}
	return total
}

println(sum()) // 0
println(sum(1)) // 1
println(sum(2, 3)) // 5
// usando decomposição de array
a := [2, 3, 4]
println(sum(...a)) // <-- usando o prefixo ... aqui. saída: 9
b := [5, 6, 7]
println(sum(...b)) // saída: 18
```

## Funções anônimas e de ordem superior {#anonymous--higher-order-functions}

Chamar um parâmetro de função ou uma variável de função local usa essa ligação, mesmo que
outro módulo defina uma constante de função com o mesmo nome.

```v
fn sqr(n int) int {
	return n * n
}

fn cube(n int) int {
	return n * n * n
}

fn run(value int, op fn (int) int) int {
	return op(value)
}

fn main() {
	// Funções podem ser passadas para outras funções
	println(run(5, sqr)) // "25"
	// Funções anônimas podem ser declaradas dentro de outras funções:
	double_fn := fn (n int) int {
		return n + n
	}
	println(run(5, double_fn)) // "10"
	// Funções podem ser passadas adiante sem atribuí-las a variáveis:
	res := run(5, fn (n int) int {
		return n + n
	})
	println(res) // "10"
	// Dá até para ter um array/map de funções:
	fns := [sqr, cube]
	println(fns[0](10)) // "100"
	fns_map := {
		'sqr':  sqr
		'cube': cube
	}
	println(fns_map['cube'](2)) // "8"
}
```

## Expressões lambda {#lambda-expressions}

No V, expressões lambda são pequenas funções anônimas, definidas com a sintaxe
`|variáveis| expressão`. Atenção: essa sintaxe só vale dentro de chamadas a funções de ordem
superior.

Alguns exemplos:
```v
mut a := [1, 2, 3]
a.sort(|x, y| x > y) // ordena o array, definindo o comparador com uma expressão lambda
println(a.map(|x| x * 10)) // imprime [30, 20, 10]
```

```v
// Uma função lambda pode ser usada como callback
fn f(cb fn (a int) int) int {
	return cb(10)
}

println(f(|x| x + 4)) // imprime 14
```

Valores de função passados para métodos genéricos são verificados pelos tipos dos parâmetros
e do retorno. Os nomes dos parâmetros e os espaços não afetam a compatibilidade do tipo de
função.

## Closures {#closures}

Um método de instância pode ser usado como valor de função não ligado, através do seu tipo,
como `App.method`. O primeiro parâmetro é o receiver, incluindo o modificador `&` ou `mut` dele.
Essa forma não captura receiver e não cria closure. O mesmo vale para `T.$method` dentro de um
laço de tempo de compilação sobre `T.methods`.

Callbacks em funções genéricas especializadas mantêm as funções que chamam, inclusive
funções importadas que só aparecem no corpo da callback.

O V também tem closures. Isso quer dizer que funções anônimas podem herdar variáveis do escopo
em que foram criadas. Elas precisam fazer isso de forma explícita, listando todas as variáveis
herdadas.

Cada função anônima tem o próprio escopo local. Variáveis locais, incluindo variáveis de
iteração do `for`, podem reutilizar nomes de variáveis externas que não foram capturadas.

```v oksyntax
my_int := 1
my_closure := fn [my_int] () {
	println(my_int)
}
my_closure() // imprime 1
```

As variáveis herdadas são copiadas quando a função anônima é criada. Por isso, se a variável
original for alterada depois que a função foi criada, a função não vê a mudança.

```v oksyntax
mut i := 1
func := fn [i] () int {
	return i
}
println(func() == 1) // true
i = 123
println(func() == 1) // continua true
```

Mas a cópia capturada pode ser alterada dentro da função anônima. O `mut` só torna mutável a
cópia da closure; ele não captura a variável original por referência. A mudança não aparece
do lado de fora, mas aparece nas próximas chamadas da função.

Isso vale também para arrays, maps e structs capturados. Por exemplo, `fn [mut files]` dentro de
`os.walk(...)` vai alterar a cópia `files` da closure, não a variável `files` de fora.

```v oksyntax
fn new_counter() fn () int {
	mut i := 0
	return fn [mut i] () int {
		i++
		return i
	}
}

c := new_counter()
println(c()) // 1
println(c()) // 2
println(c()) // 3
```

Os valores capturados por uma callback continuam disponíveis enquanto a callback estiver guardada
num campo de struct, inclusive quando esse campo é atribuído por um ponteiro para a struct.

Se você precisa que o valor seja alterado fora da função, use uma referência. Capturar um
parâmetro `mut` preserva a referência dele ao valor de quem chamou, inclusive quando a closure o
passa para uma função disparada com `spawn`.

```v oksyntax
mut i := 0
mut ref := &i
print_counter := fn [ref] () {
	println(*ref)
}

print_counter() // 0
i = 10
print_counter() // 10
```

Para callbacks como a de `os.walk`, use `os.walk_with_context` quando a callback precisar
atualizar um estado que pertence a quem chamou:

```v oksyntax
import os

mut files := []string{}
os.walk_with_context('.', &files, fn (mut files []string, file string) {
	files << file
})
println(files.len > 0)
```

## Ordem de avaliação dos parâmetros {#parameter-evaluation-order}

A ordem de avaliação dos parâmetros nas chamadas de função *NÃO* é garantida.
Veja, por exemplo, este programa:

```v
fn f(a1 int, a2 int, a3 int) {
	dump(a1 + a2 + a3)
}

fn main() {
	f(dump(100), dump(200), dump(300))
}
```

Hoje o V não garante que vai imprimir 100, 200 e 300 nessa ordem.
A única garantia é que 600 (do corpo de `f`) será impresso depois de todos eles.

Isso *pode* mudar no V 1.0.
