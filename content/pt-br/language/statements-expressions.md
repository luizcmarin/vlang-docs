+++
title = "Instruções e expressões"
source = "docs.md#statements--expressions"
translation_of_hash = "8a00e5bceca9dcbd"
+++

# Instruções e expressões {#statements--expressions}

## If {#if}

```v
a := 10
b := 20
if a < b {
	println('${a} < ${b}')
} else if a > b {
	println('${a} > ${b}')
} else {
	println('${a} == ${b}')
}
```

As instruções `if` são bem diretas e parecidas com as da maioria das linguagens. Ao contrário
de outras linguagens no estilo C, não há parênteses em volta da condição, e as chaves são
sempre obrigatórias. A condição não pode começar com outro `if`, nem mesmo entre parênteses:
guarde antes o resultado da expressão `if` interna numa variável. Quando a condição começa com
uma expressão `match`, os parênteses em volta da condição são obrigatórios, por exemplo
`if (match enabled { true { false } else { true } }) { ... }`.

### Expressões `if` {#if-expressions}
Ao contrário do C, o V não tem operador ternário, que permitiria escrever `x = c ? 1 : 2` .
Em vez disso, ele permite usar o `if` como
expressão, o que é um pouco mais longo, mas também mais claro de ler. A tradução direta em V
da construção ternária acima, supondo que `c` seja uma
condição booleana, é: `x = if c { 1 } else { 2 }`.

Outro exemplo:
```v
num := 777
s := if num % 2 == 0 { 'even' } else { 'odd' }
println(s)
// "odd"
```

Você pode usar várias instruções em cada ramo de uma expressão `if`, seguidas de um valor
final, que vira o valor da expressão `if` inteira quando esse ramo é o escolhido:
```v
n := arguments().len
x := if n > 2 {
	dump(arguments())
	42
} else {
	println('something else')
	100
}
dump(x)
```

Uma expressão `if` que combina um valor byte com literais de caractere que cabem num byte mantém
o tipo byte. Por exemplo, ``name.bytes().map(if it == `-` { `_` } else { it })`` produz `[]u8`,
então o resultado aceita `.bytestr()`. Literais mais largos e valores rune explícitos mantêm o
tipo rune.

Ao comparar um valor de enum com uma expressão `if` ou `match` usando `==` ou `!=`,
o operando enum define o tipo dos valores abreviados, como `.red`, nos ramos.
Isso funciona com o operando enum em qualquer um dos lados da comparação.
Valores locais dos ramos mantêm os tipos declarados; enums de tipos diferentes não podem ser
comparados assim.

Acrescentar uma expressão `if` ou `match` a um array de enums também define o tipo do elemento
para os valores abreviados nos ramos. Todo ramo precisa produzir um valor de enum compatível.

Quando o primeiro ramo tem tipo `?T`, os ramos seguintes podem fornecer `T` ou `none`.
Uma função que retorna `?void` fornece um valor opcional sem conteúdo; ela não pode substituir
`none` num ramo que precisa de `?int` ou de outro option com conteúdo.

Uma expressão `if` ou `match` guardada como valor de função pode combinar funções compatíveis
com `unsafe { nil }`. Variáveis locais dos ramos mantêm os seus tipos: uma variável `voidptr`
não pode ser guardada como valor de função.

### Desempacotar com `if` {#if-unwrapping}
Em qualquer lugar onde você pode usar `or {}`, também pode usar o "desempacotamento com if". Ele
liga o valor desempacotado de uma expressão a uma variável quando essa expressão não é none
nem um erro. Um campo opcional de struct pode ser desempacotado assim mesmo depois de uma
verificação de `none` anterior.

```v
m := {
	'foo': 'bar'
}

// trata chaves que não existem
if v := m['foo'] {
	println(v) // bar
} else {
	println('not found')
}
```

```v
fn res() !int {
	return 42
}

// funções que retornam um tipo result
if v := res() {
	println(v)
}
```

