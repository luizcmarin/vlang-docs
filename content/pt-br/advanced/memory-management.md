+++
title = "Gerenciamento de memória"
source = "docs.md#memory-management"
translation_of_hash = "919722f81ad85b77"
+++

# Gerenciamento de memória {#memory-management}

Para começar, o V evita fazer alocações desnecessárias usando tipos por valor e buffers de
string, e incentivando um estilo de código simples, sem abstrações.

Há 4 formas de gerenciar memória no V.

O padrão é um GC (coletor de lixo) de rastreamento mínimo e com bom desempenho.

Com o Boehm GC, `-d no_gc_thread_local_alloc` compila o coletor incluído sem alocação local por
thread, para que os contadores de alocação também vejam as alocações de objetos pequenos já
aquecidas. Ele usa o compilador C da plataforma, a menos que `-cc` escolha um explicitamente.
Essa opção preserva a escolha do compilador quando o GC está desligado ou `-d dynamic_boehm`
está ligado; um valor de definição vazio não liga uma opção.

A segunda forma é o autofree, que pode ser ligado com `-autofree`. Ele cuida da maior parte dos
objetos (~90-100%): o compilador insere automaticamente, durante a compilação, as chamadas de
liberação necessárias. A pequena porcentagem de objetos que sobra é liberada pelo GC. Quem
programa não precisa mudar nada no código. "Simplesmente funciona", como em Python, Go ou Java,
só que sem um GC pesado rastreando tudo nem uma contagem de referências cara para cada objeto.

Para quem quer mais controle de baixo nível, a memória pode ser gerenciada manualmente com
`-gc none`.

A alocação em arena está disponível com a opção `-prealloc`. Observação: hoje esse modo só
serve para acelerar programas de vida curta, com uma única thread, do tipo processamento em lote
(como compiladores).

Para arenas com escopo, use o módulo `arena`: enquanto uma arena está empilhada numa thread,
todas as alocações V dessa thread (strings, arrays, maps, ...) saem dela e são liberadas juntas
por `reset()` ou `free()`. Isso mantém a memória sob controle em programas de longa duração,
com várias threads, compilados com `-gc none`. Também funciona com o GC padrão, mas não com
`-prealloc`.

```v
import arena

mut a := arena.new()
mut results := []string{}
for i in 0 .. 3 {
	a.push()
	s := 'iteration ${i}: ' + 'x'.repeat(i)
	a.pop()
	results << s.clone() // copia o valor para fora da arena
	a.reset() // reaproveita a memória da arena na próxima iteração
}
a.free()
println(results)
```

## Controle {#control}

Você pode aproveitar o mecanismo de autofree do V e definir um método `free()` nos seus próprios
tipos de dados:

```v
struct MyType {}

@[unsafe]
fn (data &MyType) free() {
	// ...
}
```

Assim como o compilador libera os tipos de dados C com o `free()` do C, ele insere
estaticamente chamadas a `free()` para o seu tipo de dados no fim da vida de cada variável.

Quando um método `free()` personalizado chama diretamente o `free(receiver)` embutido, chamá-lo
explicitamente num valor nomeado do tipo do seu receiver passa uma cópia rasa (shallow) no heap.
Ponteiros existentes, receivers mutáveis emprestados e receivers que já estão no heap mantêm o
seu armazenamento original. Métodos que só liberam campos recebem o valor original, então as
mudanças nos campos continuam visíveis. Essa cópia rasa não duplica nenhuma alocação
referenciada pelos campos do valor.

O autofree pode ser ligado com a opção `-autofree`.

Para quem quer mais controle de baixo nível, o autofree pode ser desligado com `-manualfree`,
ou acrescentando `[manualfree]` em cada função que queira gerenciar a sua memória manualmente.
(Veja [atributos](../language/attributes.md).)

> [!NOTE]
> O autofree ainda está em desenvolvimento. Até ele se estabilizar e virar o padrão, por favor
> evite usá-lo. Por enquanto as alocações são tratadas por um GC mínimo e com bom desempenho,
> até o mecanismo de autofree do V estar pronto para produção.

**Exemplos**

```v
import strings

fn draw_text(s string, x int, y int) {
	// ...
}

fn draw_scene() {
	// ...
	name1 := 'abc'
	name2 := 'def ghi'
	draw_text('hello ${name1}', 10, 10)
	draw_text('hello ${name2}', 100, 10)
	draw_text(strings.repeat(`X`, 10000), 10, 50)
	// ...
}
```

As strings não escapam de `draw_text`, então são liberadas quando a função termina.

Na verdade, com a opção `-prealloc`, as duas primeiras chamadas não fazem nenhuma alocação.
Essas duas strings são pequenas, então o V usa um buffer pré-alocado para elas.

```v
struct User {
	name string
}

fn test() []int {
	number := 7 // variável na pilha
	user := User{} // struct alocada na pilha
	numbers := [1, 2, 3] // array alocado no heap, liberado quando a função termina
	println(number)
	println(user)
	println(numbers)
	numbers2 := [4, 5, 6] // array que está sendo retornado, não é liberado aqui
	return numbers2
}
```

