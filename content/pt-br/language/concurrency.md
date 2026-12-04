+++
title = "Concorrência"
source = "docs.md#concurrency"
translation_of_hash = "bcf7c7a99fd5cbfb"
+++

# Concorrência {#concurrency}

## Iniciando tarefas concorrentes {#spawning-concurrent-tasks}

O modelo de concorrência do V é parecido com o do Go.

`go foo()` roda `foo()` de forma concorrente numa thread leve, gerenciada pelo runtime do V.

`spawn foo()` roda `foo()` de forma concorrente numa outra thread:

```v
import math

fn p(a f64, b f64) { // função comum, sem valor de retorno
	c := math.sqrt(a * a + b * b)
	println(c)
}

fn main() {
	spawn p(3, 4)
	// p vai rodar numa thread paralela
	// Também pode ser escrito assim
	// spawn fn (a f64, b f64) {
	// 	c := math.sqrt(a * a + b * b)
	// 	println(c)
	// }(3, 4)
}
```

Uma chamada com `spawn` que tem um parâmetro `mut param &T` recebe o armazenamento do ponteiro
mutável de quem chamou, inclusive quando outra função repassa esse parâmetro. Mantenha esse
armazenamento vivo até a thread terminar; o `wait()` também torna visíveis para quem chamou as
mudanças nos campos e a troca do ponteiro.

Se o handle de uma thread iniciada com `spawn` é descartado, inclusive dentro de um array ou de
uma struct descartados, o V desacopla a thread. Guarde o handle e chame `wait()` quando o resultado
ou o término importarem. A thread desacoplada libera o valor de retorno que é dela depois que a
função termina. Se o valor de retorno é um handle de thread, ela espera essa thread; uma closure
retornada libera o contexto que capturou.

> [!NOTE]
> As threads dependem da CPU da máquina (número de núcleos/threads).
> Lembre que threads do sistema iniciadas com `spawn`
> têm limitações em relação à concorrência,
> incluindo custo de recursos e problemas de escala,
> e podem afetar o desempenho quando há muitas threads.

Às vezes é preciso esperar uma thread paralela terminar. Para isso, guarde um *handle* da thread
iniciada e chame depois o método `wait()` desse handle:

```v
import math

fn p(a f64, b f64) { // função comum, sem valor de retorno
	c := math.sqrt(a * a + b * b)
	println(c) // imprime `5`
}

fn main() {
	h := spawn p(3, 4)
	// p() roda numa thread paralela
	h.wait()
	// p() com certeza terminou
}
```

Esse jeito também serve para pegar o valor de retorno de uma função que roda numa thread
paralela. Não é preciso mudar a função para poder chamá-la de forma concorrente.

```v
import math { sqrt }

fn get_hypot(a f64, b f64) f64 { //       função comum que retorna um valor
	c := sqrt(a * a + b * b)
	return c
}

fn main() {
	g := spawn get_hypot(54.06, 2.08) // inicia a thread e pega o handle dela
	h1 := get_hypot(2.32, 16.74) //   faz outro cálculo aqui
	h2 := g.wait() //                 pega o resultado da thread
	println('Results: ${h1}, ${h2}') //   imprime `Results: 16.9, 54.1`
}
```

Descartar o handle de uma thread, inclusive com `dump(spawn ...)`, desacopla a thread.
Guarde o handle quando precisar chamar `.wait()`.

Se houver muitas tarefas, pode ser mais fácil gerenciá-las com um array de threads.

```v
import time

fn task(id int, duration int) {
	println('task ${id} begin')
	time.sleep(duration * time.millisecond)
	println('task ${id} end')
}

fn main() {
	mut threads := []thread{}
	threads << spawn task(1, 500)
	threads << spawn task(2, 900)
	threads << spawn task(3, 100)
	threads.wait()
	println('done')
}

// Saída:
// task 1 begin
// task 2 begin
// task 3 begin
// task 3 end
// task 1 end
// task 2 end
// done
```