```v
struct User {
	name string
}

arr := [User{'John'}]

// desempacotar com if, atribuindo a uma variável
u_name := if v := arr[0] {
	v.name
} else {
	'Unnamed'
}
println(u_name) // John
```

Use `if mut value := expression { ... }` quando a variável desempacotada precisar ser mutável,
por exemplo para passá-la a um parâmetro `mut`. A variável continua mutável em todo o ramo de
sucesso, inclusive em expressões `if` e em chamadas encadeadas a funções genéricas ou métodos.
Isso vale para option/result, busca em map, busca em array e guardas de recebimento em channel.
Guardas de recebimento em channel usadas como valor também preservam uma expressão `match` no
final de qualquer um dos ramos.

### Verificações de tipo e conversões {#type-checks-and-casts}

Você pode verificar o tipo atual de um sum type com `is` e com a sua forma negada, `!is`.

Repare que o tipo declarado da variável continua sendo o próprio sum type. No exemplo abaixo, `x`
tem o tipo estático `Alphabet`, embora o valor que ela guarda seja um `Abc`. Dentro de uma
verificação `is` (ou de um ramo de `match`), o compilador faz automaticamente um *smart cast*
(conversão inteligente) de `x` para a variante encontrada, então dentro desse bloco `x` tem o
tipo estático `Abc` e você pode acessar os seus campos diretamente e com segurança, sem escrever
uma conversão `as` explícita.

Você pode fazer isso num `if`:

```v cgen
struct Abc {
	val string
}

struct Xyz {
	foo string
}

type Alphabet = Abc | Xyz

x := Alphabet(Abc{'test'}) // sum type
if x is Abc {
	// x é convertido automaticamente para Abc e pode ser usado aqui
	println(x)
}
if x !is Abc {
	println('Not Abc')
}
```

ou com `match`:

```v oksyntax
match x {
	Abc {
		// x é convertido automaticamente para Abc e pode ser usado aqui
		println(x)
	}
	Xyz {
		// x é convertido automaticamente para Xyz e pode ser usado aqui
		println(x)
	}
}
```

Isso também funciona com campos de structs:

```v
struct MyStruct {
	x int
}

struct MyStruct2 {
	y string
}

type MySumType = MyStruct | MyStruct2

struct Abc {
	bar MySumType
}

x := Abc{
	bar: MyStruct{123} // MyStruct é convertida automaticamente para o tipo MySumType
}
if x.bar is MyStruct {
	// x.bar é convertido automaticamente
	println(x.bar)
} else if x.bar is MyStruct2 {
	new_var := x.bar as MyStruct2
	// ... ou você pode usar `as` para fazer a conversão manualmente:
	println(new_var)
}
match x.bar {
	MyStruct {
		// x.bar é convertido automaticamente
		println(x.bar)
	}
	else {}
}
```

Variáveis mutáveis podem mudar, e fazer uma conversão seria inseguro.
Mas às vezes é útil converter o tipo mesmo com a mutabilidade.
Nesses casos, você precisa marcar a expressão com a palavra-chave `mut`
para dizer ao compilador que sabe o que está fazendo.

Funciona assim:

```v oksyntax
mut x := MySumType(MyStruct{123})
if mut x is MyStruct {
	// x é convertido para MyStruct mesmo sendo mutável
	// sem a palavra-chave mut isso não funcionaria
	println(x)
}
// o mesmo com match
match mut x {
	MyStruct {
		// x é convertido para MyStruct mesmo sendo mutável
		// sem a palavra-chave mut isso não funcionaria
		println(x)
	}
}
```

## Match {#match}

Uma expressão match pode retornar vários valores. Um ramo que termina com valores separados por
vírgula pode ser combinado com um ramo que termina numa chamada que retorna os mesmos tipos.

Condições que comparam campos aninhados diferentes continuam sendo casos distintos do match,
mesmo quando os nomes dos campos finais e os operadores de comparação são iguais.