## Pilha e heap {#stack-and-heap}

### Noções básicas de pilha e heap {#stack-and-heap-basics}

Como na maioria das outras linguagens de programação, há dois lugares onde os dados podem ser
guardados:

* A *pilha* (stack) permite alocações rápidas, quase sem custo de administração. A pilha
  cresce
e encolhe com a profundidade das chamadas de função &ndash; então cada função chamada tem o
seu segmento de pilha, que continua válido até a função retornar. Não é preciso liberar nada,
mas
  isso também significa que uma referência a um objeto da pilha fica inválida quando a função
  retorna. Além disso, o espaço da pilha é limitado (normalmente a alguns megabytes por thread).
* O *heap* é uma área grande de memória (normalmente alguns gigabytes) administrada pelo
  sistema operacional. Os objetos do heap são alocados e liberados por chamadas de função
  especiais, que delegam a administração ao sistema operacional. Isso significa que eles podem
  continuar válidos ao longo de várias chamadas de função, mas a administração é cara.

### A abordagem padrão do V {#vs-default-approach}

Por questão de desempenho, o V tenta colocar os objetos na pilha quando possível, mas os aloca
no heap quando isso é claramente necessário. Exemplo:

```v
struct MyStruct {
	n int
}

struct RefStruct {
	r &MyStruct
}

fn main() {
	q, w := f()
	println('q: ${q.r.n}, w: ${w.n}')
}

fn f() (RefStruct, &MyStruct) {
	a := MyStruct{
		n: 1
	}
	b := MyStruct{
		n: 2
	}
	c := MyStruct{
		n: 3
	}
	e := RefStruct{
		r: &b
	}
	x := a.n + c.n
	println('x: ${x}')
	return e, &c
}
```

Aqui `a` fica na pilha, porque o seu endereço nunca sai da função `f()`. Já uma referência a
`b` faz parte de `e`, que é retornado. Uma referência a `c` também é retornada. Por isso `b` e
`c` são alocados no heap.

Retornar um endereço dentro de um array dinâmico, string ou map usa o armazenamento interno desse
contêiner; isso não exige mover para o heap a variável local ou o parâmetro por valor que o
contém. Já um endereço dentro de um array fixo embutido pode exigir mover o seu dono. Converter
um endereço local para inteiro preserva a vida útil do armazenamento apontado. Do mesmo modo,
chamar por um campo de interface empresta o objeto da interface, sem guardar o endereço do
cabeçalho da interface. Extrair um Result para um escalar estreito pode deixar na pilha valores de
receiver nomeados e argumentos identificadores, quando está provado que a função chamada só
empresta o armazenamento deles. Ponteiros embutidos continuam segurando o armazenamento a que se
referem. Operandos desreferenciados e variáveis de iteração por referência mutável continuam
tratados de forma conservadora. Funções chamadas desconhecidas e funções chamadas que guardam
ou repassam um argumento seguram as origens do endereço dele de forma conservadora, inclusive em
chamadas avaliadas dentro dos argumentos de outra chamada. Resultados inteiros da largura de um
ponteiro e resultados de ponto flutuante ou múltiplos podem carregar ponteiros codificados e
seguram esses argumentos de forma conservadora.

A alocação no heap preserva as leituras de valores nos inicializadores de declarações. Um
inicializador lê as variáveis visíveis antes de a nova declaração ser instalada.
Sair de um escopo aninhado restaura o armazenamento e os metadados de tipo das variáveis de fora
que estão no heap.

Mover uma variável local para o heap preserva o seu tipo no código. Por exemplo,
`typeof(c).name` continua informando `MyStruct`; o ponteiro usado para guardar a variável não
muda a reflexão de tipos.

As coisas ficam menos óbvias quando uma referência a um objeto é passada como argumento de uma
função:

```v
struct MyStruct {
mut:
	n int
}

fn main() {
	mut q := MyStruct{
		n: 7
	}
	w := MyStruct{
		n: 13
	}
	x := q.f(&w) // são passadas referências de `q` e `w`
	println('q: ${q}\nx: ${x}')
}

fn (mut a MyStruct) f(b &MyStruct) int {
	a.n += b.n
	x := a.n * b.n
	return x
}
```

Aqui a chamada `q.f(&w)` passa referências a `q` e `w`, porque `a` é `mut` e `b` é do tipo
`&MyStruct` na declaração de `f()`; então, tecnicamente, essas referências estão saindo de
`main()`. Mas a *vida útil* dessas referências está dentro do escopo de `main()`, então `q` e
`w` são alocados na pilha.

### Controle manual de pilha e heap {#manual-control-for-stack-and-heap}

No último exemplo, o compilador V pôde colocar `q` e `w` na pilha porque supôs que, na chamada
`q.f(&w)`, essas referências só eram usadas para ler e modificar os valores apontados &ndash; e
não para passar as próprias referências para outro lugar. Dá para ver isso como se as
referências a `q` e `w` fossem só *emprestadas* a `f()`.