Além disso, para threads que retornam o mesmo tipo, chamar `wait()` no array de threads retorna
todos os valores calculados. Arrays cujos elementos são aliases de handles de thread também
aceitam `wait()`, inclusive aliases de `thread` e `thread T`. Os elementos precisam ser os
próprios handles; arrays de ponteiros para handles não podem ser esperados.

```v
fn expensive_computing(i int) int {
	return i * i
}

fn main() {
	mut threads := []thread int{}
	for i in 1 .. 10 {
		threads << spawn expensive_computing(i)
	}
	// Espera todas as tarefas
	r := threads.wait()
	println('All jobs finished: ${r}')
}

// Saída: All jobs finished: [1, 4, 9, 16, 25, 36, 49, 64, 81]
```

Quando a função iniciada retorna `?T` ou `!T`, esperar o array de threads retorna `?[]T` ou
`![]T`. Ou seja, o lote pode ser tratado com `or`, `?` ou `!` do mesmo jeito que o handle de uma
única thread.

```v
fn maybe_square(i int) !int {
	if i < 0 {
		return error('negative input')
	}
	return i * i
}

fn main() {
	mut threads := []thread !int{}
	for i in 1 .. 4 {
		threads << spawn maybe_square(i)
	}
	values := threads.wait() or { panic(err) }
	println(values)
}
```

## Channels {#channels}

Channels são o jeito preferido de comunicação entre threads. Eles deixam as threads trocarem
dados com segurança, sem precisar de locks explícitos. Os channels do V são parecidos com os do
Go: você coloca objetos numa ponta do canal e tira na outra. Channels podem ter buffer ou não, e
você pode usar a instrução `select` para acompanhar vários channels ao mesmo tempo.

### Sintaxe e uso {#syntax-and-usage}

Channels são declarados com o tipo `chan objtype`.
Opcionalmente, você pode indicar o tamanho do buffer com o campo `cap`:

```v
ch := chan int{} // sem buffer - "síncrono"
ch2 := chan f64{cap: 100} // com buffer de capacidade 100
```

Channels não precisam ser declarados como `mut`. O tamanho do buffer não faz parte do tipo: é um
campo de cada objeto channel. Channels podem ser passados para threads como variáveis comuns:

```v
import time

fn worker(ch chan int) {
	for i in 0 .. 5 {
		ch <- i // coloca valores no channel
	}
}

fn clock(ch chan int) {
	for i in 0 .. 5 {
		time.sleep(1 * time.second)
		println('Clock tick')
		ch <- (i + 1000) // coloca um valor no channel
	}
	ch.close() // fecha o channel ao terminar
}

fn main() {
	ch := chan int{cap: 5}
	spawn worker(ch)
	spawn clock(ch)
	for {
		value := <-ch or { // recebe/tira valores do channel
			println('Channel closed')
			break
		}
		println('Received: ${value}')
	}
}
```

### Channels com buffer {#buffered-channels}

Channels com buffer deixam você colocar vários itens sem bloquear, enquanto o buffer não estiver
cheio:

```v
ch := chan string{cap: 2}
ch <- 'hello'
ch <- 'world'
// ch <- '!' // Isto bloquearia, porque o buffer está cheio

println(<-ch) // "hello"
println(<-ch) // "world"
```

### Fechando channels {#closing-channels}

