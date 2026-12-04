+++
title = "Compilação condicional"
source = "docs.md#conditional-compilation"
translation_of_hash = "c3292b8246111588"
+++

# Compilação condicional {#conditional-compilation}

O objetivo deste recurso é dizer ao V para *não compilar* uma função, nem nenhuma chamada a
ela, no executável final, se uma flag própria não for passada.

O V continua verificando os tipos da função e de todas as chamadas, *mesmo* que elas não fiquem
no executável final por causa das flags -d passadas.

Para ver isso funcionando, rode o exemplo abaixo uma vez com `v run example.v` e depois de novo
com `v -d trace_logs run example.v`:
```v
@[if trace_logs ?]
fn elog(s string) {
	eprintln(s)
}

fn main() {
	elog('some expression: ${2 + 2}') // sem `-d trace_logs`, chamadas assim *nem* acontecem
	println('hi')
	elog('finish')
}
```

A compilação condicional com flags próprias também serve para produzir executáveis um pouco
diferentes, que compartilham a maior parte do código, mas em que parte da lógica só é
necessária às vezes. Por exemplo, um programa cliente/servidor de rede pode ser escrito assim:
```v ignore
fn act_as_client() { ... }
fn act_as_server() { ... }
fn main() {
	$if as_client ? {
		act_as_client()
	}
	$if as_server ? {
		act_as_server()
	}
}
```
Para gerar um executável `client.exe`, faça: `v -d as_client -o client.exe .`
Para gerar um executável `server.exe`, faça: `v -d as_server -o server.exe .`

## Pseudovariáveis de tempo de compilação {#compile-time-pseudo-variables}

O V também dá ao seu código acesso a um conjunto de pseudovariáveis string, que são
substituídas em tempo de compilação:

- `@FN` => substituída pelo nome da função V atual.
- `@METHOD` => substituída por ReceiverType.MethodName.
- `@MOD` => substituída pelo nome do módulo V atual.
- `@STRUCT` => substituída pelo nome da struct V atual.
- `@FILE` => substituída pelo caminho absoluto do arquivo-fonte V.
- `@DIR` => substituída pelo caminho absoluto da *pasta* onde está o arquivo-fonte V.
- `@LINE` => substituída pelo número da linha V onde aparece (como string).
- `@FILE_LINE` => como `@FILE:@LINE`, mas a parte do arquivo é um caminho relativo.
- `@LOCATION` => arquivo, linha e nome do módulo atual + função ou método; boa para logs.
- `@COLUMN` => substituída pela coluna onde aparece (como string).
- `@VEXE` => substituída pelo caminho do compilador V.
- `@VEXEROOT`  => substituída pela *pasta* onde está o executável do V (como string).
- `@VHASH`  => substituída pelo hash curto do commit do compilador V (como string).
- `@VCURRENTHASH` => parecida com `@VHASH`, mas muda quando o compilador é recompilado em outro
  commit (depois de mudanças locais, ou de usar git bisect etc.).
- `@VMOD_FILE` => substituída pelo conteúdo do arquivo v.mod mais próximo (como string).
- `@VMODHASH` => substituída pelo hash curto do commit, tirado do diretório .git ao lado do
  arquivo v.mod mais próximo (como string).
- `@VMODROOT` => substituída pela *pasta* onde está o arquivo v.mod mais próximo (como string).
- `@BUILD_DATE` => substituída pela data do build, por exemplo '2024-09-13' .
- `@BUILD_TIME` => substituída pela hora do build, por exemplo '12:32:07' .
- `@BUILD_TIMESTAMP` => substituída pelo timestamp do build, por exemplo '1726219885' .
- `@OS` => substituída pelo tipo de sistema operacional, por exemplo 'linux' .
- `@CCOMPILER` => substituída pelo tipo de compilador C, por exemplo 'gcc' .
- `@BACKEND` => substituída pelo backend atual da linguagem, por exemplo 'c' ou 'golang' .
- `@PLATFORM` => substituída pelo tipo de plataforma, por exemplo 'amd64' .