A situação muda se `f()` faz alguma coisa com a própria referência:

```v
struct RefStruct {
mut:
	r &MyStruct
}

// veja a explicação abaixo
@[heap]
struct MyStruct {
	n int
}

fn main() {
	mut m := MyStruct{}
	mut r := RefStruct{
		r: &m
	}
	r.g()
	println('r: ${r}')
}

fn (mut r RefStruct) g() {
	s := MyStruct{
		n: 7
	}
	r.f(&s) // a referência a `s` dentro de `r` é devolvida para `main() `
}

fn (mut r RefStruct) f(s &MyStruct) {
	r.r = s // daria erro sem `[heap]`
}
```

Aqui `f()` parece bem inocente, mas está fazendo uma coisa perigosa &ndash; ela coloca uma
referência a `s` dentro de `r`. O problema é que `s` só vive enquanto `g()` está rodando, mas
`r` é usado em `main()` depois disso. Por isso o compilador reclamaria da atribuição em `f()`,
porque `s` *"might refer to an object stored on stack"* (pode se referir a um objeto guardado na
pilha). A suposição feita em `g()`, de que a chamada `r.f(&s)` só emprestaria a referência a
`s`, está errada.

Uma solução para esse dilema é o [atributo](../language/attributes.md) `[heap]` na declaração
de `struct MyStruct`. Ele manda o compilador alocar objetos `MyStruct` *sempre* no heap. Assim a
referência a `s` continua válida mesmo depois de `g()` retornar. O compilador leva em conta que
objetos `MyStruct` são sempre alocados no heap ao verificar `f()` e permite atribuir a referência
a `s` ao campo `r.r`.

Apelidos de tipo (type aliases) de uma struct de heap mantêm o comportamento de alocação dela.
Retornar esse valor como `Alias`, `?Alias` ou `!Alias` preserva o valor da struct, inclusive
quando um `defer` roda.

Há um padrão muito visto em outras linguagens de programação:

```v failcompile
fn (mut a MyStruct) f() &MyStruct {
	// faz alguma coisa com a
	return &a // retornaria o endereço de um objeto emprestado
}
```

Aqui `f()` recebe uma referência `a` como receiver, que é devolvida a quem chamou e retornada
como resultado ao mesmo tempo. A intenção por trás dessa declaração é encadear métodos, como
em `y = x.f().g()`. O problema dessa abordagem é que uma segunda referência a `a` é criada
&ndash; então ela não é só emprestada, e `MyStruct` precisa ser declarada como `[heap]`.

No V, a abordagem melhor é:

```v
struct MyStruct {
mut:
	n int
}

fn (mut a MyStruct) f() {
	// faz alguma coisa com `a`
}

fn (mut a MyStruct) g() {
	// faz outra coisa com `a`
}

fn main() {
	x := MyStruct{} // alocado na pilha
	mut y := x
	y.f()
	y.g()
	// em vez de `mut y := x.f().g()
}
```

Desse jeito o atributo `[heap]` pode ser evitado &ndash; o que dá um desempenho melhor.

Mas, como dito acima, o espaço da pilha é bem limitado. Por isso o atributo `[heap]` pode ser
adequado para estruturas muito grandes, mesmo quando não é exigido por casos como os acima.

Há uma forma alternativa de controlar manualmente a alocação caso a caso. Ela não é
recomendada, mas aparece aqui para ficar completo:

```v
struct MyStruct {
	n int
}

struct RefStruct {
mut:
	r &MyStruct
}

// função simples - só para sobrescrever o segmento de pilha usado antes por `g()`

fn use_stack() {
	x := 7.5
	y := 3.25
	z := x + y
	println('${x} ${y} ${z}')
}

fn main() {
	mut m := MyStruct{}
	mut r := RefStruct{
		r: &m
	}
	r.g()
	use_stack() // para apagar o conteúdo inválido da pilha
	println('r: ${r}')
}

fn (mut r RefStruct) g() {
	s := &MyStruct{ // `s` se refere explicitamente a um objeto no heap
		n: 7
	}
	// troque `&MyStruct` -> `MyStruct` acima e `r.f(s)` -> `r.f(&s)` abaixo
	// para ver os dados do segmento de pilha sendo sobrescritos
	r.f(s)
}

fn (mut r RefStruct) f(s &MyStruct) {
	r.r = unsafe { s } // contorna a verificação do compilador
}
```

Aqui a verificação do compilador é suprimida pelo bloco `unsafe`. Para que `s` seja alocado no
heap mesmo sem o atributo `[heap]`, o literal da `struct` recebe o prefixo `&`:
`&MyStruct{...}`.

Este último passo não seria exigido pelo compilador, mas sem ele a referência dentro de `r` fica
inválida (a área de memória apontada é sobrescrita por `use_stack()`) e o programa pode travar
(ou, no mínimo, produzir uma saída final imprevisível). É por isso que essa abordagem é
*insegura* e deve ser evitada!