Um channel pode ser fechado para indicar que nenhum objeto novo pode ser colocado nele. Qualquer
tentativa de colocar resulta então num `panic` em tempo de execução (a exceção são `select` e
`try_push()`, veja abaixo). Tentativas de tirar retornam na hora se o channel foi fechado e o
buffer está vazio. Essa situação pode ser tratada com um bloco `or {}` (veja
[Tratando options/results](type-declarations.md#handling-optionsresults)).
Um `IError` opcional pode ser passado para `close(err)`, para que as operações de recebimento que
usam `or {}` ou `?` consigam distinguir um término com erro de um fechamento normal.

```v wip
ch := chan int{}
ch2 := chan f64{}
// ...
ch.close()
// ...
m := <-ch or {
    println('channel has been closed')
}

// propaga o erro
y := <-ch2 ?

ch2.close(error('worker failed'))
z := <-ch2 or {
	println(err.msg())
	0.0
}
```

Nota: channels com buffer podem ser fechados com valores ainda não lidos dentro deles.
Os valores do buffer podem ser lidos mesmo depois do fechamento:
```v
ich := chan int{cap: 5}
for i in 0 .. 5 {
	ich <- i
}

for _ in 0 .. 2 {
	x := <-ich or { break }
	eprintln('>>  loop 0..2 | x: ${x} | ich.closed: ${ich.closed}')
}

ich.close()

for {
	x := <-ich or { break }
	eprintln('>> final loop | x: ${x} | ich.closed: ${ich.closed}')
}
```
... vai produzir:
```
>>  loop 0..2 | x: 0 | ich.closed: false
>>  loop 0..2 | x: 1 | ich.closed: false
>> final loop | x: 2 | ich.closed: true
>> final loop | x: 3 | ich.closed: true
>> final loop | x: 4 | ich.closed: true
```

Nota: o exemplo lê o campo .closed do channel só para deixar a ilustração mais clara. O jeito
recomendado de tirar valores do channel é `x := <-ich or { break }` num laço `for`, que sai do
laço de forma limpa quando o channel está fechado e vazio.
Evite verificar à mão se o channel foi fechado ou não, porque isso pode criar condições de
corrida se você não tomar cuidado.

### Select de channels {#channel-select}

Mensagens de assert dentro de um ramo do select podem usar valores declarados ou recebidos nesse
ramo, inclusive arrays e structs convertidos em string.

O comando `select` permite acompanhar vários channels ao mesmo tempo sem carga perceptível na
CPU. Ele é formado por uma lista de transferências possíveis, cada uma com um ramo de
instruções associado, parecido com o comando [match](statements-expressions.md#match):

```v
import time

fn main() {
	ch := chan f64{}
	ch2 := chan f64{}
	ch3 := chan f64{}
	mut b := 0.0
	c := 1.0
	// ... prepara threads que vão enviar em ch/ch2
	spawn fn (the_channel chan f64) {
		time.sleep(5 * time.millisecond)
		the_channel <- 1.0
	}(ch)
	spawn fn (the_channel chan f64) {
		time.sleep(1 * time.millisecond)
		the_channel <- 1.0
	}(ch2)
	spawn fn (the_channel chan f64) {
		_ := <-the_channel
	}(ch3)

	select {
		a := <-ch {
			// faz algo com `a`
			eprintln('> a: ${a}')
		}
		b = <-ch2 {
			// faz algo com a variável `b`, declarada antes
			eprintln('> b: ${b}')
		}
		ch3 <- c {
			// faz algo se `c` foi enviado
			time.sleep(5 * time.millisecond)
			eprintln('> c: ${c} was send on channel ch3')
		}
		500 * time.millisecond {
			// faz algo se nenhum channel ficou pronto em 0,5 s
			eprintln('> more than 0.5s passed without a channel being ready')
		}
	}
	eprintln('> done')
}
```

Os ramos de recebimento do `select` aceitam cargas do tipo array fixo, inclusive aliases de array
fixo, com GCC e Clang.

O ramo de tempo limite é opcional. Sem ele, o `select` espera por tempo indeterminado. Também é
possível seguir na hora, se nenhum channel estiver pronto no momento em que o `select` é chamado,
acrescentando um ramo `else { ... }`. `else` e `<timeout>` não podem ser usados juntos. Na forma
de instrução, o `else` também roda quando nenhuma operação de channel está disponível porque
os channels já estão fechados. Para esvaziar os valores do buffer de um channel fechado, use um
recebimento simples com `or {}` em vez de `select ... else`.

O comando `select` pode ser usado como *expressão* do tipo `bool`, que vale `false` se todos os
channels estiverem fechados:

```v wip
if select {
    ch <- a {
        // ...
    }
} {
    // o channel estava aberto
} else {
    // o channel está fechado
}
```

### Recursos especiais dos channels {#special-channel-features}

Para usos especiais, há alguns campos e métodos embutidos:

```v
ch := chan int{cap: 2}
println(ch.try_push(42)) // `.success` se colocou, `.not_ready` se cheio, `.closed` se fechado
println(ch.len) // Número de itens no buffer
println(ch.cap) // Capacidade do buffer
println(ch.closed) // Se o channel está fechado
```

```v
struct Abc {
	x int
}

a := 2.13
ch := chan f64{cap: 1} // com buffer, para `try_push()` funcionar sem um receptor esperando
res := ch.try_push(a) // tenta fazer `ch <- a`
println(res)
l := ch.len // número de elementos na fila
c := ch.cap // tamanho máximo da fila
is_closed := ch.closed // flag bool - se `ch` foi fechado
println(l)
println(c)
mut b := Abc{}
ch2 := chan Abc{}
res2 := ch2.try_pop(mut b) // tenta fazer `b = <-ch2`
```

Os métodos `try_push/pop()` retornam na hora com um dos resultados `.success`, `.not_ready` ou
`.closed`, conforme o objeto tenha sido transferido ou o motivo de não ter sido. Esses métodos
também funcionam em funções genéricas com `chan T`. Os argumentos precisam ser do tipo de
armazenamento dos elementos do channel, e `try_pop(mut value)` exige um destino mutável. Os
argumentos mantêm os smartcasts ativos, inclusive quando o endereço deles escapa. Um channel de
sum type exige, ao tirar, um destino do sum type completo. Um destino shared pode ser escrito
dentro do bloco `lock` dele. Valores ponteiro podem ser colocados num `chan voidptr`. Métodos
declarados num alias de channel têm prioridade sobre esses embutidos. Num channel sem buffer,
`try_push()` retorna `.not_ready`, a não ser que haja um receptor pronto no mesmo instante. Não
é recomendado usar esses métodos e campos em produção: algoritmos baseados neles costumam
sofrer com condições de corrida. Em especial, `.len` e `.closed` não devem ser usados para tomar
decisões. Use ramos `or`, propagação de erro ou `select` (veja
[Sintaxe e uso](#syntax-and-usage) e [Select de channels](#channel-select) acima).

## Objetos compartilhados {#shared-objects}

Dados podem ser trocados entre uma thread e a thread que a chamou por meio de uma variável
compartilhada. Essas variáveis devem ser criadas como `shared` e passadas para a thread também
como `shared`. A `struct` por baixo tem um *mutex* escondido que permite travar o acesso
concorrente, com `rlock` para acesso só de leitura e `lock` para leitura e escrita.

Nota: variáveis compartilhadas precisam ser structs, arrays ou maps.

### Exemplo de objetos compartilhados {#example-of-shared-objects}

```v
struct Counter {
mut:
	value int
}

fn (shared counter Counter) increment() {
	lock counter {
		counter.value += 1
		println('Incremented to: ${counter.value}')
	}
}

fn main() {
	shared counter := Counter{}

	spawn counter.increment()
	spawn counter.increment()

	rlock counter {
		println('Final value: ${counter.value}')
	}
}
```

### Maps seguros para threads {#thread-safe-maps}

Uma única operação num map `shared` não precisa de bloco `lock`/`rlock`: ela mesma trava o map
durante aquela operação. Então um map `shared` pode ser usado como map seguro para threads:

```v
import sync

fn count(shared words map[string]int, text string, mut wg sync.WaitGroup) {
	for word in text.split(' ') {
		words[word]++ // trava `words` enquanto atualiza
	}
	wg.done()
}

fn main() {
	shared words := map[string]int{}
	mut wg := sync.new_waitgroup()
	wg.add(2)
	spawn count(shared words, 'a b a', mut wg)
	spawn count(shared words, 'b c', mut wg)
	wg.wait()
	println(words['a']) // 2, lido com um `rlock`
	println('c' in words) // true
	println(words.len) // 3
}
```

Um parâmetro `shared` já passa uma referência ao armazenamento sincronizado.
Ele continua se referindo ao armazenamento de quem chamou quando usado como destino mutável de um
channel dentro de um bloco `lock`, inclusive em funções genéricas.
Declare como `shared m map[K]V` e passe `shared m`. Argumentos com endereço explícito, como
`shared &m`, não são suportados; tire o `&` tanto do tipo do parâmetro quanto do argumento.

Instruções que mudam o map (`m[k] = v`, `m[k] += v`, `m[k]++`, `m[k] << v`, `m.delete(k)` e
`m.clear()`) usam um `lock`. A instrução inteira roda com o map travado, então
`m[k] = m[k] * 2` também é atômica. Leituras (`m[k]`, `m[k] or { ... }`, `k in m`, `m.len`,
`m.keys()`, `m.values()` e `m.clone()`) usam um `rlock`. Isso vale para variáveis, parâmetros,
globais e campos de struct `shared`.

Métodos próprios de map podem operar num map `shared` dentro de um bloco lock explícito. Um
método com receiver `mut map` atualiza o conteúdo do map, inclusive quando o método é definido
num módulo importado.

Operações que precisam acontecer juntas continuam precisando de um bloco explícito, assim como
percorrer o map, `if v := m[k] {` e instruções que usam dois maps `shared`:

```v
shared m := map[string]int{}
// verifica e insere num passo só
lock m {
	if 'a' !in m {
		m['a'] = 0
	}
}
rlock m {
	for k, v in m {
		println('${k}: ${v}')
	}
}
```

## Diferença entre channels e objetos compartilhados {#difference-between-channels-and-shared-objects}

**Finalidade**:
- Channels: troca de mensagens entre threads, com comunicação segura.
- Objetos compartilhados: compartilhamento e alteração direta de dados entre threads.

**Sincronização**:
- Channels: implícita (pelas operações do channel)
- Objetos compartilhados: explícita (pelos blocos `rlock`/`lock`)

## Detector de condições de corrida {#race-detector}

Uma condição de corrida (data race) acontece quando duas threads acessam a mesma memória ao
mesmo tempo, pelo menos um dos acessos é uma escrita, e não há um channel, um bloco
`lock`/`rlock`, uma primitiva de `sync` ou uma operação atômica ordenando os acessos.
Condições de corrida são difíceis de achar: dependem do tempo, e o programa normalmente
funciona até o dia em que não funciona.

Como o Go, o V tem um detector de condições de corrida embutido. Compile ou rode um programa, ou
os testes dele, com `-race`:

```shell
v -race run main.v
v -race test .
```

Veja este programa, em que duas threads incrementam um contador sem sincronização:

```v
struct Counter {
mut:
	n int
}

fn inc(mut c Counter) {
	for _ in 0 .. 1000 {
		c.n++
	}
}

fn main() {
	mut c := &Counter{}
	t1 := spawn inc(mut c)
	t2 := spawn inc(mut c)
	t1.wait()
	t2.wait()
	println(c.n)
}
```

`v -race run main.v` informa a condição de corrida com as posições no código V dos dois
acessos, da alocação e das chamadas `spawn` que iniciaram as threads:

```
==================
WARNING: ThreadSanitizer: data race (pid=55780)
  Write of size 8 at 0x000109800380 by thread T2:
    #0 inc main.v:8
    #1 inc_args_thread_wrapper src.c:2438

  Previous write of size 8 at 0x000109800380 by thread T1:
    #0 inc main.v:8
    #1 inc_args_thread_wrapper src.c:2438

  Location is heap block of size 8 at 0x000109800380 allocated by main thread:
    #0 malloc <null>
    #1 v_malloc allocation.c.v:96
    #2 memdup allocation.c.v:503
    #3 main main.v:13

  Thread T2 (tid=19154470, running) created by main thread at:
    #0 pthread_create <null>
    #1 __v_thread_spawn src.c:672
    #2 main main.v:15
  ...
SUMMARY: ThreadSanitizer: data race main.v:8 in inc
==================
2000
ThreadSanitizer: reported 1 warnings
```

Tornar `n` um `atomic int`, colocá-lo num objeto `shared` ou protegê-lo com um `sync.Mutex`
elimina a condição de corrida.

O detector acha as condições de corrida que acontecem enquanto o programa roda; ele não acha
condições de corrida em código que não roda. Por isso, é mais útil com testes e cargas de
trabalho realistas. Um programa que informou condições de corrida termina com status 66, então
um teste com condição de corrida falha.

Como funciona: `-race` compila o programa com o ThreadSanitizer (`-fsanitize=thread`), o runtime de
detecção que o detector do Go também usa. Como no runtime do Go, os channels, os tipos de `sync`
e o alocador de closures do V informam a ele as relações de "acontece antes" que a linguagem
garante, e não as da implementação deles. O V passa na suíte de testes do detector do Go
(`vlib/v/slow_tests/race`). O `-race` precisa de `clang` ou `gcc` com o runtime do ThreadSanitizer
(em algumas distribuições Linux, o pacote `libtsan` para o gcc) e usa o clang quando ele está
instalado: o gcc não instrumenta cópias de structs inteiras, como strings e arrays passados para
funções, então deixa passar condições de corrida nelas. É suportado em linux (amd64, arm64,
ppc64le, s390x, loongarch64, riscv64), macos (amd64, arm64), freebsd/amd64 e netbsd/amd64. Builds
com `-race`:

* não usam coletor de lixo, como `-gc none`, e não podem usar `-prealloc`: o ThreadSanitizer
precisa ver toda alocação e liberação de memória no heap, e um coletor de lixo ou um alocador
  de arena esconde isso dele;
* costumam rodar de 2 a 20 vezes mais devagar e usar de 5 a 10 vezes mais memória, como no Go
  (com `-prod`, uma função expandida dentro de quem a chamou aparece como quem a chamou);
* não têm otimização na ligação com `-prod` (sem `-flto`): essa otimização roda depois da
  instrumentação do ThreadSanitizer e, no clang 15 e anteriores, transforma cópias de strings,
  arrays e structs de volta em leituras e escritas simples, que o detector não vê;
* definem `race`, então o código pode testar isso com `$if race ? {}`, e os arquivos `_d_race.v`
  entram nesses builds. Esse define é reservado: `-d race` sem `-race` é erro.

A variável de ambiente `VRACE` passa opções ao detector, no mesmo formato do `GORACE` do Go. Por
exemplo, `VRACE="halt_on_error=1"` para o programa na primeira condição de corrida,
`VRACE="log_path=/tmp/race"` grava os relatórios em `/tmp/race.<pid>` em vez do stderr, e
`VRACE="exitcode=1"` muda o status de saída. `TSAN_OPTIONS` aceita as mesmas opções e tem
prioridade sobre `VRACE`.

Em alguns kernels Linux, runtimes antigos do ThreadSanitizer param com
`FATAL: ThreadSanitizer: unexpected memory mapping`. Rode o programa com menos aleatoriedade no
espaço de endereços (`setarch $(uname -m) -R ./program`, ou `sudo sysctl vm.mmap_rnd_bits=28`),
ou use um compilador mais novo.