Nota: `@BUILD_DATE`, `@BUILD_TIME` e `@BUILD_TIMESTAMP` representam horários no fuso UTC. Por
padrão, elas se baseiam na hora atual da compilação/build. Dá para substituí-las definindo a
variável de ambiente `SOURCE_DATE_EPOCH`. Isso também é útil ao fazer releases, já que você
pode usar o equivalente disto no seu sistema/script de build:
`export SOURCE_DATE_EPOCH=$(git log -1 --pretty=%ct) ;` , e então usar `@BUILD_DATE` etc. dentro
do programa, por exemplo ao mostrar a informação de versão para os usuários. Veja também
https://reproducible-builds.org/docs/source-date-epoch/ .

As pseudovariáveis de tempo de compilação permitem fazer o exemplo a seguir, útil para depurar,
registrar ou rastrear o código:

```v
eprintln(@LOCATION)
```

Outro exemplo: embutir o nome e a versão do v.mod *dentro* do executável:

```v ignore
import v.vmod

vm := vmod.decode( @VMOD_FILE )!
eprintln('${vm.name} ${vm.version}\n${vm.description}')
```

Um programa que imprime o próprio código-fonte (um quine):
```v
print($embed_file(@FILE).to_string())
```

> [!NOTE]
> o arquivo pode ter qualquer código-fonte, sem problema, já que o arquivo inteiro é embutido no
> executável gerado ao compilá-lo. Note também que a impressão é feita com `print`, e não
> `println`, para não acrescentar uma quebra de linha que não existe no código-fonte.

Um programa que imprime quando foi compilado:
```v
import time

println('This program, was compiled at ${time.unix(@BUILD_TIMESTAMP.i64()).format_ss_milli()} .')
```

## Reflexão em tempo de compilação {#compile-time-reflection}

O `$` é usado como prefixo das operações de tempo de compilação (também chamadas de
"comptime").

Ter suporte embutido a JSON é bom, mas o V também permite criar serializadores eficientes para
qualquer formato de dados. O V tem construções `if` e `for` de tempo de compilação:

### <h4 id="comptime-type-metadata">Metadados de tipo</h4> {#h4-idcomptime-type-metadatatype-metadatah4}

Expressões de tipo comptime expõem metadados por campos como `.idx`, `.typ`, `.unaliased_typ`,
`.indirections`, `.key_type`, `.value_type`, `.element_type`, `.pointee_type`, `.payload_type` e
`.variant_types`.

```v
fn zero_payload[T](x ?T) T {
	return $zero(typeof(x).payload_type)
}

fn main() {
	value := ?int(123)
	assert zero_payload(value) == 0
	assert typeof[map[string]int]().key_type == typeof[string]().idx
	assert typeof[?&int]().payload_type == typeof[&int]().idx
}
```

`$zero(Type)` retorna o valor zero de uma expressão de tipo comptime.
`$new(Type)` retorna um ponteiro para um novo valor zero.

### <h4 id="comptime-fields">.fields</h4> {#h4-idcomptime-fieldsfieldsh4}

Você pode percorrer os campos de uma struct com `.fields`; isso também funciona com tipos
genéricos (por exemplo `T.fields`) e argumentos genéricos (por exemplo `param.fields` em
`fn gen[T](param T) {`).

O `.attrs` de cada campo é um array de strings. Dentro do laço de reflexão, você pode usar
`for attr in field.attrs` ou `for index, attr in field.attrs` para processar essas strings em
tempo de execução, inclusive com chamadas como `attr.split_any(':')`. O índice é do tipo `int`.

```v
struct User {
	name string
	age  int
}

fn main() {
	$for field in User.fields {
		$if field.typ is string {
			println('${field.name} is of type string')
		}
	}
}

// Saída:
// name is of type string
```

Um `$if` num laço de reflexão é decidido em tempo de compilação, separadamente para cada item.
A condição pode comparar os metadados da variável do laço com literais (`==`, `!=`, `<`, `>`,
`<=`, `>=`, `in`), verificar tipos com `is`, testar nomes com `.starts_with()`, `.ends_with()`,
`.contains()` e `.len`, e combinar tudo isso com `&&`, `||` e `!`. Cadeias de métodos de string
puros sobre strings literais ou de reflexão já substituídas também aceitam `all_before`,
`all_after`, `all_before_last`, `all_after_last`, `trim`, `trim_left`, `trim_right`, `trim_space`,
`trim_string_left`, `trim_string_right`, `replace`, `to_lower`, `to_upper` e `count`, quando todos
os argumentos são strings conhecidas em tempo de compilação. Essas operações escalares também
são resolvidas em expressões comuns e inicializadores de constantes. Os operandos podem ser
literais, strings de reflexão, constantes ou variáveis locais imutáveis inicializadas a partir
deles. Slices estáticos de string (`text[start..end]`) e `.len` também são resolvidos.
Variáveis locais mutáveis ficam para o tempo de execução; usar uma delas numa condição de
tempo de compilação é erro.

