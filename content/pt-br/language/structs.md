+++
title = "Structs"
source = "docs.md#structs"
translation_of_hash = "02f52bb540d3f2f4"
+++

# Structs {#structs}

Nomes de structs concretas podem ter uma só letra maiúscula, como `M`. Funções podem retornar
essas structs diretamente, como results (`!M`) ou como options (`?M`).

```v
struct Point {
	x int
	y int
}

mut p := Point{
	x: 10
	y: 20
}
println(p.x) // Os campos da struct são acessados com ponto
// Sintaxe posicional alternativa; os valores seguem a ordem de declaração dos campos.
p = Point{10, 20}
assert p.x == 10
```

Campos de structs podem reaproveitar palavras reservadas, inclusive palavras-chave do C como
`bool`:

```v
struct Employee {
	type string
	name string
}

employee := Employee{
	type: 'FTE'
	name: 'John Doe'
}
println(employee.type)
```

## Structs no heap {#heap-structs}

As structs são alocadas na pilha. Para alocar uma struct no heap
e obter uma [referência](references.md) a ela, use o prefixo `&`:

```v
struct Point {
	x int
	y int
}

p := &Point{10, 10}
// Referências usam a mesma sintaxe para acessar campos
println(p.x)
```

O tipo de `p` é `&Point`. É uma [referência](references.md) para `Point`.
Referências são parecidas com os ponteiros do Go e as referências do C++.

```v
struct Foo {
mut:
	x int
}

fa := Foo{1}
mut a := fa
a.x = 2
assert fa.x == 1
assert a.x == 2

// fb := Foo{ 1 }
// mut b := &fb  // error: `fb` is immutable, cannot have a mutable reference to it
// b.x = 2

mut fc := Foo{1}
mut c := &fc
c.x = 2
assert fc.x == 2
assert c.x == 2
println(fc) // Foo{ x: 2 }
println(c) // &Foo{ x: 2 } // Repare no prefixo `&`.
```

