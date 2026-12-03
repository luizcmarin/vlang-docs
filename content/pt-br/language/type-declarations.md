+++
title = "Declarações de tipos"
source = "docs.md#type-declarations"
translation_of_hash = "e761e191d8fde618"
+++

# Declarações de tipos {#type-declarations}

## Apelidos de tipos {#type-aliases}

Para definir um novo tipo `NewType` como apelido de `ExistingType`,
escreva `type NewType = ExistingType`.<br/>
Este é um caso especial de declaração de [sum type](#sum-types).

Métodos declarados num apelido de array fixo mantêm esse apelido como receptor, inclusive
métodos cujos nomes coincidem com métodos embutidos de array.

Apelidos de enum guardados em campos de struct aceitam `.str()` e interpolação usando o nome do
valor do enum. Apelidos também herdam métodos `.str()` próprios, inclusive depois de
desempacotar um valor de apelido opcional.

Apelidos numéricos usam as conversões comuns na inicialização:

```v
type Decimal = f64

amount := Decimal(0.0)
```

## Enums {#enums}

Constantes de enum do C podem inicializar membros de enum do V por meio de `C.name`, inclusive
nomes C em minúsculas. Os inicializadores de enums de flags indicam posições de bits e precisam
ser conhecidos pelo compilador V em tempo de compilação; conversões para inteiro de valores de
enum do V conhecidos podem fornecer essas posições; constantes de enum do C não podem.

Os métodos de um enum comum mantêm as suas definições mesmo quando outro módulo declara um
enum de flags com o mesmo nome de tipo.

Um enum é um grupo de valores inteiros constantes, cada um com o seu nome,
cujos valores começam em 0 e aumentam de 1 em 1 para cada nome listado.
Por exemplo:
```v
enum Color as u8 {
	red   // o valor inicial padrão é 0
	green // o valor é incrementado automaticamente para 1
	blue  // o valor final agora é 2
}

mut color := Color.red
// O V sabe que `color` é um `Color`. Não é preciso usar `color = Color.green` aqui.
color = .green
println(color) // "green"
match color {
	.red { println('the color was red') }
	.green { println('the color was green') }
	.blue { println('the color was blue') }
}

println(int(color)) // imprime 1
```

O tipo do enum pode ser qualquer tipo inteiro, mas pode ser omitido se for `int`: `enum Color {`.
Quando um campo de struct espera um enum, o seu valor pode usar a forma curta `.campo`, inclusive
entre parênteses num argumento de chamada com struct omitida.

Um nome de enum ou apelido não qualificado no valor padrão de um campo de struct é resolvido no
módulo da struct. Um enum de mesmo nome no módulo que importa não muda esse valor padrão,
inclusive em arrays fixos.

Um match sobre enum precisa cobrir todos os casos ou ter um ramo `else`.
Isso garante que, se um novo campo for acrescentado ao enum, ele será tratado em todo o código.

Campos de enum podem reaproveitar palavras reservadas:

O escape `@` também é aceito em referências a membros qualificadas e abreviadas, inclusive em
comparações, atribuições, valores padrão de structs, ramos de `match` e expressões inteiras
constantes. Essas referências também funcionam com o backend eval, com a forma abreviada em
qualquer lado de uma comparação. Inicializadores de enum podem se referir a membros anteriores
com nome de palavra-chave, por exemplo `next = int(Kind.@struct) + 1`. Declarações exatas têm
prioridade: se `none` e `@none` forem declarados, eles mantêm valores e cobertura de match
distintos.

```v
enum Color {
	none
	red
	green
	blue
}

color := Color.none
println(color)
```

Inteiros podem ser atribuídos aos campos de enum.

```v
enum Grocery {
	apple
	orange = 5
	pear
}

g1 := int(Grocery.apple)
g2 := int(Grocery.orange)
g3 := int(Grocery.pear)
println('Grocery IDs: ${g1}, ${g2}, ${g3}')
```

Saída: `Grocery IDs: 0, 5, 6`.

Blocos `$if` de tempo de compilação também podem ser usados dentro do corpo de enums, para
incluir campos condicionalmente.

```v nofmt
enum Feature {
	base
	$if beta ? {
		beta_extension
	}
}
```

Operações não são permitidas em variáveis enum; elas precisam ser convertidas explicitamente
para `int`.

Enums podem ter métodos, assim como structs.

```v
enum Cycle {
	one
	two
	three
}

fn (c Cycle) next() Cycle {
	match c {
		.one {
			return .two
		}
		.two {
			return .three
		}
		.three {
			return .one
		}
	}
}

mut c := Cycle.one
for _ in 0 .. 10 {
	println(c)
	c = c.next()
}
```

Saída:

```
one
two
three
one
two
three
one
two
three
one
```

Enums podem ser criados a partir de um valor string ou inteiro e convertidos em string.

`Enum.from(value)` retorna um Result. Ele pode ser repassado diretamente por uma função que
retorna `!Enum`, preservando o valor do enum em caso de sucesso e o erro de conversão em caso de
falha.

```v
enum Cycle {
	one
	two = 2
	three
}

// Cria um enum a partir de um valor
println(Cycle.from(10) or { Cycle.three })
println(Cycle.from('two')!)

// Converte um valor de enum em string
println(Cycle.one.str())
```

Saída:

```
three
two
one
```

## Tipos de função {#function-types}

Você pode usar apelidos de tipo para dar nome a assinaturas de função específicas, por
exemplo:

```v
type Filter = fn (string) string
```

Assinaturas de função podem incluir arrays de tamanho fixo, ponteiros para arrays de tamanho fixo
e outros tipos de função. Arrays de enums com tipo base explícito mantêm o tipo do elemento
nessas assinaturas. Isso também vale para tipos de retorno option e result de callbacks.

Funciona como qualquer outro tipo; por exemplo, uma função pode receber um
argumento de um tipo de função:

```v
type Filter = fn (string) string

fn filter(s string, f Filter) string {
	return f(s)
}
```

O V tem duck typing, então as funções não precisam declarar compatibilidade com
um tipo de função; basta que sejam compatíveis:

```v
fn uppercase(s string) string {
	return s.to_upper()
}

// agora `uppercase` pode ser usada em qualquer lugar onde se espera um Filter
```

Funções compatíveis também podem ser convertidas explicitamente para um tipo de função:

```v oksyntax
my_filter := Filter(uppercase)
```

A conversão aqui é só informativa: de novo, pelo duck typing, o
tipo resultante é o mesmo sem a conversão explícita:

```v oksyntax
my_filter := uppercase
```

Você pode passar a função atribuída como argumento:

```v oksyntax
println(filter('Hello world', my_filter)) // imprime `HELLO WORLD`
```

E, claro, também poderia passá-la diretamente, sem usar uma
variável local:

```v oksyntax
println(filter('Hello world', uppercase))
```

E isso também funciona com funções anônimas:

```v oksyntax
println(filter('Hello world', fn (s string) string {
	return s.to_upper()
}))
```

Veja o [exemplo completo aqui](https://github.com/vlang/v/tree/master/examples/function_types.v).

## Interfaces {#interfaces}

Um apelido de interface mutável pode usar `mut value as OtherInterface` quando a origem é
mutável. Um valor de interface restringido pode ser convertido para uma leitura escalar imediata
que só lê campos. Testes de tipo unidos por `||` não restringem o valor no ramo verdadeiro; eles
não exigem `mut`, a menos que uma condição aninhada restrinja o valor. Uma guarda de tipo
negativa cujo corpo sai da função também restringe o valor depois da guarda e exige `mut`.

Converter um ponteiro para uma interface pode ser usado diretamente como receptor de um método que
retorna vários valores. Os campos de dados da interface mantêm os seus tipos individuais durante
a conversão.

Uma conversão explícita como `pkg.Interface(value)` usa a interface do módulo em que ela foi
declarada, mesmo que outro módulo importado defina um sum type com o mesmo nome. Apelidos de
import e imports seletivos mantêm essa identidade de tipo.

```v
// interface-example.1
struct Dog {
	breed string
}

fn (d Dog) speak() string {
	return 'woof'
}

struct Cat {
	breed string
}

fn (c Cat) speak() string {
	return 'meow'
}

// ao contrário do Go, mas como no TypeScript, as interfaces do V podem definir campos e métodos.
interface Speaker {
	breed string
	speak() string
}

fn main() {
	dog := Dog{'Leonberger'}
	cat := Cat{'Siamese'}

	mut arr := []Speaker{}
	arr << dog
	arr << cat
	for item in arr {
		println('a ${item.breed} says: ${item.speak()}')
	}
}
```

### Implementar uma interface {#implement-an-interface}

Um tipo implementa uma interface implementando os seus métodos e campos. Tamanhos de array fixo
equivalentes nas assinaturas de métodos podem usar expressões constantes diferentes. Parâmetros
de dados de usuário de callbacks podem usar `voidptr` ou um tipo de ponteiro concreto. O valor
padrão de um campo de interface pode ser um ponteiro para um tipo que implementa a interface.
Campos de array fixo são aceitos ao converter um ponteiro para uma interface com `I(value)` ou
`&I(value)`. Campos mutáveis continuam se referindo aos campos do objeto concreto.

Uma interface pode ter uma seção `mut:`. Os tipos que a implementam precisam
ter um receptor `mut` nos métodos declarados na seção `mut:`
da interface.

```v
// interface-example.2
module main

interface Foo {
	write(string) string
}

// => a assinatura do método de um tipo que implementa a interface Foo deve ser:
// `fn (s Type) write(a string) string`

interface Bar {
mut:
	write(string) string
}

// => a assinatura do método de um tipo que implementa a interface Bar deve ser:
// `fn (mut s Type) write(a string) string`

struct MyStruct {}

// MyStruct implementa a interface Foo, mas *não* a interface Bar
fn (s MyStruct) write(a string) string {
	return a
}

fn main() {
	s1 := MyStruct{}
	fn1(s1)
	// fn2(s1) -> erro de compilação, porque MyStruct não implementa Bar
}

fn fn1(s Foo) {
	println(s.write('Foo'))
}

// fn fn2(s Bar) { // não corresponde
//      println(s.write('Foo'))
// }
```

Existe uma palavra-chave **opcional**, `implements`, para declarar explicitamente
a intenção; ela vale para declarações de `struct`.

```v
struct PathError implements IError {
	Error
	path string
}

fn (err PathError) msg() string {
	return 'Failed to open path: ${err.path}'
}

fn try_open(path string) ! {
	return PathError{
		path: path
	}
}

fn main() {
	try_open('/tmp') or { panic(err) }
}
```

### Converter uma interface {#casting-an-interface}

Podemos testar o tipo concreto por trás de uma interface com os operadores de conversão
dinâmica.
> [!NOTE]
> Neste exemplo, a conversão dinâmica transforma a variável `s` num ponteiro dentro das
> instruções `if`:

```v oksyntax
// interface-example.3 (continuação de interface-example.1)
interface Something {}

fn announce(s Something) {
	if s is Dog {
		println('a ${s.breed} dog') // `s` é convertido automaticamente para `Dog` (smart cast)
	} else if s is Cat {
		println('a cat speaks ${s.speak()}')
	} else {
		println('something else')
	}
}

fn main() {
	dog := Dog{'Leonberger'}
	cat := Cat{'Siamese'}
	announce(dog)
	announce(cat)
}
```

Fazer smart cast de um valor de interface para `T` também significa que a variável convertida tem
o tipo `&T` dentro desse ramo. Isso importa ao retornar o valor de uma função genérica:

```v oksyntax
fn get_component[T](entity Entity) !T {
	for component in entity.components {
		if component is T {
			return *component
		}
	}
	return error('Entity does not have component')
}
```

Se quiser retornar o próprio ponteiro convertido, use `!&T` como tipo de retorno.

Depois que uma interface opcional passa por uma verificação `!= none`, uma conversão insegura
como `unsafe { &T(value) }` usa o valor de interface desempacotado.

Acrescentar um valor convertido com smart cast a um array do seu tipo de interface original
preserva o valor de interface completo. Tanto `animals << animal` quanto
`animals << Animal(animal)` mantêm o tipo concreto e permitem chamar métodos da interface no
elemento acrescentado.

```v
// interface-example.4
interface IFoo {
	foo()
}

interface IBar {
	bar()
}

// implementa só IFoo
struct SFoo {}

fn (sf SFoo) foo() {}

// implementa IFoo e IBar
struct SFooBar {}

fn (sfb SFooBar) foo() {}

fn (sfb SFooBar) bar() {
	dump('This implements IBar')
}

fn main() {
	mut arr := []IFoo{}
	arr << SFoo{}
	arr << SFooBar{}

	for a in arr {
		dump(a)
		// Para executar as instâncias que implementam IBar.
		if a is IBar {
			a.bar()
		}
	}
}
```

Um teste contra outra interface verifica o tipo do valor guardado em tempo de execução. Ele
compila mesmo quando nenhum tipo implementa as duas interfaces; nesse caso, o resultado é sempre
`false`. Converter com `a as IBar` causa `panic` quando o valor guardado não implementa `IBar`.

Para mais informações, veja [Conversões dinâmicas](#dynamic-casts).

### Métodos definidos na interface {#interface-method-definitions}

Também ao contrário do Go, uma interface pode ter os seus próprios métodos, assim como
as structs têm os delas. Esses "métodos da interface" não precisam
ser implementados pelas structs que implementam a interface.
Eles são só um jeito prático de escrever `i.some_function()` em vez de
`some_function(i)`, assim como os métodos de struct podem ser vistos como
uma forma prática de escrever `s.xyz()` em vez de `xyz(s)`.

Uma chamada imediata e somente leitura de um método de interface sobre um valor convertido com
smart cast pode retornar um escalar, inclusive `char`, `rune`, `int`, `uint` ou um enum.

Métodos com receptor também ficam disponíveis por meio de interfaces embutidas. Um método com
receptor mutável atualiza os campos mutáveis do objeto concreto, inclusive quando chamado por
meio de um ponteiro de interface ou de vários níveis de interfaces embutidas.

> [!NOTE]
> Este recurso NÃO é uma "implementação padrão" como no C#.

Por exemplo, se uma struct `cat` está embrulhada numa interface `a` que
implementou um método com o mesmo nome, `speak`, de um método implementado pela
struct, e você chama `a.speak()`, *só* o método da interface é chamado:

```v
interface Adoptable {}

fn (a Adoptable) speak() string {
	return 'adopt me!'
}

struct Cat {}

fn (c Cat) speak() string {
	return 'meow!'
}

struct Dog {}

fn main() {
	cat := Cat{}
	assert dump(cat.speak()) == 'meow!'

	a := Adoptable(cat)
	assert dump(a.speak()) == 'adopt me!' // chama o `speak` de Adoptable
	if a is Cat {
		// Dentro deste `if`, porém, o V sabe que `a` não é qualquer
		// tipo de Adoptable, mas sim um Cat, então ele usa o
		// `speak` de Cat, e NÃO o `speak` de Adoptable:
		dump(a.speak()) // meow!
	}

	b := Adoptable(Dog{})
	assert dump(b.speak()) == 'adopt me!' // chama o `speak` de Adoptable
	// if b is Dog {
	// 	dump(b.speak()) // error: unknown method or field: Dog.speak
	// }
}
```

### Interface embutida {#embedded-interface}

Interfaces aceitam embutir outras, assim como as structs:

```v
pub interface Reader {
mut:
	read(mut buf []u8) ?int
}

pub interface Writer {
mut:
	write(buf []u8) ?int
}

// ReaderWriter embute Reader e Writer.
// O efeito é o mesmo de copiar e colar todos os
// métodos/campos de Reader e de Writer em
// ReaderWriter.
pub interface ReaderWriter {
	Reader
	Writer
}
```

Um valor de interface convertido com smart cast para uma struct se refere ao objeto concreto
guardado na interface. Ele pode ser desreferenciado para copiar a struct ou retornado por meio de
uma referência à struct. Isso vale para ramos de `match` com um só tipo, e também para smart
casts em `if` e `assert`. Para um padrão de valor como `item is T`, uma função que retorna essa
struct por valor pode copiar o valor convertido diretamente, inclusive em retornos `?T` e `!T` e em
expressões `if`/`match`. Um padrão de ponteiro explícito como `item is &T` exige `*item` para
copiar a struct por valor.

## Sum types {#sum-types}

Mapear uma variante array dentro de um ramo de `match` deduz o tipo do elemento do resultado a
partir do mapeador.

Atribuições a campos comuns de struct também funcionam por meio de elementos de arrays de sum
type, inclusive atribuições compostas depois de filtrar ou converter com smart cast outros
elementos.

Uma instância de sum type pode guardar um valor de vários tipos diferentes. Use a palavra-chave
`type` para declarar um sum type:

```v
struct Moon {}

struct Mars {}

struct Venus {}

type World = Mars | Moon | Venus

sum := World(Moon{})
assert sum.type_name() == 'Moon'
println(sum)
```

O método embutido `type_name` retorna o nome do tipo guardado
no momento.

Você pode construir um sum type diretamente a partir de uma função quando exatamente uma das
suas variantes que são apelidos de função tem a mesma assinatura. Se vários apelidos tiverem a
mesma assinatura, converta antes a função para o apelido desejado. Depois de restringir o sum
type a uma variante de função, use `mut` ao passar um argumento para um parâmetro mutável.

Copiar um sum type copia o valor guardado. Variantes de referência continuam se referindo ao mesmo
objeto.

Por exemplo, depois de `b := a`, mudar um campo escalar de uma variante por valor em `a` deixa `b`
inalterado. Passar um sum type por valor segue a mesma regra. Isso segue o comportamento comum de
cópia do tipo guardado; não clona recursivamente objetos alcançados por referências ou
contêineres.

Referências a um sum type e variantes de referência apontam para armazenamentos diferentes:

| Tipo | Armazenamento referenciado |
| --- | --- |
| `Value` com uma variante `Point` | Um ponto guardado diretamente no sum type |
| `&Value` | O sum type completo, incluindo a variante escolhida |
| `Value` com uma variante `&Point` | Um ponto alocado separadamente do sum type |

Variantes por valor e por referência, incluindo profundidades de referência diferentes, são
variantes distintas. Use o tipo da variante declarada em `is`, `as` e `match`. Uma referência a um
valor escolhido toma emprestado o armazenamento desse conteúdo. Mantenha o sum type que o contém
vivo e com a variante inalterada enquanto usar a referência. Quando uma projeção endereçada vem
de um sum type temporário, o compilador mantém armazenamento para o valor endereçado, inclusive
campos e elementos de array fixo.

Um argumento sum type mutável exige uma variável do tipo sum type: ela pode substituir o sum type
completo por outra variante. Coloque um valor concreto numa variável sum type antes de passá-lo
com `mut`. Dentro de um smart cast mutável, modificar um campo modifica o conteúdo escolhido
nesse sum type. Atribuir `0` a um sum type com variantes inteira e de referência escolhe a
variante inteira, inclusive quando a variante atual é uma referência.

O conteúdo de um sum type precisa ter layout finito. Referências, arrays dinâmicos e maps
quebram ciclos de armazenamento recursivos; campos comuns, options e arrays fixos não. Uma
variante de função guarda uma referência à função, então os seus tipos de parâmetro e de
retorno podem se referir ao sum type que a contém. Essa regra de validade também vale para
declarações de sum types genéricos usadas só como restrições.

Migração de sum types com "caixa" (boxed): um campo recursivo antes escrito como `child Tree`
agora precisa usar indireção, como `child &Tree` ou `children []Tree`. Isso também vale para
ciclos indiretos e mútuos por meio de outras structs ou sum types. Um option `?Tree` continua
guardando o seu conteúdo `Tree` por valor; ele não é um ponteiro que pode ser nulo e não quebra
um ciclo de layout. Use `?&Tree` para uma referência opcional. Um campo `?Tree` fora do grafo de
variantes recursivas continua válido. Erros de layout recursivo mostram o caminho do campo e o
ciclo de tipos embutidos, e sugerem uma referência ou um array dinâmico para quebrá-lo.

Com a [verificação de posse](ownership.md), um sum type que é dono do seu conteúdo pode ser
movido em vez de copiado. Builds com posse e com `-autofree` também acompanham o empréstimo e a
limpeza de variantes de ponteiro, e rejeitam algumas referências locais que escapam. O autofree
usa a análise de tempo de vida compartilhada com a sua política de cópia por compatibilidade.
Builds padrão com GC, sem nenhuma das duas opções, não ativam essas verificações extras.

O [backend FastC](fastc.md), experimental, ainda usa a representação antiga de sum types com
caixa e ainda não fornece cópias independentes das variantes por valor. Use o backend C padrão
para a semântica de valor descrita aqui.

Use referências para campos recursivos, como nesta árvore binária:

```v
// árvore binária em V
struct Empty {}

struct Node {
	value f64
	left  &Tree
	right &Tree
}

type Tree = Empty | Node

// soma os valores de todos os nós

fn sum(tree Tree) f64 {
	return match tree {
		Empty { 0 }
		Node { tree.value + sum(tree.left) + sum(tree.right) }
	}
}

fn main() {
	empty := Tree(Empty{})
	left := Tree(Node{0.2, &empty, &empty})
	leaf := Tree(Node{0.4, &empty, &empty})
	right := Tree(Node{0.3, &empty, &leaf})
	tree := Tree(Node{0.5, &left, &right})
	println(sum(tree)) // 0.2 + 0.3 + 0.4 + 0.5 = 1.4
}
```

### Conversões dinâmicas {#dynamic-casts}

Para verificar se uma instância de sum type guarda um certo tipo, use `sum is Type`.
Para converter um sum type para uma das suas variantes, use `sum as Type`:

```v
struct Moon {}

struct Mars {}

struct Venus {}

type World = Mars | Moon | Venus

fn (m Mars) dust_storm() bool {
	return true
}

fn main() {
	mut w := World(Moon{})
	assert w is Moon
	w = Mars{}
	// use `as` para acessar a instância de Mars
	mars := w as Mars
	if mars.dust_storm() {
		println('bad weather!')
	}
}
```

`as` causa `panic` se `w` não guardar uma instância de `Mars`.
Um jeito mais seguro é usar um smart cast.

### Smart cast (conversão inteligente) {#smart-casting}

```v oksyntax
if w is Mars {
	assert typeof(w).name == 'Mars'
	if w.dust_storm() {
		println('bad weather!')
	}
}
```

`w` tem o tipo `Mars` dentro do corpo da instrução `if`. Isso se chama
*tipagem sensível ao fluxo* (flow-sensitive typing).
Se `w` for um identificador mutável, seria inseguro o compilador fazer o smart cast sem avisar.
Por isso você precisa declarar `mut` antes da expressão `is`:

```v ignore
if mut w is Mars {
	assert typeof(w).name == 'Mars'
	if w.dust_storm() {
		println('bad weather!')
	}
}
```

Caso contrário, `w` manteria o seu tipo original.
> Isso funciona tanto com variáveis simples quanto com expressões complexas como `user.name` e
> `values[i]`. A mesma regra vale para receptores mutáveis de métodos, por exemplo
> `fn (mut w World) fn_name() { for mut w is Mars { ... } }`.

Smart casts também funcionam com expressões indexadas em ramos de `match`:

```v oksyntax
type Entry = int | string

values := [Entry('v')]
match values[0] {
	string {
		assert values[0] == 'v'
	}
	else {
		assert false
	}
}
```

### Match com sum types {#matching-sum-types}

Você também pode usar `match` para descobrir a variante:

```v
struct Moon {}

struct Mars {}

struct Venus {}

type World = Mars | Moon | Venus

fn open_parachutes(n int) {
	println(n)
}

fn land(w World) {
	match w {
		Moon {} // sem atmosfera
		Mars {
			// atmosfera leve
			open_parachutes(3)
		}
		Venus {
			// atmosfera densa
			open_parachutes(1)
		}
	}
}
```

O `match` precisa ter um padrão para cada variante ou ter um ramo `else`.

```v ignore
struct Moon {}
struct Mars {}
struct Venus {}

type World = Moon | Mars | Venus

fn (m Moon) moon_walk() {}
fn (m Mars) shiver() {}
fn (v Venus) sweat() {}

fn pass_time(w World) {
    match w {
        // usando a variável do match sombreada, neste caso `w` (smart cast)
        Moon { w.moon_walk() }
        Mars { w.shiver() }
        else {}
    }
}
```

### Variantes com nome {#named-variants}

Um sum type também pode identificar as suas variantes pelo nome, em vez de pelo tipo. Cada
variante com nome guarda no máximo um conteúdo, então duas variantes podem carregar o mesmo tipo
de conteúdo, e uma variante pode não carregar conteúdo nenhum:

```v
type Expr = IntLit(int) | Count(int) | Str(string) | Void

fn describe(e Expr) string {
	return match e {
		Expr.IntLit(n) { 'literal ${n}' }
		Expr.Count(n) { 'count ${n}' }
		Expr.Str(s) { 'string ${s}' }
		Expr.Void { 'void' }
	}
}

fn main() {
	e := Expr.Count(3)
	println(describe(e)) // count 3
	println(e) // Expr.Count(3)
	println(e is Expr.Count) // true
	println(e == Expr.IntLit(3)) // false
	println(describe(Expr.Void)) // void
}
```

Uma declaração passa a ser com nomes assim que uma variante é escrita como `Name(Type)`. A
partir daí, toda variante é `Name(Type)` ou só `Name`, sem conteúdo, e o nome precisa começar
com maiúscula e ser único no sum type. Os nomes pertencem ao sum type: `Expr.Void` não conflita
com um tipo chamado `Void` nem com uma variante `Void` de outro sum type. Declarações sem nenhuma
variante `Name(Type)` mantêm o significado de sempre, em que cada variante é um tipo.

Os valores são criados com `Expr.Count(3)` e `Expr.Void`. Um ramo de `match` como `Expr.Count(n)`
liga o conteúdo a `n`. Essa ligação é uma cópia imutável do conteúdo; para mudar um valor
num ramo de `match mut`, atribua uma nova variante à variável do match. As ligações de
conteúdo seguem as mesmas regras de redeclaração e de sombreamento de globais das outras
variáveis locais. Um ramo pode listar várias variantes, como `Expr.IntLit, Expr.Count {`, quando
não liga nenhum conteúdo. O `match` precisa cobrir todas as variantes ou ter um ramo `else`, e as
verificações `is`/`!is` também funcionam com variantes: `e is Expr.Void`. Dois valores são
iguais quando guardam a mesma variante e conteúdos iguais.

Os conteúdos podem ter qualquer tipo, inclusive structs, arrays, maps, options e outros sum types,
e um conteúdo pode se referir ao seu próprio sum type, como `Node([]Tree)` em
`type Tree = Leaf(int) | Node([]Tree)`. Um conteúdo com vários valores é escrito como uma
struct: `Rect(Size)`. Sum types genéricos também são aceitos, mas os seus valores precisam de
argumentos de tipo explícitos:

```v
type Opt[T] = Some(T) | Nothing

fn main() {
	a := Opt[int].Some(3)
	b := Opt[int].Nothing
	println(a) // Opt[int].Some(3)
	println(b) // Opt[int].Nothing
	println(a is Opt[int].Some) // true
	match a {
		Opt[int].Some(n) { println(n) } // 3
		Opt[int].Nothing {}
	}
}
```

`$for v in Expr.variants` percorre as variantes com nome; `typeof(v.typ).name` dá os seus
nomes, como `Expr.Count`. Tipos em módulos `@[generated]` também podem usar variantes com nome
quando os seus nomes de tipo começam com letra minúscula ou sublinhado.

## Tipos option/result e tratamento de erros {#optionresult-types-and-error-handling}

Tipos option podem representar um valor ou `none`. Tipos result podem
representar um valor ou um erro retornado por uma função.

Tipos `Option` são declarados colocando `?` antes do nome do tipo: `?Type`.
Tipos `Result` usam `!`: `!Type`.

```v
struct User {
	id   int
	name string
}

struct Repo {
	users []User
}

fn (r Repo) find_user_by_id(id int) !User {
	for user in r.users {
		if user.id == id {
			// O V embrulha isto automaticamente num tipo result ou option
			return user
		}
	}
	return error('User ${id} not found')
}

// Uma versão da função usando option
fn (r Repo) find_user_by_id2(id int) ?User {
	for user in r.users {
		if user.id == id {
			return user
		}
	}
	return none
}

fn main() {
	repo := Repo{
		users: [User{1, 'Andrew'}, User{2, 'Bob'}, User{10, 'Charles'}]
	}
	user := repo.find_user_by_id(10) or { // Tipos option/result precisam ser tratados com blocos `or`
		println(err)
		return
	}
	println(user.id) // "10"
	println(user.name) // "Charles"

	user2 := repo.find_user_by_id2(10) or { return }

	// Para criar uma variável Option diretamente:
	my_optional_int := ?int(none)
	my_optional_string := ?string(none)
	my_optional_user := ?User(none)
}
```

Parâmetros finais do tipo option também podem ser omitidos nas chamadas de função.
Quando não são passados, o V fornece `none`:

```v ignore
fn connect(url string, timeout ?int) {
	actual_timeout := timeout or { 1000 }
	println('${url} -> ${actual_timeout}')
}

fn main() {
	connect('https://vlang.io')
	connect('https://vlang.io', 5000)
}
```

Um Option guarda um valor ou `none`. Ele não tem campo de erro e não pode carregar um erro como
estado de falha. Um Result guarda um valor ou um `IError`. Um `IError` ainda pode ser o conteúdo
comum de um Option, por exemplo `?IError`. Um valor concreto que implementa `IError` também é um
conteúdo de sucesso do Result quando pode ser atribuído ao tipo de conteúdo declarado, inclusive
`!IError` e interfaces compatíveis. Caso contrário, retornar esse valor de uma função Result
produz um erro.

Uma função que retorna só `!` ou `?` não tem conteúdo de sucesso. O seu tipo de retorno é um
Result ou Option de `void`; quem chama continua tratando erros ou ausência com um bloco `or` ou
com propagação.

No backend C, os Options guardam o seu conteúdo diretamente dentro deles. Embrulhar um valor ou
retornar `none` não aloca memória; o próprio conteúdo pode exigir alocação, como no caso de
arrays ou valores de interface. Os Results também guardam o conteúdo diretamente, compartilhando
o armazenamento entre o valor e o erro. A flag de sucesso define qual dos dois é válido. Um
`IError` referencia o seu objeto de erro concreto; `msg()` e `code()` são despachados para esse
objeto. Criar um objeto de erro pode alocar memória.

O trabalho necessário para "promover" uma função a uma função option/result é mínimo:
basta acrescentar `?` ou `!` ao tipo de retorno e retornar `none` ou um erro (respectivamente)
quando algo der errado.

Este é o principal mecanismo de tratamento de erros do V. Os erros continuam sendo valores, como
no Go, mas a vantagem é que eles não podem ficar sem tratamento, e tratá-los é bem menos
verboso. Ao contrário de outras linguagens, o V não trata exceções com blocos
`throw/try/catch`.

O bloco `or` de um Result e uma guarda `if` que falhou ligam `err` ao seu `IError`. Use `err.msg()`
para a mensagem e `err.code()` para o código. O bloco `or` de um Option, ou uma guarda `if` que
falhou sobre um Option, não liga `err`. Qualquer variável externa já existente chamada `err`
mantém o seu significado normal nesses blocos. Use `or { return none }` para propagar a ausência,
ou construa um erro explícito ao converter a ausência numa falha de Result.

```v oksyntax
user := repo.find_user_by_id(7) or {
	println(err) // "User 7 not found"
	return
}
```

Use `err is ...` para comparar erros:
```v oksyntax
import io

x := read() or {
	if err is io.Eof {
		println('end of file')
	}
	return
}
```

Uma variável local `err` declarada num bloco aninhado sombreia a variável de erro implícita do
`or`, inclusive em valores result.

### Options/results ao retornar vários valores {#optionsresults-when-returning-multiple-values}

Uma função só pode retornar um `Option` ou `Result`. É
possível retornar vários valores e ainda assim sinalizar um erro.

```v
fn multi_return(v int) !(int, int) {
	if v < 0 {
		return error('must be positive')
	}
	return v, v * v
}
```

### Tratar options/results {#handling-optionsresults}

Há quatro jeitos de tratar um option/result. O primeiro é
propagar o erro:

```v
import net.http

fn f(url string) !string {
	resp := http.get(url)!
	return resp.body
}
```

`http.get` retorna `!http.Response`. Como `!` vem depois da chamada, o
erro é propagado para quem chamou `f`. Ao usar `?` depois de uma
chamada de função que produz um option, a função que a contém também precisa retornar
um option. Se a propagação de erro for usada na função `main()`,
ela causa `panic`, já que o erro não pode ser propagado
mais adiante.

O corpo de `f` é, na prática, uma versão resumida de:

```v ignore
    resp := http.get(url) or { return err }
    return resp.body
```

--- O segundo jeito é interromper a execução mais cedo:

```v oksyntax
user := repo.find_user_by_id(7) or { return }
```

Aqui você pode chamar `panic()` ou `exit()`, que param a execução do
programa inteiro, ou usar uma instrução de controle de fluxo (`return`, `break`, `continue` etc.)
para sair do bloco atual.

> [!NOTE]
> `break` e `continue` só podem ser usados dentro de um laço `for`.

O V não tem um jeito de "desempacotar" um option à força (como fazem outras linguagens,
por exemplo o `unwrap()` do Rust ou o `!` do Swift). Para isso, use `or { panic(err) }`.

--- O terceiro jeito é fornecer um valor padrão no final do bloco `or`. Em caso de erro, é esse
valor que é atribuído, então ele precisa ter o mesmo tipo do conteúdo do `Option` sendo
tratado.

```v
fn do_something(s string) !string {
	if s == 'foo' {
		return 'foo'
	}
	return error('invalid string')
}

a := do_something('foo') or { 'default' } // a será 'foo'
b := do_something('bar') or { 'default' } // b será 'default'
println(a)
println(b)
```

--- O quarto jeito é usar o desempacotamento com `if`:

```v
import net.http

if resp := http.get('https://google.com') {
	println(resp.body) // resp é um http.Response, não um option
} else {
	println(err)
}
```

Acima, `http.get` retorna um `!http.Response`. `resp` só existe no primeiro
ramo do `if`. `err` só existe no ramo `else`.

## Tipos de erro próprios {#custom-error-types}

O V permite definir tipos de erro próprios por meio da interface `IError`.
A interface exige dois métodos: `msg() string` e `code() int`. Todo tipo que
implementa esses métodos pode ser usado como erro.

Ao definir um tipo de erro próprio, é recomendado embutir a implementação padrão
embutida `Error`. Ela fornece uma implementação padrão vazia para os dois métodos exigidos,
então você só precisa implementar o que realmente precisa, e ela pode ganhar outras funções
utilitárias no futuro.

```v
struct PathError {
	Error
	path string
}

fn (err PathError) msg() string {
	return 'Failed to open path: ${err.path}'
}

fn try_open(path string) ! {
	// O V converte isto automaticamente para IError
	return PathError{
		path: path
	}
}

fn main() {
	try_open('/tmp') or { panic(err) }
}
```

## Generics {#generics}

Violações de privacidade entre módulos que não dependem de parâmetros de tipo são apontadas
mesmo em funções e métodos genéricos que o programa não usa. Acessos que dependem de
parâmetros de tipo são verificados nas instâncias concretas.

Chamadas de métodos genéricos mantêm os módulos em que foram declarados os seus argumentos de
tipo ao escolher o método concreto, inclusive métodos que retornam valores Result ou Option.

Campos omitidos de uma struct genérica usam os valores padrão declarados, inclusive em structs
aninhadas. Isso também vale por meio de apelidos genéricos concretos e de structs importadas; os
valores padrão usam os imports visíveis no arquivo em que foram declarados. Campos de array fixo
inicializam cada elemento com os seus valores padrão genéricos especializados.

Tipos genéricos trazidos para o escopo por um import seletivo mantêm o seu módulo de
declaração quando passados a funções e métodos genéricos de outros módulos. Os seus literais
de struct também deduzem os argumentos de tipo omitidos a partir dos valores dos campos, assim
como fazem os literais qualificados pelo módulo.

Argumentos de tipo mantêm o módulo em que foram declarados quando usados numa struct genérica de
outro módulo, inclusive argumentos dentro de arrays, ponteiros e maps.

Métodos chamados sobre o resultado de uma fábrica genérica mantêm as suas dependências no
programa compilado.

O tipo de um campo acessado diretamente no resultado de uma função genérica é definido pelos
argumentos de tipo concretos, inclusive quando são deduzidos. Por exemplo, se `wrap(3)`
retorna um `Box[int]` com um campo `value` do tipo `int`, `wrap(3).value << 1` dá `6`.

Retornar uma struct genérica como interface genérica mantém os seus métodos concretos,
inclusive quando um argumento de tipo da interface é ele mesmo uma interface genérica.

```v wip

struct Repo[T] {
    db DB
}

struct User {
	id   int
	name string
}

struct Post {
	id   int
	user_id int
	title string
	body string
}

fn new_repo[T](db DB) Repo[T] {
    return Repo[T]{db: db}
}

// Esta é uma função genérica. O V vai gerá-la para cada tipo com que ela for usada.
fn (r Repo[T]) find_by_id(id int) ?T {
    table_name := T.name // neste exemplo, o nome do tipo nos dá o nome da tabela
    return r.db.query_one[T]('select * from ${table_name} where id = ?', id)
}

db := new_db()
users_repo := new_repo[User](db) // retorna Repo[User]
posts_repo := new_repo[Post](db) // retorna Repo[Post]
user := users_repo.find_by_id(1)? // find_by_id[User]
post := posts_repo.find_by_id(1)? // find_by_id[Post]
```

Um método genérico mantém o tipo do seu receptor quando chamado dentro de uma função que
retorna vários valores, inclusive uma tupla Result. O tipo de retorno da função que o contém
não substitui os argumentos do receptor. Isso também vale quando um valor de uma tupla Result é
retornado como interface. Um método genérico especializado explicitamente também pode ser
guardado como valor de função quando o método é promovido de uma struct embutida; o valor fica
ligado a esse receptor embutido.

As consultas de hover e de definição do editor resolvem os parâmetros de tipo genéricos dentro
da sua declaração. Uma declaração posterior que usa um tipo de módulo com o mesmo nome é
resolvida para esse tipo do módulo.

Chamadas genéricas mantêm a identidade dos tipos de quem chama mesmo quando um módulo importado
declara um tipo com o mesmo nome curto. Isso também vale ao percorrer um campo `[]T` de uma struct
genérica: cada variável do laço mantém o tipo concreto do elemento, inclusive apelidos, enums,
interfaces, nomes de módulos e modificadores de ponteiro. Quando uma função genérica importada
constrói uma struct de quem chama, os campos omitidos usam os valores padrão dessa struct,
inclusive campos shared e arrays fixos. Isso vale para literais por valor e no heap e para retornos
Result. Dentro de uma declaração genérica, os seus parâmetros de tipo têm prioridade sobre
tipos concretos de mesmo nome. Uma struct concreta com nome de uma letra ainda pode ser passada
como argumento de tipo genérico.

Hoje as definições de funções genéricas precisam declarar os seus parâmetros de tipo, mas em
versões futuras o V vai deduzir os parâmetros de tipo genéricos a partir de nomes de tipo de uma
letra nos tipos dos parâmetros em tempo de execução. É por isso que as chamadas `find_by_id(1)`
acima podem omitir `[T]`: o argumento receptor `r` na declaração do método usa um tipo genérico
`T`.

Uma função genérica pode ser especializada como valor de função, como em `f := identity[int]`.
Tamanhos de array fixo nos seus parâmetros, inclusive constantes C como `[C.N]int`, não
acrescentam parâmetros de tipo genéricos.

A dedução pelo receptor também funciona entre imports de módulos e apelidos. Os tipos de
receptor declarados são resolvidos no módulo que define o método, então um tipo de quem chama
com o mesmo nome não muda os argumentos de tipo deduzidos. `typeof(call()).name` informa o tipo de
retorno concreto de uma chamada de método genérico deduzida. A dedução também segue receptores
obtidos ao desempacotar um option ou ao propagar um result.

Atribuir uma chamada genérica a uma variável ou campo opcional não torna opcionais os seus
argumentos de tipo deduzidos. Para `fn identity[T](value T) T`, atribuir `identity(3)` a `?int`
deduz `T` como `int` a partir do argumento e depois embrulha o resultado no option de destino. Para
um retorno opcional declarado, como `fn optional[T](value T) ?T`, um destino `?f64` dá o contexto
`f64` a literais numéricos sem tipo; argumentos com tipo continuam definindo o seu próprio tipo.

Chamadas genéricas aninhadas preservam tipos de retorno por referência quando passadas
diretamente a outra chamada genérica, inclusive referências guardadas como valores de map.

Chamadas genéricas variádicas num laço de reflexão de campos deduzem cada argumento escalar ou
array como um elemento. Espalhar um array com `...` deduz o tipo do elemento variádico a partir do
seu conteúdo. Para `fn accept[T](items ...T)`, tanto `accept(1, 2)` quanto `accept(...[1, 2])`
deduzem `T` como `int`. Um parâmetro de tipo separado, ausente dos parâmetros, do tipo de retorno
e das restrições, continua precisando de um argumento de tipo explícito.

Outro exemplo:

```v
fn compare[T](a T, b T) int {
	if a < b {
		return -1
	}
	if a > b {
		return 1
	}
	return 0
}

// compare[int]
println(compare(1, 0)) // Saída: 1
println(compare(1, 1)) //        0
println(compare(1, 2)) //       -1
// compare[string]
println(compare('1', '0')) // Saída: 1
println(compare('1', '1')) //        0
println(compare('1', '2')) //       -1
// compare[f64]
println(compare(1.1, 1.0)) // Saída: 1
println(compare(1.1, 1.1)) //        0
println(compare(1.1, 1.2)) //       -1
```

O V também pode deduzir o tipo de retorno de um callback genérico a partir de um método de
instância não ligado passado como argumento, como `item.call(Item.value)` quando `call[T]` aceita
um callback `fn (mut Item) T`.

A dedução de tipos genéricos também funciona com a abreviação de inicialização de campos em
chamadas aninhadas. Para `struct Box[T] { value T }` e `fn wrap[U](box Box[U]) Box[U]`,
`wrap(value: 42)` deduz `U` como `int`. A struct e a função podem usar nomes de parâmetros
diferentes ou ordenar esses parâmetros de outro jeito.

### Restrições {#constraints}

Um parâmetro de tipo pode indicar, logo depois dele, o que os seus argumentos de tipo precisam
ser: uma interface, que o argumento de tipo implementa; um sum type, ou um apelido de um, cujas
variantes são os tipos que ele aceita; ou uma struct, que aceita essa struct e as structs que a
embutem. Uma chamada é verificada contra a restrição no lugar em que foi escrita, e no corpo um
valor do parâmetro de tipo tem o que a restrição oferece: os membros da interface ou da struct,
ou o que todas as variantes do sum type têm, incluindo operadores. Sum types genéricos aninhados
mantêm as variantes de cada instância concreta. Por exemplo, `Part[int] | Part[string]` aceita
variantes das duas instâncias de `Part[T]`. Restrições de sum types recursivas que ficam
aumentando os seus argumentos de tipo são rejeitadas, em vez de omitir em silêncio as variantes
aninhadas. Instâncias recursivas finitas e apelidos continuam válidos. Módulos citados só por
uma restrição genérica continuam contando como imports usados. Restrições de struct aceitam
caminhos de struct embutida finitos, sem limite de profundidade.

```v
interface Named {
	name string
}

struct User {
	name string
	age  int
}

fn longest[T Named](a T, b T) T {
	return if a.name.len >= b.name.len { a } else { b }
}

type Number = int | f64

fn half[T Number](x T) T {
	return x / 2
}

fn main() {
	println(longest(User{ name: 'ana' }, User{ name: 'leonor' }).name) // leonor
	println(half(7)) // 3
	println(half(1.5)) // 0.75
}
```

`longest(1, 2)` é apontado na chamada: `int` não implementa `Named`. E um corpo
que usasse `a.age` também seria apontado, porque `Named` não declara `age`. Num ramo de
`$if T is f64 {`, `T` é `f64`, e no seu `$else`, o resto do conjunto.

### Padrões estruturados de receptor genérico {#structured-generic-receiver-patterns}

Métodos genéricos podem restringir o seu receptor a uma forma *estruturada* do
tipo embrulhado, e o verificador liga os parâmetros de tipo internos a partir do
receptor concreto.

O caso mais comum é exigir que o tipo embrulhado seja um array dinâmico:

```v
struct Expect[T] {
	value T
}

fn (e Expect[[]T]) first_or(value T) T {
	if e.value.len == 0 {
		return value
	}
	return e.value[0]
}

fn main() {
	a := Expect[[]int]{
		value: [1, 2, 3]
	}
	println(a.first_or(0)) // 1, T é ligado a int

	b := Expect[[]string]{
		value: []string{}
	}
	println(b.first_or('none')) // none, T é ligado a string
}
```

Padrões de array aninhados são casados recursivamente, então `Expect[[][]int]` liga
`T = []int`, e `Expect[[]map[string]int]` liga `T = map[string]int`.

Maps funcionam do mesmo jeito e podem ligar dois parâmetros de uma vez:

```v
struct Expect[T] {
	value T
}

fn (e Expect[map[K]V]) get_or(key K, value V) V {
	if key in e.value {
		return e.value[key]
	}
	return value
}

fn main() {
	m := Expect[map[string]int]{
		value: {
			'a': 1
		}
	}
	println(m.get_or('a', 0)) // 1   (K = string, V = int)
	println(m.get_or('b', -1)) // -1
}
```

`Expect[map[string]map[string]int]` liga `K = string` e
`V = map[string]int`.

Regras:

- `Expect[[]T]` casa com arrays dinâmicos; arrays de tamanho fixo não casam.
- `Expect[map[K]V]` casa com maps.
- Padrões aninhados são casados recursivamente.
- Receptores genéricos simples como `Expect[T]` continuam funcionando, e um método com receptor
  concreto exato (por exemplo `fn (e Expect[[]int]) ...`) tem
  prioridade sobre um padrão estruturado.
- Um marcador repetido precisa ser ligado de forma consistente: `Expect[map[K]K]` sobre
  `Expect[map[string]int]` é rejeitado, porque `K` não pode ser `string`
  e `int` ao mesmo tempo.
- Um `voidptr` cru não pode ser ligado nesses padrões; converta antes para um
  tipo V explícito.