O `$for` pode percorrer o resultado de `split`, `split_any` ou `fields` de uma string conhecida em
tempo de compilação. Cada iteração liga a variável a uma string literal no próprio escopo. O
compilador desenrola o corpo sem alocar um array nem interpretar a string em tempo de execução:

```v
fn main() {
	path := 'GET /users/:id/posts'.all_after(' ').trim_left('/')
	$for segment in path.split('/') {
		$if !segment.starts_with(':') {
			println(segment)
		}
	}
}
```

Uma origem com operandos de tempo de execução ou operações não suportadas é erro. Arrays de
strings vindos dessas chamadas só são resolvidos como origem de `$for`. Uma condição que não
pode ser decidida em tempo de compilação é acusada como erro:

```v
struct User {
	name string
	age  int
}

fn main() {
	$for field in User.fields {
		// A operação de string é avaliada separadamente para cada campo refletido.
		$if field.name.to_upper() == 'AGE' {
			println('${field.name} is the age')
		}
	}
}

// Saída:
// age is the age
```

### <h4 id="comptime-values">.values</h4> {#h4-idcomptime-valuesvaluesh4}

Você pode ler os valores de um [Enum](type-declarations.md#enums) e os atributos deles.

```v
enum Color {
	red   @[RED]  // primeiro atributo
	blue  @[BLUE] // segundo atributo
}

fn main() {
	$for e in Color.values {
		println(e.name)
		println(e.attrs)
	}
}

// Saída:
// red
// ['RED']
// blue
// ['BLUE']
```

O membro `e.value` tem o valor real do enum, inclusive valores inicializados a partir de constantes
C. Esses valores vindos do C continuam simbólicos até a compilação C, então podem ser usados
em expressões de tempo de execução, mas o compilador V não consegue avaliá-los numa condição
`$if`. Isso também vale para membros copiados e para os sucessores implícitos. O enum de origem
pode ser declarado depois de um enum que copia os membros dele. Um inicializador explícito com
valor conhecido pelo V devolve a avaliação em tempo de compilação para aquele membro e os
sucessores dele. A aritmética simbólica preserva a largura de armazenamento dos inteiros e o
agrupamento de operadores do V, incluindo deslocamentos lógicos para a direita e resultado zero
para contagens de deslocamento negativas ou fora da faixa. Potências e chamadas de funções
`@[comptime]` em inicializadores de enum precisam poder ser avaliadas pelo V em tempo de
compilação; elas não podem depender de constantes C. Chamadas conhecidas são avaliadas mesmo
quando usadas ao lado de uma constante C em aritmética simbólica. Essas funções auxiliares de
enum aceitam declarações inteiras em sequência, atribuições simples e um único retorno final
de um só valor. Corpos com controle de fluxo, outras instruções ou variáveis locais que não
podem ser avaliadas são recusados, em vez de avaliados pela metade. Funções auxiliares
importadas resolvem as constantes e os tipos no arquivo e módulo onde foram declaradas; os
argumentos são avaliados no contexto do enum que as chama. Os avisos de conversão de inteiro para
enum exigem que o valor numérico de todos os membros seja conhecido pelo V; eles são omitidos em
enums com membros vindos do C.

### <h4 id="comptime-attrs">.attributes</h4> {#h4-idcomptime-attrsattributesh4}

Você pode ler os atributos de uma [Struct](structs.md).

```v
@[COLOR]
struct Foo {
	a int
}

fn main() {
	$for e in Foo.attributes {
		println(e)
	}
}

// Saída:
// StructAttribute{
//    name: 'COLOR'
//    has_arg: false
//    arg: ''
//    kind: plain
// }
```

### <h4 id="comptime-variants">.variants</h4> {#h4-idcomptime-variantsvariantsh4}

Você pode ler os tipos das variantes de um [Sum type](type-declarations.md#sum-types).

```v
type MySum = int | string

fn main() {
	$for v in MySum.variants {
		$if v.typ is int {
			println('has int type')
		} $else $if v.typ is string {
			println('has string type')
		}
	}
}

// Saída:
// has int type
// has string type
```

Dentro de um laço de variantes, `if value is variant` estreita as expressões para o tipo da carga
atual. Conjunções e guardas aninhadas mantêm todos os refinamentos ativos. Uma guarda mutável
mantém o armazenamento original do sum type disponível para nova atribuição. Cada iteração
deduz os próprios tipos das coleções locais; condições que usam metadados de reflexão de fora
são verificadas depois que esses metadados são substituídos. Comparações numéricas com
`variant.typ` usam o mesmo índice de tipo que `value.type_idx()`. Variantes option e result
expõem o índice de metadados do tipo embrulhado, preservando a profundidade de ponteiro.
Condições com valores de metadados locais são verificadas depois do desenrolamento, quando os
valores estão disponíveis. Os matches mantêm os refinamentos de cada braço enquanto os
metadados do laço são verificados. Guardas de declaração como `if payload := value` ligam a
carga desembrulhada no ramo de sucesso. Guardas option que saem do bloco também desembrulham a
carga para as instruções seguintes do mesmo bloco. Cada guarda se aplica à camada option
visível antes dela. Verificações de tipo em condições de laço, asserts e guardas que saem do
bloco preservam o tipo da carga option.

### <h4 id="comptime-methods">.methods</h4> {#h4-idcomptime-methodsmethodsh4}

Você pode obter informações sobre os métodos de uma struct.
Chamadas de método por reflexão executam o corpo normal do método, inclusive chamadas a módulos
importados e a funções auxiliares genéricas.

```v
struct Foo {
}

fn (f Foo) test() int {
	return 123
}

fn (f Foo) test2() string {
	return 'foo'
}

fn main() {
	foo := Foo{}
	$for m in Foo.methods {
		$if m.return_type is int {
			print('${m.name} returns int: ')
			println(foo.$method())
		} $else $if m.return_type is string {
			print('${m.name} returns string: ')
			println(foo.$method())
		}
	}
}

// Saída:
// test returns int: 123
// test2 returns string: foo
```

### <h4 id="comptime-method-params">.params</h4> {#h4-idcomptime-method-paramsparamsh4}

Você pode obter informações sobre os parâmetros dos métodos de uma struct.

Chamadas de método comptime genéricas exigem as mesmas regras de parâmetro ponteiro mutável que
as chamadas por um tipo de receiver concreto, inclusive chamadas repassadas por funções e
métodos genéricos. Um `mut param &T` explícito exige uma variável `&T` mutável, e não um
parâmetro valor `mut param T`.

Uma chamada de método por reflexão pode passar argumentos explícitos seguidos de `...args` para
preencher os parâmetros restantes. O espalhamento pode ser vazio quando o método não tem
parâmetros restantes. Os argumentos explícitos antes do espalhamento continuam seguindo as regras
de parâmetros `mut` do método.

Parâmetros finais declarados como `?T` podem ser omitidos numa chamada de método por reflexão.
Um alias de tipo option continua exigindo argumento explícito.

Dentro de um laço de reflexão `.methods`, `method.args` é um array, em tempo de execução, de
registros `FunctionParam`. Laços em tempo de execução sobre slices como `method.args[1..]`
mantêm o `name` e o `typ` de cada parâmetro.

O despacho em tempo de execução pode escolher chamadas com quantidades de argumentos diferentes
usando guardas com `method.args.len` ou `method.params.len`, inclusive combinadas com condições
de tempo de execução. Nesses ramos, as chamadas incompatíveis com a quantidade de parâmetros do
método atual são omitidas. As chamadas compatíveis continuam seguindo as regras de parâmetros
mutáveis. Métodos com um contexto veb implícito aceitam um contexto explícito antes dos
argumentos de rota declarados; esse contexto inserido não aparece nos metadados de `method.args`.

```v
struct Test {
}

fn (t Test) foo(arg1 int, arg2 string) {
}

fn main() {
	$for m in Test.methods {
		$for param in m.params {
			println('${typeof(param.typ).name}: ${param.name}')
		}
	}
}

// Saída:
// int: arg1
// string: arg2
```

Veja [`examples/compiletime/reflection.v`](/examples/compiletime/reflection.v)
para um exemplo mais completo.

## Código de tempo de compilação {#compile-time-code}

### Condição `$if` {#if-condition}

```v
fn main() {
	// Várias condições num mesmo ramo
	$if ios || android {
		println('Running on a mobile device!')
	}
	$if linux && x64 {
		println('64-bit Linux.')
	}
	// Uso como expressão
	os := $if windows { 'Windows' } $else { 'UNIX' }
	println('Using ${os}')
	// ramos $else-$if
	$if tinyc {
		println('tinyc')
	} $else $if clang {
		println('clang')
	} $else $if gcc {
		println('gcc')
	} $else {
		println('different compiler')
	}
	$if test {
		println('testing')
	}
	// v -cg ...
	$if debug {
		println('debugging')
	}
	// v -prod ...
	$if prod {
		println('production build')
	}
	// v -d option ...
	$if option ? {
		println('custom option')
	}
}
```

Para um `if` ser avaliado em tempo de compilação, ele precisa ter o prefixo `$`. Hoje ele pode
ser usado para detectar o sistema operacional, o compilador, a plataforma ou opções de
compilação. `$if debug` é uma opção especial, como `$if windows` ou `$if x32`; ela fica ligada
quando o programa é compilado com `v -g` ou `v -cg`. Se você usa um ifdef próprio, precisa de
`$if option ? {}` e de compilar com `v -d option`. Lista completa das opções embutidas:

| Sistema operacional            | Compiladores     | Plataformas                   | Outros                                        |
|--------------------------------|------------------|-------------------------------|-----------------------------------------------|
| `windows`, `linux`, `macos`    | `gcc`, `tinyc`   | `amd64`, `arm64`, `aarch64`   | `debug`, `prod`, `test`                       |
| `darwin`, `ios`, `bsd`         | `clang`, `mingw` | `i386`, `arm32`               | `js`, `glibc`, `prealloc`                     |
| `freebsd`, `openbsd`, `netbsd` | `msvc`           | `rv64`, `rv32`, `s390x`       | `no_bounds_checking`, `freestanding`          |
| `android`, `mach`, `dragonfly` | `cplusplus`      | `ppc64le`                     | `no_segfault_handler`, `no_backtrace`         |
| `gnu`, `hpux`, `haiku`, `qnx`  |                  | `x64`, `x32`                  | `no_main`, `fast_math`, `apk`, `threads`      |
| `solaris`, `termux`            |                  | `little_endian`, `big_endian` | `js_node`, `js_browser`, `js_freestanding`    |
| `serenity`, `vinix`, `plan9`   |                  |                               | `interpreter`, `es5`, `profile`, `wasm32`     |
|                                |                  |                               | `wasm32_emscripten`, `wasm32_wasi`            |
|                                |                  |                               | `native`, `autofree`                          |

`glibc` e `musl` descrevem a biblioteca C com que o programa gerado é ligado. Num build Linux
nativo que o próprio V compila e liga, o V deduz a libc da máquina. Essa dedução, de
propósito, não vale para saída só em C ou em objeto, projetos C gerados, saída portátil
`-os cross` ou um alvo estrangeiro, porque outra toolchain pode ligar esses artefatos. Passe
`-glibc` ou `-musl` quando a libc do alvo for conhecida; `-cc musl-gcc` também implica `-musl`.
Esta última habilita verificações opcionais como `$if musl ? {`.

### `$embed_file` {#embed_file}

```v ignore
import os
fn main() {
	embedded_file := $embed_file('v.png')
	os.write_file('exported.png', embedded_file.to_string())!
}
```

O V pode embutir qualquer arquivo no executável com a chamada de tempo de compilação
`$embed_file(<path>)`. Os caminhos podem ser absolutos ou relativos ao arquivo-fonte.

Os caminhos também podem usar as pseudovariáveis de tempo de compilação `@VEXEROOT`,
`@VMODROOT`, `@DIR`, `$d` e `$env`.

```v ignore
logo := $embed_file('@VEXEROOT/examples/assets/logo.png')
```

O conteúdo inteiro do arquivo só é embutido em builds com `-prod` (e na saída C portátil
`-os cross`). Um build normal de desenvolvimento guarda só o caminho do arquivo, e o arquivo é
carregado desse caminho *na primeira vez* que o programa chama `embedded_file.data()` em tempo de
execução. Isso deixa as recompilações baratas e permite mudar o arquivo num editor externo sem
recompilar o programa. `embedded_file.len` é o tamanho do arquivo no momento da compilação, até
o arquivo ser carregado. Depois disso, é o tamanho do que foi carregado.

Como o caminho guardado aponta para a máquina onde o programa foi compilado, um build de
desenvolvimento aborta com `panic` quando roda onde esse arquivo não existe, por exemplo em outro
computador, ou depois de uma compilação cruzada para outro sistema. Use `-prod` em tudo o que
você distribuir.

Embutir um arquivo no executável aumenta o tamanho dele, mas o deixa mais independente e, por
isso, mais fácil de distribuir. Quando isso acontece (com `-prod`), `embedded_file.data()` *não
faz nenhuma E/S* e sempre retorna os mesmos dados.

Com `-prod`, um arquivo embutido grande é guardado pela diretiva `.incbin` do assembler: o V grava
os bytes num arquivo, monta um pequeno `.S` que o inclui e liga o objeto resultante junto com o C
gerado, para que o compilador C nunca precise interpretar os bytes como inicializador de array.
Isso acontece quando o build liga de forma nativa com GCC, Clang ou MinGW, ou com TCC mirando a
própria máquina em sistemas que não são macOS nem Windows, quando há um compilador compatível
com GCC ou Clang instalado. Em alvos ELF, o objeto com os dados marca a pilha como não
executável. Saída em C ou em objeto (`-o file.c`, `-o file.o`, `-generate-c-project`), alvos
MSVC, iOS e WebAssembly, e um alvo Windows compilado em outro sistema mantêm a forma de array.
Builds com TCC no macOS e no Windows, e builds com TCC para outro sistema ou arquitetura, também.
`-keepc`, um `-b c` explícito e `-dump-c-flags` também mantêm a forma de array, para que a
saída guardada não dependa de arquivos objeto temporários. `-d no_incbin` escolhe a forma de
array em todos os casos.

O `$embed_file` aceita compressão do arquivo embutido ao compilar com `-prod`.
Por enquanto só há um tipo de compressão: `zlib`.

```v ignore
import os
fn main() {
	embedded_file := $embed_file('x.css', .zlib) // comprimido com zlib
	os.write_file('exported.css', embedded_file.to_string())!
}
```

Nota: comprimir arquivos binários como png ou zip normalmente não traz muito ganho e, em alguns
casos, pode até ocupar mais espaço no executável final, já que eles já são comprimidos.

O `$embed_file` retorna [EmbedFileData](https://modules.vlang.io/v.embed_file.html#EmbedFileData),
que pode ser usado para obter o conteúdo do arquivo como `string` ou `[]u8`. O método `.data()`
dele também aceita valores imutáveis e constantes, e retorna um ponteiro para bytes.

Use o valor retornado: descartar o `$embed_file` como instrução é erro, inclusive quando ele é
o valor alternativo de uma expressão `or` não usada com blocos `or` aninhados. Passá-lo como
argumento de uma chamada consome o valor, mesmo quando a chamada tem um bloco `or`.

### `$tmpl` para embutir e interpretar arquivos de template do V {#tmpl-for-embedding-and-parsing-v-template-files}

O V tem uma linguagem de template simples para templates de texto e html, que podem ser embutidos
facilmente com `$tmpl('path/to/template.txt')`: o caminho também pode vir de uma expressão string
de tempo de compilação, como uma concatenação, `os.path_separator` ou `os.join_path(...)`.

```v ignore
fn build() string {
	name := 'Peter'
	age := 25
	numbers := [1, 2, 3]
	return $tmpl('1.txt')
}

fn main() {
	println(build())
}
```

1.txt:

```
name: @name

age: @age

numbers: @numbers

@for number in numbers
  @number
@end
```

saída:

```
name: Peter

age: 25

numbers: [1, 2, 3]

1
2
3
```

Mais [detalhes](https://github.com/vlang/v/blob/master/vlib/v/TEMPLATES.md)

### `$env` {#env}

```v
module main

fn main() {
	compile_time_env := $env('ENV_VAR')
	println(compile_time_env)
}
```

O V pode trazer valores de variáveis de ambiente em tempo de compilação.
`$env('ENV_VAR')` também pode ser usado nas instruções `#flag` e `#include` do nível de cima:
`#flag linux -I $env('JAVA_HOME')/include`.

### `$d` {#d}

O V pode trazer, em tempo de compilação, valores de defines `-d ident=value` passados ao
compilador na linha de comando. Você também pode passar `-d ident`, que significa o mesmo que
`-d ident=true`.

O modo de compilação `-ownership` fornece `ownership` como opção própria visível para o alvo.
Isso habilita os ramos `$if ownership ? {}` e inclui os arquivos `*_d_ownership.v`.

Para pegar o valor no código, use `$d('ident', default)`, onde `default` pode ser `false` para
booleanos, `0` ou `123` para números i64, `0.0` ou `113.0` para números f64 e `'a string'` para
strings.

Quando a flag não é passada na linha de comando, `$d()` retorna o valor `default` informado como
*segundo* argumento.

```v
module main

const my_i64 = $d('my_i64', 1024)

fn main() {
	compile_time_value := $d('my_string', 'V')
	println(compile_time_value)
	println(my_i64)
}
```

Rodar o código acima com `v run .` mostra:
```
V
1024
```

Rodar o código acima com `v -d my_i64=4096 -d my_string="V rocks" run .` mostra:
```
V rocks
4096
```

Um exemplo de uso dos valores padrão, que precisam ser literais *puros*:
```v
fn main() {
	val_str := $d('id_str', 'value') // pode ser mudado com `-d id_str="my id"`
	val_f64 := $d('id_f64', 42.0) // pode ser mudado com `-d id_f64=84.0`
	val_i64 := $d('id_i64', 56) // pode ser mudado com `-d id_i64=123`
	val_bool := $d('id_bool', false) // pode ser mudado com `-d id_bool=true`
	val_char := $d('id_char', `f`) // pode ser mudado com `-d id_char=v`
	println(val_str)
	println(val_f64)
	println(val_i64)
	println(val_bool)
	println(rune(val_char))
}
```

`$d('ident','value')` também pode ser usado em instruções do nível de cima, como `#flag` e
`#include`: `#flag linux -I $d('my_include','/usr')/include`. Nessas instruções, o valor padrão
do `$d` deve ser uma `string` literal.

`$d('ident', false)` também pode ser usado dentro de instruções `$if $d('ident', false) {`, o
que permite ligar e desligar trechos do código em tempo de compilação, sem mudar o código-fonte
nem manter versões diferentes dele.

### `$compile_error` e `$compile_warn` {#compile_error-and-compile_warn}

Essas duas funções comptime são muito úteis para mostrar erros e avisos próprios em tempo de
compilação.

Erros e avisos de compilação no nível de cima de módulos importados são avaliados mesmo quando
nenhuma função deles é chamada.

As duas recebem como único argumento uma string literal com a mensagem a mostrar:

```v failcompile nofmt
// x.v
module main

$if linux {
    $compile_error('Linux is not supported')
}

fn main() {
}

$ v run x.v
x.v:4:5: error: Linux is not supported
    2 |
    3 | $if linux {
    4 |     $compile_error('Linux is not supported')
      |     ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    5 | }
    6 |
```

## Tipos de tempo de compilação {#compile-time-types}

Os tipos de tempo de compilação agrupam vários tipos num tipo geral, de nível mais alto. Isso
é útil em funções com parâmetros genéricos, em que o tipo de entrada precisa ter uma
propriedade específica, por exemplo o atributo `.len` dos arrays.

O V suporta estes tipos de tempo de compilação:

- `$alias` => corresponde a [Aliases de tipo](type-declarations.md#type-aliases).
- `$array` => corresponde a [Arrays](v-types.md#arrays) e
  [Arrays de tamanho fixo](v-types.md#fixed-size-arrays).
- `$array_dynamic` => corresponde a [Arrays](v-types.md#arrays), mas não a
  [Arrays de tamanho fixo](v-types.md#fixed-size-arrays).
- `$array_fixed` => corresponde a [Arrays de tamanho fixo](v-types.md#fixed-size-arrays), mas não
  a
  [Arrays](v-types.md#arrays)
- `$enum` => corresponde a [Enums](type-declarations.md#enums).
- `$float` => corresponde a `f32`, `f64` e literais de ponto flutuante.
- `$function` => corresponde a [Tipos função](type-declarations.md#function-types).
- `$int` => corresponde a `int`, `i8`, `i16`, `i32`, `i64`, `u8`, `u16`, `u32`, `u64`, `uint`
  e literais inteiros.
- `$interface` => corresponde a [Interfaces](type-declarations.md#interfaces).
- `$map` => corresponde a [Maps](v-types.md#maps).
- `$option` => corresponde a
  [Tipos option](type-declarations.md#optionresult-types-and-error-handling).
- `$shared` => corresponde a [Tipos shared](concurrency.md#shared-objects).
- `$struct` => corresponde a [Structs](structs.md).
- `$sumtype` => corresponde a [Sum types](type-declarations.md#sum-types).
- `$string` => corresponde a [Strings](v-types.md#strings).
- `$pointer` => corresponde a [Tipos referência](references.md).
- `$voidptr` => corresponde ao `void*` do C.

## Arquivos específicos de ambiente {#environment-specific-files}

Se um arquivo tem um sufixo específico de ambiente, ele só é compilado para aquele ambiente.

- `.js.v` => usado só pelo backend JS. Esses arquivos podem ter código JS.
- `.c.v` => usado só pelo backend C. Esses arquivos podem ter código C.
- `.native.v` => usado só pelo backend nativo do V.
- `_nix.c.v` => usado só em sistemas Unix (não Windows).
- `_bsd.c.v` => usado só em macOS, FreeBSD, OpenBSD, NetBSD e DragonFly.
- `_${os}.c.v` => usado só no sistema `os` indicado.
  Por exemplo, `_windows.c.v` só é usado ao compilar no Windows, ou com `-os windows`.
- `_default.c.v` => usado só se NÃO houver um arquivo de plataforma mais específico.
  Por exemplo, se você tem `file_linux.c.v` e `file_default.c.v` e está compilando para linux,
  só `file_linux.c.v` é usado, e `file_default.c.v` é ignorado.
  Os arquivos específicos de BSD seguem esta ordem, do mais para o menos específico:
  `_${os}.c.v`, `_bsd.c.v`, `_nix.c.v` e, por fim, `_default.c.v`.

Um exemplo mais completo:

`main.v`:

```v ignore
module main
fn main() { println(message) }
```

`main_default.c.v`:

```v ignore
module main
const message = 'Hello world'
```

`main_linux.c.v`:

```v ignore
module main
const message = 'Hello linux'
```

`main_windows.c.v`:

```v ignore
module main
const message = 'Hello windows'
```

Com o exemplo acima:

- compilando para Windows, você recebe `Hello windows`
- compilando para Linux, você recebe `Hello linux`
- compilando para qualquer outra plataforma, você recebe a mensagem geral `Hello world`.

- `_d_customflag.v` => usado *só* se você passar `-d customflag` ao V.
  Corresponde a `$if customflag ? {}`, mas para um arquivo inteiro, e não só um bloco.
  `customflag` deve ser um identificador snake_case; não pode ter caracteres quaisquer (só letras
  latinas minúsculas + números + `_`).
  > **Nota**
  >
  > Um sufixo combinado como `_d_customflag_linux.c.v` não funciona.
> Se você precisa de um arquivo com flag própria que tenha código dependente de plataforma, use
  > o sufixo `_d_customflag.v` e, dentro dele, blocos condicionais de tempo de compilação que
  > dependem da plataforma, como `$if linux {}` etc.

- `_notd_customflag.v` => parecido com _d_customflag.v, mas usado *só* se você NÃO passar
  `-d customflag` ao V.

Veja também [Compilação cruzada](../advanced/cross-compilation.md).