veja também [Pilha e heap](../advanced/memory-management.md#stack-and-heap)

## Valores padrão dos campos {#default-field-values}

```v
struct Foo {
	n   int    // n é 0 por padrão
	s   string // s é '' por padrão
	a   []int  // a é `[]int{}` por padrão
	pos int = -1 // valor padrão próprio
}
```

Todos os campos da struct são zerados por padrão na criação da struct. Campos array e map são
alocados. No caso de valores de referência, veja [aqui](structs-with-reference-fields.md).

Também é possível definir valores padrão próprios.

Um campo com nome de palavra-chave pode vir na linha seguinte a um valor padrão:

```v
struct Settings {
	enabled bool = true
	in      string
}
```

A mesma regra vale para valores padrão como expressões `match`, inclusive campos chamados `or`.

## Campos obrigatórios {#required-fields}

```v
struct Foo {
	n int @[required]
}
```

Você pode marcar um campo de struct com o [atributo](attributes.md) `[required]` para dizer ao V
que esse campo precisa ser inicializado ao criar uma instância da struct.

Este exemplo não compila, porque o campo `n` não foi inicializado explicitamente:

```v failcompile
_ = Foo{}
```

<a id='short-struct-initialization-syntax'></a>

## Sintaxe curta de literal de struct {#short-struct-literal-syntax}

Aqui, "curta" significa omitir os nomes dos campos e depender da ordem
dos campos da struct, então `Point{10, 20}` é uma forma mais curta de `Point{x: 10, y: 20}`.

Para tipos struct importados, as duas formas informam um tipo desconhecido pelo seu nome
qualificado e com as mesmas sugestões. Pontos nos valores dos campos não afetam qual nome de tipo
é destacado.

```v
struct Point {
	x int
	y int
}

long_form := Point{
	x: 30
	y: 4
}
short_form := Point{30, 4}
assert short_form == long_form

// Arrays continuam usando `Point{...}` em cada elemento.
// A parte curta é omitir os nomes dos campos, não o nome do tipo struct.
points := [Point{10, 20}, Point{20, 30}, Point{40, 50}]
println(points) // [Point{x: 10, y: 20}, Point{x: 20, y: 30}, Point{x: 40,y: 50}]
```

Quando o tipo esperado já é conhecido, o V também pode omitir totalmente o nome da struct
ao retornar um literal de struct ou ao passar um como argumento de função. Essa é uma
abreviação diferente da sintaxe posicional `Point{10, 20}` acima.

## Sintaxe de atualização de structs {#struct-update-syntax}

O V facilita retornar uma versão modificada de um objeto:

```v
struct User {
	name          string
	age           int
	is_registered bool
}

fn register(u User) User {
	return User{
		...u
		is_registered: true
	}
}

mut user := User{
	name: 'abc'
	age:  23
}
user = register(user)
println(user)
```

Uma atualização de struct também pode espalhar uma struct de outro tipo, quando a origem fornece
campos compatíveis para todos os campos do destino que não foram inicializados explicitamente.
Uma struct embutida pode ser fornecida inicializando explicitamente todos os seus membros pelos
nomes de campo promovidos:

```v
struct Position {
	x int
	y int
}

struct ButtonConfig {
	width int
}

struct Button {
	Position
	width int
}

config := ButtonConfig{
	width: 80
}
button := Button{
	...config
	x: 10
	y: 20
}
assert button.width == 80
assert button.Position.x == 10
assert button.Position.y == 20
```

Aqui, `config` fornece `width`, enquanto `x` e `y` inicializam `Position` por completo. Se algum
dos membros for omitido, a origem precisa fornecer um campo `Position` compatível. Valores padrão
declarados não contam como inicialização explícita para essa exigência. A mesma regra vale
para structs embutidas aninhadas.

Só conta como fornecido o campo embutido a que o nome promovido se refere. Um campo direto
sombreia um campo embutido de mesmo nome, e um nome que pertence a uma struct embutida anterior
não pode também inicializar uma struct embutida posterior. Use um inicializador explícito da
struct embutida para membros sombreados.

## Literal de struct como último argumento {#trailing-struct-literal-arguments}

O V não tem argumentos de função com valor padrão nem argumentos nomeados; no lugar deles, use
a sintaxe de literal de struct como último argumento:

```v
@[params]
struct ButtonConfig {
	text        string
	is_disabled bool
	width       int = 70
	height      int = 20
}

struct Button {
	text   string
	width  int
	height int
}

fn new_button(c ButtonConfig) &Button {
	return &Button{
		width:  c.width
		height: c.height
		text:   c.text
	}
}

button := new_button(text: 'Click me', width: 100)
// a altura não foi definida, então fica com o valor padrão
assert button.height == 20
```

Como você vê, tanto o nome da struct quanto as chaves podem ser omitidos, em vez de:

```v oksyntax nofmt
new_button(ButtonConfig{text:'Click me', width:100})
```

Isso só funciona em funções que recebem uma struct como último argumento.

> [!NOTE]
> A tag `[params]` diz ao V que o parâmetro struct final pode ser omitido *por completo*, para que
> você possa escrever `button := new_button()`. Sem ela, você precisa especificar *pelo menos* um
> dos nomes de campo, mesmo que ele fique com o valor padrão; caso contrário, o compilador dá
> esta mensagem de erro quando você chama a função sem parâmetros:
> `error: expected 1 arguments, but got 0`.

## Modificadores de acesso {#access-modifiers}

Os campos de uma struct são privados e imutáveis por padrão (o que torna as structs imutáveis
também). Os modificadores de acesso deles podem ser mudados com `pub` e `mut`. No total, há 5
opções possíveis:

```v
struct Foo {
	a int // privado e imutável (padrão)
mut:
	b int // privado e mutável
	c int // (você pode listar vários campos com o mesmo modificador de acesso)
pub:
	d int // público e imutável (somente leitura)
pub mut:
	e int // público, mas mutável só no módulo de origem
__global:
	// (não é recomendado; por isso a palavra-chave 'global' começa com __)
	f int // público e mutável dentro e fora do módulo de origem
}
```

Os modificadores de acesso também podem ser escritos antes de cada campo, para manter a ordem de
declaração:

```v
struct Record {
	a         int
	mut     b int
	pub     c int
	pub mut d int
}
```

Um `pub`, `mut` ou `pub mut` na própria linha vale só para aquele campo (ou grupo de campos
separados por vírgula). Ele substitui a seção atual naquela declaração; os campos seguintes
continuam usando os modificadores da seção. Sem seção, os campos seguintes continuam privados e
imutáveis. O `v fmt` preserva os modificadores na linha e alinha os tipos dos campos.

Campos privados só estão disponíveis dentro do mesmo [módulo](modules.md); qualquer tentativa
de acessá-los diretamente a partir de outro módulo dá erro de compilação. Campos públicos e
imutáveis são somente leitura em todo lugar. Uma função pública pode retornar um valor de um
tipo struct privado. Quem chama pode ler os campos públicos dele sem citar o tipo privado; os
campos privados continuam inacessíveis.

## Structs anônimas {#anonymous-structs}

O V aceita structs anônimas: structs que não precisam ser declaradas separadamente
com um nome.

```v
struct Book {
	author struct {
		name string
		age  int
	}

	title string
}

book := Book{
	author: struct {
		name: 'Samantha Black'
		age:  24
	}
}
assert book.author.name == 'Samantha Black'
assert book.author.age == 24
```

## Métodos estáticos de tipo {#static-type-methods}

O V agora aceita métodos estáticos de tipo, como `User.new()`. Eles são definidos numa struct
com `fn [nome do tipo].[nome da função]` e permitem organizar todas as funções relacionadas a
uma struct:

```v oksyntax
struct User {}

fn User.new() User {
	return User{}
}

user := User.new()
```

É uma alternativa a funções fábrica como `fn new_user() User {}` e deve ser usada
no lugar delas.

Métodos estáticos de tipo também podem ser usados como valores de função, omitindo os
parênteses da chamada, como em `make_user := User.new`. Um seletor de campo que parte de uma
variável local, de uma constante ou de uma global lê o campo desse valor; ele não se refere a um
método estático de tipo.

Um método estático de tipo e um método de instância podem ter o mesmo nome. `User.draw(...)`
chama o método estático, enquanto `user.draw(...)` chama o método de instância. Cada método
tem a sua própria visibilidade: um `pub fn User.draw(...)` pode ser acessado a partir de outros
módulos como `module_name.User.draw(...)`, mesmo quando o método de instância `draw` é privado.

Métodos de instância também podem ser usados como valores de função não ligados, como
`f := User.register`. O receptor vira o primeiro parâmetro, então um receptor mutável é passado
como `f(mut user)`. Dentro de um laço de reflexão de métodos, `T.$method` também cria um valor
de função não ligado. Valores de métodos não ligados e refletidos seguem as mesmas regras de
privacidade de métodos e de argumentos `mut`. Um método refletido ligado a uma instância, como
`f := app.$method`, pode ser guardado num array como os outros valores de função.

> [!NOTE]
> Repare que isso não são construtores, mas funções simples. O V não tem construtores
> nem classes.

## Structs `[noinit]` {#noinit-structs}

O V aceita structs `[noinit]`, que não podem ser inicializadas fora do módulo
em que foram definidas. Elas servem para uso interno ou podem ser usadas fora
por meio de _funções fábrica_.

A restrição vale para literais vazios e para literais com campos explícitos, inclusive apelidos
e instâncias genéricas concretas da struct.

Como exemplo, veja este código numa pasta `sample`:

```v oksyntax
module sample

@[noinit]
pub struct Information {
pub:
	data string
}

pub fn new_information(data string) !Information {
	if data.len == 0 || data.len > 100 {
		return error('data must be between 1 and 100 characters')
	}
	return Information{
		data: data
	}
}
```

Repare que `new_information` é uma função _fábrica_. Agora, quando quisermos usar essa struct
fora do módulo:

```v okfmt
import sample

fn main() {
	// Isto não funciona quando o atributo [noinit] está presente:
	// info := sample.Information{
	// 	data: 'Sample information.'
	// }

	// Use isto:
	info := sample.new_information('Sample information.')!

	println(info)
}
```

## Métodos {#methods}

```v
struct User {
	age int
}

fn (u User) can_register() bool {
	return u.age > 16
}

user := User{
	age: 10
}
println(user.can_register()) // "false"
user2 := User{
	age: 20
}
println(user2.can_register()) // "true"
```

O V não tem classes, mas você pode definir métodos em tipos. Um método é uma função com um
argumento especial, o receptor (receiver). O receptor aparece na sua própria lista de argumentos,
entre a palavra-chave `fn` e o nome do método. Os métodos precisam estar no mesmo módulo que o
tipo do receptor. Isso também vale para receptores com qualquer número de níveis de ponteiro e
para tipos importados com outro nome. Para acrescentar métodos a um tipo importado, declare um
apelido de tipo local e use-o como receptor. Para um receptor genérico como `other.Box[T]`, o
apelido também precisa declarar os seus parâmetros de tipo: `type LocalBox[T] = other.Box[T]`.
Use `LocalBox[T]` como receptor e repita `T` na lista de parâmetros genéricos do método.

Neste exemplo, o método `can_register` tem um receptor do tipo `User` chamado `u`.
A convenção é não usar nomes de receptor como `self` ou `this`,
e sim um nome curto, de preferência com uma letra só.

## Structs embutidas {#embedded-structs}

Campos promovidos de structs embutidas aninhadas diferentes podem ser inicializados juntos. A
struct pai que elas compartilham é inicializada uma vez, mantendo os campos fornecidos
explicitamente e os valores padrão dos omitidos.

O V aceita structs embutidas.

```v
struct Size {
mut:
	width  int
	height int
}

fn (s &Size) area() int {
	return s.width * s.height
}

struct Button {
	Size
	title string
}
```

Com a struct embutida, `Button` recebe automaticamente todos os campos e métodos da
struct `Size`, o que permite fazer:

```v oksyntax
mut button := Button{
	title:  'Click me'
	height: 2
}

button.width = 3
assert button.area() == 6
assert button.Size.area() == 6
print(button)
```

saída:

```
Button{
    Size: Size{
        width: 3
        height: 2
    }
    title: 'Click me'
}
```

Ao contrário da herança, não dá para converter o tipo entre a struct e as structs embutidas
nela (a struct que embute também pode ter os seus próprios campos e pode embutir várias
structs).

Se precisar acessar diretamente as structs embutidas, use uma referência explícita como
`button.Size`.

Campos opcionais mantêm o tipo option quando acessados por meio de várias structs embutidas.
Você pode desempacotá-los com uma guarda `if`, inclusive depois de uma verificação anterior de
`none`.

Structs embutidas omitidas mantêm os valores padrão declarados dos seus campos, inclusive valores
de interface.

Conceitualmente, structs embutidas são parecidas com [mixins](https://en.wikipedia.org/wiki/Mixin)
da programação orientada a objetos, e *NÃO* com classes base.

Você também pode inicializar uma struct embutida:

```v oksyntax
mut button := Button{
	Size: Size{
		width:  3
		height: 2
	}
}
```

ou atribuir valores:

```v oksyntax
button.Size = Size{
	width:  4
	height: 5
}
```

Se várias structs embutidas tiverem métodos ou campos com o mesmo nome, ou se métodos ou campos
com o mesmo nome estiverem definidos na própria struct, você pode chamar os métodos ou atribuir
às variáveis da struct embutida assim: `button.Size.area()`. Quando você não especifica o nome
da struct embutida, vale o método da struct mais externa.