```v
os := 'windows'
print('V is running on ')
match os {
	'darwin' { println('macOS.') }
	'linux' { println('Linux.') }
	else { println(os) }
}
```

Uma instrução match é um jeito mais curto de escrever uma sequência de instruções
`if - else`. Quando um ramo correspondente é encontrado, o bloco de instruções dele é
executado. O ramo else é executado quando nenhum outro ramo corresponde.

```v
number := 2
s := match number {
	1 { 'one' }
	2 { 'two' }
	else { 'many' }
}
```

Uma instrução match também pode ser usada como alternativa a `if - else if - else`:

```v
match true {
	2 > 4 { println('if') }
	3 == 4 { println('else if') }
	2 == 2 { println('else if2') }
	else { println('else') }
}

// deve imprimir 'else if2'
```

ou como alternativa ao `unless`:
[unless do Ruby](https://www.tutorialspoint.com/ruby/ruby_if_else.htm)

```v
match false {
	2 > 4 { println('if') }
	3 == 4 { println('else if') }
	2 == 2 { println('else if2') }
	else { println('else') }
}

// deve imprimir 'if'
```

Uma expressão match retorna o valor da expressão final do ramo correspondente.

Uma expressão `match` pode propagar results com `!` nos seus ramos, inclusive results
que contêm ponteiros para interfaces. O erro de um ramo é propagado pela função que o contém.
Onde se espera um ponteiro para interface, como `&Shape` ou `?&Shape`, os ramos
podem retornar ponteiros para tipos diferentes que implementam essa interface.

Ao deduzir um resultado enum, um valor qualificado no primeiro ramo, como `Color.red`,
define o tipo dos valores abreviados, como `.blue`, nos ramos seguintes.
Isso também vale para valores abreviados entre parênteses e para expressões bit a bit com enums
de flags.

```v
enum Color {
	red
	blue
	green
}

fn is_red_or_blue(c Color) bool {
	return match c {
		.red, .blue { true } // a vírgula serve para testar vários valores
		.green { false }
	}
}
```

Uma instrução match também pode escolher entre as variantes de um `enum`
usando a sintaxe abreviada `.variante`. Um ramo `else` não é permitido
quando os ramos já cobrem todos os casos.

```v
c := `v`
typ := match c {
	`0`...`9` { 'digit' }
	`A`...`Z` { 'uppercase' }
	`a`...`z` { 'lowercase' }
	else { 'other' }
}

println(typ)
// 'lowercase'
```

Um valor `match` atribuído a um sum type pode retornar as suas variantes diretamente, inclusive em
valores de map, em elementos acrescentados a arrays e em campos de structs. Ramos com variantes
diferentes são embrulhados individualmente; ramos numéricos mantêm a promoção numérica de
sempre. Ramos que saem por `return` ou por uma chamada que não retorna não afetam essa
promoção. O armazenamento temporário do match não constrói uma variante do sum type que não
é usada nem avalia os valores padrão dos seus campos.

Uma instrução match também pode escolher entre os tipos variantes de um `sumtype`. Repare que,
nesse caso, o match cobre todos os casos, já que todos os tipos variantes são citados
explicitamente, então não é preciso um ramo `else{}`.

```v nofmt
struct Dog {}
struct Cat {}
struct Veasel {}
type Animal = Dog | Cat | Veasel
a := Animal(Veasel{})
match a {
	Dog { println('Bay') }
	Cat { println('Meow') }
	Veasel { println('Vrrrrr-eeee') } // veja: https://www.youtube.com/watch?v=qTJEDyj2N0Q
}
```

Você também pode usar intervalos como padrões do `match`. Se o valor estiver dentro do intervalo
de um ramo, esse ramo é executado.

Repare que os intervalos usam `...` (três pontos) e não `..` (dois pontos). Isso
acontece porque o intervalo *inclui* o último elemento, em vez de excluí-lo
(como fazem os intervalos com `..`). Usar `..` num ramo de match dá erro.

```v
const start = 1

const end = 10

c := 2
num := match c {
	start...end {
		1000
	}
	else {
		0
	}
}

println(num)
// 1000
```

Constantes também podem ser usadas nas expressões de intervalo dos ramos.

> [!NOTE]
> `match` como expressão não pode ser usado em laços `for` nem em instruções `if`.

## Operador in {#in-operator}

`in` permite verificar se um array ou um map contém um elemento.
Para o contrário, use `!in`.

```v
nums := [1, 2, 3]
println(1 in nums) // true
println(4 !in nums) // true
```

> [!NOTE]
> Num map, `in` verifica se ele contém uma chave, não um valor.

```v
m := {
	'one': 1
	'two': 2
}

println('one' in m) // true
println('three' !in m) // true
```

Ele também ajuda a escrever expressões booleanas mais claras e compactas:

```v
enum Token {
	plus
	minus
	div
	mult
}

struct Parser {
	token Token
}

parser := Parser{}
if parser.token == .plus || parser.token == .minus || parser.token == .div || parser.token == .mult {
	// ...
}
if parser.token in [.plus, .minus, .div, .mult] {
	// ...
}
```

O V otimiza essas expressões, então as duas instruções `if` acima produzem o mesmo código de
máquina, e nenhum array é criado.

## Laço for {#for-loop}

O V tem uma só palavra-chave de laço: `for`, com várias formas.

### `for`/`in` {#forin}

Esta é a forma mais comum. Você pode usá-la com um array, um map ou um intervalo numérico. A
`{` que abre o corpo do laço pode ficar na linha seguinte ao iterável ou ao intervalo.

#### `for` em arrays {#array-for}

```v
numbers := [1, 2, 3, 4, 5]
for num in numbers {
	println(num)
}
names := ['Sam', 'Peter']
for i, name in names {
	println('${i}) ${name}')
	// Saída: 0) Sam
	//        1) Peter
}
```

A forma `for value in arr` serve para percorrer os elementos de um array.
Se precisar do índice, use a forma alternativa `for index, value in arr`.

Repare que o valor é somente leitura. Se precisar modificar o array durante o laço, declare o
elemento como mutável:

```v
mut numbers := [0, 1, 2]
for mut num in numbers {
	num++
}
println(numbers) // [1, 2, 3]
```

Por padrão, os elementos do array são pegos por valor. Se precisar deles por
referência, use `&` no array que você vai percorrer:

```v
struct User {
	name string
}

users := [User{
	name: 'someuserwow99'
}, User{
	name: 'visgod'
}]
// repare em `&users`: é assim que se recebe uma referência para os elementos do array
for user in &users {
	// algumas operações com `user`
}
```

O mesmo vale para maps.

Quando um identificador é só um sublinhado, ele é ignorado.

#### Iteradores próprios {#custom-iterators}

Tipos que implementam um método `next` que retorna um `Option` podem ser percorridos
com um laço `for`.

```v
struct SquareIterator {
	arr []int
mut:
	idx int
}

fn (mut iter SquareIterator) next() ?int {
	if iter.idx >= iter.arr.len {
		return none
	}
	defer {
		iter.idx++
	}
	return iter.arr[iter.idx] * iter.arr[iter.idx]
}

nums := [1, 2, 3, 4, 5]
iter := SquareIterator{
	arr: nums
}
for squared in iter {
	println(squared)
}
```

O código acima imprime:

```
1
4
9
16
25
```

#### `for` em maps {#map-for}

```v
m := {
	'one': 1
	'two': 2
}
for key, value in m {
	println('${key} -> ${value}')
	// Saída: one -> 1
	//        two -> 2
}
```

O valor mutável de um laço sobre map continua tendo o tipo do elemento do map. Atribuí-lo a uma
entrada do map copia esse elemento, inclusive quando o tipo struct dele vem de outro módulo. Ao
percorrer uma referência a um map (`for key, value in &m`), valores de tipos de elemento comuns
são ponteiros para as suas entradas. Atribuir um deles a outra variável preserva a referência à
mesma entrada. Se o elemento do map já for um ponteiro ou um option, o valor do laço mantém esse
tipo de elemento. Um ponteiro para um array ou map aninhado continua sendo um contêiner de
referência quando percorrido de novo, inclusive entre parênteses ou capturado por uma closure.
Valores de map que são arrays fixos também se referem ao armazenamento da sua entrada, então
mudanças feitas pela referência atualizam o valor no map. A referência a uma entrada enum pode
ser comparada com um valor enum usando `==` ou `!=`, inclusive valores abreviados como `.on`. A
comparação lê o valor enum referenciado; comparar dois ponteiros de enum continua comparando os
seus endereços. Apelidos de ponteiros para arrays e maps preservam essa semântica de referência,
inclusive a troca do ponteiro. Parênteses em volta de um contêiner map mutável não mudam se
atribuir ao valor do laço atualiza a sua entrada. Parâmetros de map mutáveis, incluindo
parâmetros de ponteiro explícitos (`mut m &map[K]V`), mantêm a iteração comum por valor. Um
valor de laço mutável grava diretamente na entrada do map. Um argumento de laço mutável que é
ponteiro pode trocar o ponteiro guardado, inclusive entre parênteses, enquanto um argumento struct
mutável atualiza a struct apontada.

A chave ou o valor pode ser ignorado usando um único sublinhado como identificador.

```v
m := {
	'one': 1
	'two': 2
}
// percorre as chaves
for key, _ in m {
	println(key)
	// Saída: one
	//        two
}
// percorre os valores
for _, value in m {
	println(value)
	// Saída: 1
	//        2
}
```

#### `for` com intervalo {#range-for}

```v
// Imprime '01234'
for i in 0 .. 5 {
	print(i)
}
```

`low..high` é um intervalo *exclusivo*, que representa todos os valores
de `low` até `high`, *sem incluir* `high`.

> [!NOTE]
> Essa notação de intervalo exclusivo e a contagem de índices a partir de zero seguem
> princípios de
consistência lógica e de redução de erros. Como Edsger W. Dijkstra explica em "Why Numbering
Should Start at Zero"
([EWD831](https://www.cs.utexas.edu/users/EWD/transcriptions/EWD08xx/EWD831.html), em inglês),
começar os índices em zero alinha o índice com a quantidade de elementos que vêm antes na
sequência, o que simplifica o tratamento e reduz erros, principalmente com subsequências
vizinhas. Essa abordagem lógica e eficiente orienta o design da linguagem, priorizando a clareza e
reduzindo a confusão na programação.

### `for` com condição {#condition-for}

```v
mut sum := 0
mut i := 0
for i <= 100 {
	sum += i
	i++
}
println(sum) // "5050"
```

Esta forma do laço é parecida com o `while` de outras linguagens.
O laço para quando a condição booleana dá falso.
De novo, não há parênteses em volta da condição, e as chaves são sempre obrigatórias.

### `for` sem nada {#bare-for}

```v
mut num := 0
for {
	num += 2
	if num >= 10 {
		break
	}
}
println(num) // "10"
```

A condição pode ser omitida, o que resulta num laço infinito.

### `for` no estilo C {#c-for}

```v
for i := 0; i < 10; i += 2 {
	// Não imprime o 6
	if i == 6 {
		continue
	}
	println(i)
}
```

Por fim, há o laço `for` tradicional no estilo C. Ele é mais seguro que a forma `while`,
porque nesta é fácil esquecer de atualizar o contador e ficar
preso num laço infinito.

Aqui `i` não precisa ser declarado com `mut`, porque ele é sempre mutável por definição.

### break e continue com rótulo {#labelled-break--continue}

`break` e `continue` controlam, por padrão, o laço `for` mais interno. Você também pode usar
`break` e `continue` seguidos de um rótulo para se referir a um laço `for` mais externo:

```v
outer: for i := 4; true; i++ {
	println(i)
	for {
		if i < 7 {
			continue outer
		} else {
			break outer
		}
	}
}
```

O rótulo precisa vir imediatamente antes do laço externo.
Um laço com rótulo pode percorrer o resultado de um `filter` ou `map`; `break` e `continue`
se referem a esse laço depois que o seu iterável foi avaliado.
O código acima imprime:

```
4
5
6
7
```

## Defer {#defer}

Uma instrução `defer {}` adia a execução do bloco de instruções
até o fim do escopo em que o defer está. É um recurso prático
que permite agrupar ações relacionadas (obter acesso a um recurso
e limpá-lo/liberá-lo quando terminar) bem próximas uma da outra, em vez
de espalhá-las por várias linhas de código que podem ficar bem distantes.

O corpo de um `defer` herda o contexto `unsafe` em que foi escrito, inclusive corpos de `defer(fn)`
que rodam depois, fora desse bloco. Ele também pode conter o seu próprio bloco `unsafe`
explícito. Um bloco `unsafe` num `return` posterior não torna inseguro um `defer` seguro
declarado antes.

```v
import os

fn read_log() ! {
	mut ok := false
	mut f := os.open('log.txt')!
	defer { f.close() }
	// ...
	if !ok {
		// ...
		// a instrução defer é chamada aqui, e o arquivo é fechado
		return
	}
	// ...
	// a instrução defer também é chamada aqui, e o arquivo é fechado
}
```

Se a função retorna um valor, o bloco `defer` é executado *depois* que a expressão
do return é avaliada:

```v
import os

enum State {
	normal
	write_log
	return_error
}

// grava o arquivo de log e retorna o número de bytes gravados

fn write_log(s State) !int {
	mut f := os.create('log.txt')!
	defer {
		f.close()
	}
	if s == .write_log {
		// `f.close()` é chamado depois que `f.write()` foi
		// executado, mas antes que `write_log()` finalmente retorne
		// o número de bytes gravados para `main()`
		return f.writeln('This is a log file')
	} else if s == .return_error {
		// o arquivo é fechado depois que a função `error()`
		// retornou - então a mensagem de erro ainda o mostra
		// como aberto
		return error('nothing written; file open: ${f.is_opened}')
	}
	// o arquivo também é fechado aqui
	return 0
}

fn main() {
	n := write_log(.return_error) or {
		println('Error: ${err}')
		0
	}
	println('${n} bytes written')
}
```

Para acessar o resultado da função dentro de um bloco `defer`, use a expressão `$res()`.
`$res()` só é usada quando um único valor é retornado; com vários valores de retorno, use
`$res(idx)`, com o índice.

```v ignore
fn (mut app App) auth_middleware() bool {
	defer {
		if !$res() {
			app.response.status_code = 401
			app.response.body = 'Unauthorized'
		}
	}
	header := app.get_header('Authorization')
	if header == '' {
		return false
	}
	return true
}

fn (mut app App) auth_with_user_middleware() (bool, string) {
	defer {
		if !$res(0) {
			app.response.status_code = 401
			app.response.body = 'Unauthorized'
		} else {
			app.user = $res(1)
		}
	}
	header := app.get_header('Authorization')
	if header == '' {
		return false, ''
	}
	return true, 'TestUser'
}
```

### defer dentro de laços: {#defer-in-loop-scopes}
O defer também pode ser usado dentro de laços, e a instrução adiada é executada uma vez em
cada iteração. Você também pode ter várias instruções defer no mesmo escopo; nesse caso,
elas são executadas na ordem inversa em que aparecem no código-fonte:
```v
fn main() {
	defer { println('Program finish.') }
	println('Loop start.')
	for i in 1 .. 4 {
		defer { println('Deferred execution for ${i}. Defer 1.') }
		defer { println('Deferred execution for ${i}. Defer 2.') }
		defer { println('Deferred execution for ${i}. Defer 3.') }
		println('Loop iteration: ${i}')
	}
	println('Loop done.')
}
```

O exemplo imprime isto:
```txt
Loop start.
Loop iteration: 1
Deferred execution for 1. Defer 3.
Deferred execution for 1. Defer 2.
Deferred execution for 1. Defer 1.
Loop iteration: 2
Deferred execution for 2. Defer 3.
Deferred execution for 2. Defer 2.
Deferred execution for 2. Defer 1.
Loop iteration: 3
Deferred execution for 3. Defer 3.
Deferred execution for 3. Defer 2.
Deferred execution for 3. Defer 1.
Loop done.
Program finish.
```

### defer(fn) {} {#deferfn-}

Repare que, na maioria dos exemplos acima, a instrução `defer{}` estava diretamente no escopo de
uma função, então foi executada quando a própria função retornou. Às vezes você precisa
adiar uma instrução para rodar bem no fim da função (como acima), mesmo estando num escopo
interno (dentro de um `if` ou de um `for`).

Para esses casos mais raros, use `defer(fn) {}` em vez de só `defer {}`.

### Recuperar-se de um panic {#recovering-from-panics}

Num programa que chama `recover()`, um `panic` executa os blocos `defer` pendentes de
todas as funções da pilha, do mais recente para o mais antigo. Chamar `recover()` diretamente num
desses blocos interrompe o `panic` e retorna a sua mensagem. A função que
adiou o bloco então executa os seus outros blocos adiados e retorna normalmente,
com o valor zero do seu tipo de resultado. O próprio `recover()` funciona como o `recover`
do Go.

```v
fn parse_age(s string) int {
	defer {
		if msg := recover() {
			eprintln('invalid age ${s}: ${msg}')
		}
	}
	age := s.int()
	if age < 0 {
		panic('negative age')
	}
	return age
}

fn main() {
	println(parse_age('42')) // 42
	println(parse_age('-1')) // 0, depois de imprimir `invalid age -1: negative age`
}
```

`recover()` retorna `none` quando não há `panic`, e quando não é chamado diretamente num bloco
adiado que roda por causa do `panic` (por exemplo, numa função que esse bloco chama). Um bloco
também pode executar código de limpeza sem chamar `recover()`: nesse caso o `panic` segue para
quem chamou e, se ninguém o recuperar, o programa imprime a mensagem e termina depois que todos os
blocos adiados rodaram. Erros de execução que causam `panic`, como um índice de array fora do
intervalo, também podem ser recuperados. Sinais, como uma falha de segmentação, não podem.

Qualquer chamada a `recover()` que `main` consiga alcançar conta, mesmo uma num ramo que
nunca é executado. Com `-no-skip-unused`, uma chamada assim numa função que ninguém chama
também conta. Num programa sem nenhuma, um `panic` não executa blocos adiados: o
programa imprime a mensagem e termina.

## Goto {#goto}

O V permite saltar incondicionalmente para um rótulo com `goto`. O rótulo precisa estar
na mesma função que a instrução `goto`. Um programa pode dar `goto` para um rótulo fora
do escopo atual ou mais interno que ele. O `goto` permite pular a inicialização de variáveis ou
voltar para código que acessa memória já liberada, por isso ele exige
`unsafe`.

```v ignore
if x {
	// ...
	if y {
		unsafe {
			goto my_label
		}
	}
	// ...
}
my_label:
```

Evite o `goto`, principalmente quando dá para usar `for` no lugar.
[break/continue com rótulo](#labelled-break--continue) servem para sair de
um laço aninhado e não correm o risco de violar a segurança de memória.
