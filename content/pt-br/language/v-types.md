+++
title = "Tipos do V"
source = "docs.md#v-types"
translation_of_hash = "4145db16cea938c8"
+++

# Tipos do V {#v-types}

## Tipos primitivos {#primitive-types}

```v ignore
bool

string

i8    i16  i32  i64  i128
u8    u16  u32  u64  u128

int, uint // inteiros com e sem sinal, com a largura da plataforma

rune // representa um code point Unicode

f32 f64

voidptr // este é usado principalmente para [interoperabilidade com C](#v-and-c)
```

> [!NOTE]
> `int` é um inteiro com sinal com a largura da plataforma: 64 bits em alvos de 64 bits e
> 32 bits em alvos de 32 bits. Use `i32` ou `i64` quando precisar de uma largura fixa. Conversões
> de literais inteiros para `int` são verificadas contra a largura da plataforma de destino.
> Builds nativos para ARM64 usam a mesma largura da plataforma para `int`, `min_int` e `max_int`.
> `uint` tem a mesma largura e não tem sinal.

`isize` e `usize` estão obsoletos. Troque `isize` por `int` e `usize` por `uint`.
Use `uint` para endereços de ponteiros e valores `size_t` do C, para preservar
toda a faixa sem sinal. As grafias antigas ainda compilam, com avisos de obsolescência.
A subtração de ponteiros retorna `int`, inclusive em código C traduzido.

## Inteiros de 128 bits {#128-bit-integers}

O backend nativo para ARM64 compara `i128` e `u128` usando as duas metades de 64 bits.
A ordenação com sinal usa o sinal da metade alta; a igualdade compara todos os bits.
A ordenação segue o sinal (com ou sem) do operando de 128 bits mais à esquerda, como no backend
C.

`i128` e `u128` guardam 128 bits. Os operadores de sempre funcionam com eles: aritméticos,
bit a bit, deslocamentos, comparações e conversões de e para os outros tipos numéricos.

```v
fn main() {
	total := u128(1) << 100 // 2^100
	assert total / u128(4) == u128(1) << 98
	assert (u128(1) << 127) * u128(2) == u128(0) // dá a volta em 128 bits
	assert i128(-8) >> 1 == i128(-4) // mantém o sinal
	assert i128(-8) >>> 1 == (u128(1) << 127) - u128(4)
}
```

Um deslocamento de 128 ou mais dá `0`. A quantidade é lida com a sua própria largura, então uma
quantidade que não cabe em 64 bits desloca tudo para fora, em vez de ser confundida com um número
pequeno. `>>` sobre um valor negativo com sinal é um deslocamento aritmético, então dá `-1`
quando o valor fica todo com bits 1, enquanto `>>>` lê os mesmos bits como sem sinal e o resultado
é um `u128`, qualquer que seja o sinal do operando. Divisão ou resto por zero causa `panic`, como
nos outros tipos inteiros, e o estouro dá a volta.

O compilador não exige um tipo C de 128 bits. Cada operação vira uma chamada a uma pequena
função auxiliar, e essa função tem duas implementações: o `__int128` do próprio compilador
C, onde o conjunto de ferramentas C tem suporte a ele, e outra montada com metades de 64 bits nos
demais casos, em que um valor de 128 bits é uma struct. A ABI do MSVC usa essa representação com
struct tanto com o MSVC quanto com o `clang-cl`; o runtime dela não fornece as funções
auxiliares nativas de divisão de 128 bits do Clang. GCC e Clang para outras ABIs continuam usando
o tipo nativo onde ele existe. As duas implementações dão a mesma resposta, até no
arredondamento de uma conversão para `f64`: o valor de 128 bits inteiro é arredondado uma vez, em
vez de cada metade separadamente. Passe `-d v3_no_native_int128` para forçar a implementação
portável num compilador que tem o tipo nativo.

Funções C que trocam esses valores com o V precisam usar declarações compatíveis com a
representação escolhida, inclusive a representação com struct no `clang-cl`.

Arrays gerenciados de inteiros largos, e structs que os contêm, mantêm o alinhamento de 16 bytes
dos elementos em alvos de 32 e de 64 bits, inclusive depois de crescer ou de serem clonados.

A impressão funciona por `str()`, então `println` e a interpolação de strings mostram o
valor decimal, inclusive o menor `i128`, que não tem um correspondente positivo.

Um literal que precisa de mais de 64 bits pode ser escrito diretamente e mantém o seu
valor exato:

```v
fn main() {
	assert u128(31732946804115296442105984367).str() == '31732946804115296442105984367'
}
```

No compilador, os dígitos são divididos em duas metades, então o compilador C nunca
vê uma constante que ele cortaria em silêncio para os seus 64 bits baixos. Um valor fora
da faixa do tipo de destino é erro: `u128(2^128)` é rejeitado em vez de
dar a volta, e `i128(-2^127)` é permitido porque é o mínimo.
Literais negativos mantêm a sua magnitude completa antes da negação, inclusive valores abaixo
do mínimo de `i64`: `i128(-9223372036854775809)` é exatamente -9223372036854775809.

Um literal sozinho continua seguindo a regra que vale para todos os outros inteiros do V, então
ele precisa de uma conversão explícita.

A escada de promoção tem uma linha para os dois tipos novos, então `wide + u64(1)` é um `u128`
e mantém os 128 bits, e perguntar o tipo da expressão também responde `u128`. Um operando mais
estreito é ampliado de acordo com o seu próprio sinal, então `i128(0) + u64(0xffffffffffffffff)`
é 2^64 - 1, e não -1.

As conversões de sempre estão disponíveis, então texto, hexadecimal e binário funcionam com um
valor de 128 bits:

```v
fn main() {
	wide := u128(1) << 100
	assert '12345'.u128() == u128(12345)
	assert wide.hex() == '10000000000000000000000000'
	assert wide.bin().len == 101
}
```

Especificadores de formato funcionam com um valor de 128 bits, e um map desses valores imprime os
seus valores:

```v
fn main() {
	wide := (u128(1) << 100) + u128(255)
	assert '${wide:08x}' == '100000000000000000000000ff'
	m := {
		'a': wide
	}
	assert m.str().contains('100000000000000000000000ff')
}
```

O `str_base` cobre as bases que um especificador não consegue escrever: `wide.str_base(2)` escreve
o valor em binário, e `char_str` escreve o code point dos bits baixos.

`typeof` e um método chamado sobre uma expressão com larguras misturadas usam o operando mais
largo: `typeof(x + u64(1))` é `u128`, e `(x + u64(1)).str()` mantém todos os seus dígitos. Só
`json` e `json2` ainda não têm codificador para esses tipos.

Existe uma exceção à regra de que todos os operadores
do V precisam de valores do mesmo tipo dos dois lados. Um tipo primitivo pequeno
de um lado pode ser promovido automaticamente se couber
inteiro na faixa de valores do tipo do outro lado.
Estas são as possibilidades permitidas:

```v ignore
   i8 → i16 → int → i64
                  ↘     ↘
                    f32 → f64
                  ↗     ↗
   u8 → u16 → u32 → u64 ⬎
      ↘     ↘     ↘      ptr
   i8 → i16 → int → i64 ⬏
```

Um valor `int`, por exemplo, pode ser promovido automaticamente para `f64` ou `i64`, mas não para
`u32` (`u32` significaria perder o sinal dos valores negativos). A promoção de `int` para `f32`,
porém, hoje é feita automaticamente (mas pode causar perda de precisão em valores grandes).

Literais como `123` ou `4.56` são tratados de um jeito especial. Eles não
causam promoção de tipo, mas assumem `int` e `f64`,
respectivamente, quando o tipo deles precisa ser decidido:

```v nofmt
u := u16(12)
v := 13 + u    // v é do tipo `u16` - sem promoção
x := f32(45.6)
y := x + 3.14  // y é do tipo `f32` - sem promoção
a := 75        // a é do tipo `int` - padrão para literal inteiro
b := 14.7      // b é do tipo `f64` - padrão para literal de ponto flutuante
c := u + a     // c é do tipo `int` - promoção automática do valor de `u`
d := b + x     // d é do tipo `f64` - promoção automática do valor de `x`
```

## Strings {#strings}

Em V, as strings são codificadas em UTF-8 e são imutáveis (somente leitura) por padrão:

```v
s := 'hello 🌎' // o emoji do mundo ocupa 4 bytes, e o tamanho da string é contado em bytes
assert s.len == 10

arr := s.bytes() // converte `string` para `[]u8`
assert arr.len == 10

s2 := arr.bytestr() // converte `[]u8` para `string`
assert s2 == s

name := 'Bob'
assert name.len == 3
// o índice dá um byte, u8(66) == `B`
assert name[0] == u8(66)
// o fatiamento dá a string 'ob'
assert name[1..3] == 'ob'

// códigos de escape
// escape de caracteres especiais como em C
windows_newline := '\r\n'
assert windows_newline.len == 2

// bytes arbitrários podem ser escritos diretamente com a notação `\x##`, em que `#` é
// um dígito hexadecimal
aardvark_str := '\x61ardvark'
assert aardvark_str == 'aardvark'
assert '\xc0'[0] == u8(0xc0)

// ou com o escape octal `\###`, em que `#` é um dígito octal
aardvark_str2 := '\141ardvark'
assert aardvark_str2 == 'aardvark'

// Unicode pode ser escrito diretamente como `\u####`, em que # é um dígito hexadecimal,
// e é convertido internamente para a sua representação UTF-8
star_str := '\u2605' // ★
assert star_str == '★'
// UTF-8 também pode ser escrito assim, byte a byte.
assert star_str == '\xe2\x98\x85'
```

Como as strings são imutáveis, você não pode mudar diretamente os caracteres de uma string:

```v failcompile
mut s := 'hello 🌎'
s[0] = `H` // não é permitido
```

> error: cannot assign to `s[i]` since V strings are immutable

Repare que o índice de uma string normalmente produz um `u8` (byte), e não uma `rune` nem outra
`string`. Os índices correspondem a _bytes_ da string, não a code points Unicode. Se quiser
converter o `u8` em `string`, use o método `.ascii_str()` do `u8`:

```v
country := 'Netherlands'
println(country[0]) // Saída: 78
println(country[0].ascii_str()) // Saída: N
```

Mas é fácil obter as runes de uma string com o método `runes()`, que retorna um
array com os caracteres UTF-8 da string. Esse array pode ser indexado. Só lembre que
o array de `rune` pode ter menos índices do que a string tem bytes, se houver
caracteres fora do ASCII.

```v
mut s := 'hello 🌎'
// a string tem 10 bytes (como visto acima), mas só 7 runes, porque o emoji do mundo
// conta como uma só `rune` (um caractere Unicode)
assert s.runes().len == 7
println(s.runes()[6])
```

Se você precisa do code point de um índice específico da `string`, ou de processamento e
conversões UTF-8 mais avançados, veja o módulo
[vlib/encoding/utf8](https://modules.vlang.io/encoding.utf8.html).

Strings podem ser escritas com aspas simples ou duplas. Para manter a consistência, o `vfmt`
converte aspas duplas em simples, a menos que a string contenha uma aspa simples.

Coloque `r` na frente para strings cruas (raw). Os escapes não são tratados, então você recebe
exatamente o que digitou:

```v
s := r'hello\nworld' // o `\n` é mantido como dois caracteres
println(s) // "hello\nworld"
```

É fácil converter strings em inteiros:

```v
s := '42'
n := s.int() // 42

// todos os formatos de literal inteiro são aceitos
assert '0xc3'.int() == 195
assert '0o10'.int() == 8
assert '0b1111_0000_1010'.int() == 3850
assert '-0b1111_0000_1010'.int() == -3850
```

Para processamento e conversões de `string` mais avançados, veja o módulo
[vlib/strconv](https://modules.vlang.io/strconv.html).

Um laço como `for part in s.split(',') { ... }` avalia a origem uma vez e usa uma cópia dos bytes
dela tirada antes de o corpo do laço rodar. Reatribuir a origem ou mudar a memória compartilhada
dentro do corpo não afeta as partes seguintes. Cada parte é uma cópia independente terminada em
NUL, mesmo quando o compilador gera as partes sob demanda em vez de montar um array antes.

### Interpolação de strings {#string-interpolation}

A interpolação de arrays resolve cada elemento no módulo em que ele foi declarado, inclusive
quando outro módulo importado declara um enum com o mesmo nome de tipo.

A sintaxe básica da interpolação é bem simples: use `${` antes do nome da variável e `}`
depois. A variável é convertida em string e inserida no literal:

```v
name := 'Bob'
println('Hello, ${name}!') // Hello, Bob!
```

Também funciona com campos: `'age = ${user.age}'`. Você pode usar expressões mais complexas
também: `'can register = ${user.age > 13}'`.

Especificadores de formato parecidos com os do `printf()` do C também são aceitos. `f`, `g`, `x`,
`o`, `b` etc. são opcionais e definem o formato da saída. O compilador cuida do tamanho de
armazenamento, então não existe `hd` nem `llu`.

Para usar um especificador de formato, siga este padrão:

`${varname:[flags][width][.precision][type]}`

- flags: zero ou mais destas: `-` para alinhar a saída à esquerda dentro do campo, `0` para usar
  `0` como caractere de preenchimento em vez do espaço padrão, e `+` para mostrar
  o sinal de inteiros decimais e de números de ponto flutuante com largura ou precisão.
A flag `+` pode ser combinada com `-` e `0` em qualquer ordem; o alinhamento à esquerda usa
espaços
  no final mesmo quando `0` também está presente.
  > **Note**
  >
  > O V hoje não aceita `'` nem `#` como flags de formato.
- width (largura): um inteiro que define a largura mínima de todo o campo na saída. Para
larguras definidas em tempo de execução, coloque uma expressão `int` entre parênteses, por
exemplo `${name:(width)}`.
- precision (precisão): um inteiro precedido de `.` garante essa quantidade de dígitos depois da
  vírgula
  decimal, sem zeros insignificantes no final. Se quiser mostrar os zeros insignificantes,
  acrescente o especificador `f` à precisão (veja os exemplos abaixo). Só vale para variáveis
de ponto flutuante e é ignorada em variáveis inteiras. Precisões em tempo de execução usam a
mesma forma
  entre parênteses, por exemplo `${value:(width).(precision)f}`.
O zero negativo mantém o sinal ao ser formatado, inclusive quando os zeros do final são omitidos.
- type (tipo): `f` e `F` indicam que a entrada é de ponto flutuante e deve ser mostrada assim; `e`
  e `E` indicam
que a entrada é de ponto flutuante e deve ser mostrada como expoente (parcialmente quebrado); `g`
e `G` indicam que a entrada é de ponto flutuante, e a saída usa notação comum para valores
pequenos e notação de expoente para valores grandes; `d` indica que a entrada é inteira e deve
ser mostrada com dígitos
  na base 10; `x` e `X` exigem um inteiro e o mostram em dígitos hexadecimais; `o` exige um
  inteiro e o mostra em dígitos octais; `b` exige um inteiro e o mostra em dígitos
  binários; `s` exige uma string (quase nunca é usado).

  > **Note**
  >
> Quando um tipo numérico pode mostrar letras, como em strings hexadecimais ou em valores
especiais
  > como `infinity`, a versão minúscula do tipo força letras minúsculas e a
  > versão maiúscula força letras maiúsculas.

  > **Note**
  >
> Na maioria dos casos, é melhor deixar o tipo do formato vazio. Números de ponto flutuante são
mostrados
  > por padrão como `g`, inteiros por padrão como `d`, e `s` quase sempre é redundante.
  > Só há três casos em que é recomendado especificar o tipo:

- strings de formato são analisadas em tempo de compilação, então especificar o tipo ajuda a
  detectar erros nesse momento
- strings de formato usam por padrão letras minúsculas nos dígitos hexadecimais e no `e` dos
  expoentes. Use um
  tipo maiúsculo para forçar dígitos hexadecimais maiúsculos e um `E` maiúsculo nos expoentes.
- strings de formato são o jeito mais prático de obter strings hexadecimais, binárias ou octais
  de um inteiro.

Veja
[Format Placeholder Specification](https://en.wikipedia.org/wiki/Printf_format_string#Format_placeholder_specification)
(em inglês) para mais informações.

A interpolação científica de ponto flutuante (`e`, `E`, `g` ou `G`) usa pelo menos dois dígitos
no expoente, sem zeros extras à esquerda, inclusive quando uma precisão é especificada.

```v
x := 123.4567
println('[${x:.2}]') // arredonda para duas casas decimais => [123.46]
println('[${x:10}]') // alinha à direita com espaços à esquerda => [   123.457]
println('[${int(x):-10}]') // alinha à esquerda com espaços à direita => [123       ]
println('[${int(x):010}]') // preenche com zeros à esquerda => [0000000123]
println('[${int(x):+05}]') // inclui o sinal na largura preenchida => [+0123]
println('[${x:+08.2f}]') // sinal, preenchimento com zeros e precisão => [+0123.46]
println('[${x:-+010.2f}]') // sinal e alinhamento à esquerda têm prioridade sobre o preenchimento com zeros => [+123.46   ]
println('[${int(x):b}]') // saída em binário => [1111011]
println('[${int(x):o}]') // saída em octal => [173]
println('[${int(x):X}]') // saída em hexadecimal maiúsculo => [7B]

println('[${10.0000:.2}]') // remove os 0s insignificantes do final => [10]
println('[${10.0000:.2f}]') // mostra os 0s do final, mesmo sem mudarem o número => [10.00]
```

O V também tem as opções `r` e `R`, que repetem a string o número de vezes indicado.

```v
println('[${'abc':3r}]') // [abcabcabc]
println('[${'abc':3R}]') // [ABCABCABC]
```

### Operadores de string {#string-operators}

```v
name := 'Bob'
bobby := name + 'by' // + concatena strings
println(bobby) // "Bobby"
mut s := 'hello '
s += 'world' // `+=` acrescenta ao final de uma string
println(s) // "hello world"
```

Todos os operadores em V precisam de valores do mesmo tipo dos dois lados. Você não pode
concatenar um inteiro a uma string:

```v failcompile
age := 10
println('age = ' + age) // não é permitido
```

> error: infix expr: cannot use `int` (right expression) as `string`

É preciso converter `age` para `string`:

```v
age := 11
println('age = ' + age.str())
```

ou usar interpolação de strings (o preferido):

```v
age := 12
println('age = ${age}')
```

Veja todos os métodos de [string](https://modules.vlang.io/builtin.html#string)
e os módulos relacionados [strings](https://modules.vlang.io/strings.html) e
[strconv](https://modules.vlang.io/strconv.html).

## Runes {#runes}

Uma `rune` representa um único caractere Unicode codificado em UTF-32 e é um apelido de `u32`.
Para escrevê-las, use <code>`</code> (crases):

```v
rocket := `🚀`
```

Uma `rune` pode ser convertida numa string UTF-8 com o método `.str()`.

```v
rocket := `🚀`
assert rocket.str() == '🚀'
```

Uma `rune` pode ser convertida em bytes UTF-8 com o método `.bytes()`.

```v
rocket := `🚀`
assert rocket.bytes() == [u8(0xf0), 0x9f, 0x9a, 0x80]
```

Sequências de escape hexadecimais, Unicode e octais também funcionam num literal de `rune`:

```v
assert `\x61` == `a`
assert `\141` == `a`
assert `\u0061` == `a`

// literais de vários bytes também funcionam
assert `\u2605` == `★`
assert `\u2605`.bytes() == [u8(0xe2), 0x98, 0x85]
assert `\xe2\x98\x85`.bytes() == [u8(0xe2), 0x98, 0x85]
assert `\342\230\205`.bytes() == [u8(0xe2), 0x98, 0x85]
```

Os literais de `rune` usam a mesma sintaxe de escape das strings, mas só podem guardar um
caractere Unicode. Por isso, se o seu código não especificar um único caractere Unicode, você
recebe um erro em tempo de compilação.

Lembre também que as strings são indexadas por bytes, não por runes, então cuidado:

```v
rocket_string := '🚀'
assert rocket_string[0] != `🚀`
assert 'aloha!'[0] == `a`
```

Uma string pode ser convertida em runes com o método `.runes()`.

```v
hello := 'Hello World 👋'
hello_runes := hello.runes() // [`H`, `e`, `l`, `l`, `o`, ` `, `W`, `o`, `r`, `l`, `d`, ` `, `👋`]
assert hello_runes.string() == hello
```

## Números {#numbers}

```v
a := 123
```

Isso atribui o valor 123 a `a`. Por padrão, `a` terá o
tipo `int`.

Você também pode usar notação hexadecimal, binária ou octal em literais inteiros:

```v
a := 0x7B
b := 0b01111011
c := 0o173
```

Todas essas variáveis recebem o mesmo valor, 123. Todas terão o tipo
`int`, qualquer que seja a notação usada.

O V também permite escrever números com `_` como separador:

```v
num := 1_000_000 // o mesmo que 1000000
three := 0b0_11 // o mesmo que 0b11
float_num := 3_122.55 // o mesmo que 3122.55
hexa := 0xF_F // o mesmo que 255
oct := 0o17_3 // o mesmo que 0o173
```

Se quiser outro tipo de inteiro, use conversão:

```v
a := i64(123)
b := u8(42)
c := i16(12345)
```

Atribuir números de ponto flutuante funciona do mesmo jeito:

```v
f := 1.0
f1 := f64(3.14)
f2 := f32(3.14)
```

Se você não especificar o tipo, os literais de ponto flutuante
terão por padrão o tipo `f64`.

Literais inteiros podem ser atribuídos a variáveis `f32` e `f64` sem conversão.
`+` unário, `-` unário, parênteses e aritmética com literais inteiros e com as
constantes declaradas com eles mantêm esse comportamento:

```v
const tile_size = 32

mut a := f32(0)
a = 1
a = -1
assert a == f32(-1)
a = 6 * tile_size
assert a == f32(192)
```

Isso não torna variáveis inteiras tipadas atribuíveis implicitamente a `f32`;
use uma conversão explícita, como `a = f32(value)`, nessas variáveis.

Literais de ponto flutuante também podem ser escritos como potência de dez:

```v
f0 := 42e1 // 420
f1 := 123e-2 // 1.23
f2 := 456e+2 // 45600
```

### Aritmética inteira verificada {#checked-integer-arithmetic}

A aritmética inteira dá a volta no estouro, um deslocamento pela largura em bits ou mais dá `0`,
e uma conversão para um tipo inteiro menor mantém os bits baixos. A interpolação de strings
preserva essa largura do inteiro antes de formatar um resultado que deu a volta. Duas opções, que
precisam ser ativadas, transformam esses casos em `panic` em tempo de execução:

* `v -check-overflow` verifica `+`, `-`, `*`, `++`, `--`, e `min / -1` e `min % -1`
  (com as formas compostas como `-=`, `/=`). Em código fora da biblioteca padrão, também
verifica a negação do valor mínimo (`-x` com `x == min_i64`) e deslocamentos cuja quantidade é
  negativa ou não é menor que a largura em bits do operando da esquerda.
* `v -check-casts` verifica conversões de inteiros que perdem informação, como `i8(i64(300))`,
  `u8(-1)`
ou `u64(i64(-5))`. Conversões a partir de ponto flutuante, ou para `char` e enums, não são
verificadas. Só o código
  fora da biblioteca padrão é verificado, porque a vlib usa conversões que truncam de propósito
  (hashes, extração de bytes).

Uma função marcada com `@[ignore_overflow]` não é verificada por nenhuma das duas opções:

```v
@[ignore_overflow]
fn hash_step(h u32, b u8) u32 {
	return (h ^ u32(b)) * 16777619 // dá a volta de propósito
}
```

## Arrays {#arrays}

Retornar um array novo por meio de chamadas a funções auxiliares preserva o escopo de parâmetros
de cada uma delas. Métodos de array encadeados também usam o tipo concreto do resultado de um
mapeador genérico, como em `values.map(it.str()).join(', ')`.


Um array é uma coleção de elementos do mesmo tipo. Um literal de array é uma
lista de expressões entre colchetes. Cada elemento pode ser
acessado com uma expressão de *índice*. Os índices começam em `0`.

Um literal de string continua sendo string mesmo quando o seu texto é o nome de um apelido de
tipo. Por exemplo, `['Speed']` contém strings, enquanto `[Speed(7)]` contém valores `Speed`.

Em comparações `==` e `!=`, literais de array e de map usam o tipo do elemento ou do valor do
outro operando. Isso também vale quando esse operando propaga um option ou result com `?`
ou `!`. Os operandos são avaliados da esquerda para a direita.

Depois de um literal de array, separe `&&` dos dois tokens vizinhos com espaço ou um comentário
para usar o E lógico, como em `a == [] && flag`. Um `[]&&Type{}` colado declara um array de
referências para referências. Separe `&` dos dois lados para usar o operador E bit a bit;
`[]&Type{}` e `[] &Type{}` continuam sendo inicializadores de array com elementos que são
referências.

```v
mut nums := [10, 20, 30]
println(nums) // `[10, 20, 30]`
println(nums[0]) // `10`
println(nums[1]) // `20`

nums[1] = 5
println(nums) // `[10, 5, 30]`
```

<a id='array-operations'></a>

Um elemento pode ser acrescentado ao final de um array com o operador push `<<`.
Ele também acrescenta um array inteiro.

O backend C usa gravações tipadas nas atribuições de elementos escalares e nos acréscimos de
um único elemento. As atribuições mantêm a verificação de limites. Os acréscimos mantêm a
verificação de capacidade e separam a memória de slices quando necessário. O lado direito pode
fazer o array crescer antes que o endereço final do elemento seja resolvido.

```v
mut nums := [1, 2, 3]
nums << 4
println(nums) // "[1, 2, 3, 4]"

// acrescenta um array
nums << [5, 6, 7]
println(nums) // "[1, 2, 3, 4, 5, 6, 7]"
```

Use `<< ...array` para acrescentar explicitamente os elementos do array. Ao acrescentar um array de
valores concretos a um array de interface vazia, `<< array` acrescenta o array inteiro como um
único valor de interface, enquanto `<< ...array` converte e acrescenta cada elemento
separadamente. Por exemplo, com `interface Value {}`, acrescentar `['IT']` a `[]Value{}` produz
`[Value(['IT'])]` com `<<` e `[Value('IT')]` com `<< ...`. `insert(index, ...array)` e
`prepend(...array)` também convertem cada elemento de origem para o tipo do elemento de destino
antes de inseri-lo.

```v
mut names := ['John']
names << 'Peter'
names << 'Sam'
// names << 10  <-- Isto não compila. `names` é um array de strings.
```

`val in array` retorna true se o array contém `val`. Veja o
[operador `in`](statements-expressions.md#in-operator).

```v
names := ['John', 'Peter', 'Sam']
println('Alex' in names) // "false"
```

Use `<< ...array` para acrescentar explicitamente os elementos do array. Num array de interface,
`<< array` pode acrescentar o array inteiro como um único valor de interface, enquanto
`<< ...array` converte cada elemento separadamente. `array.insert(index, ...values)` e
`array.prepend(...values)` também convertem cada elemento de origem para o tipo do elemento de
destino.

### Campos do array {#array-fields}

Dois campos controlam o "tamanho" de um array:

* `len`: *comprimento* - o número de elementos já alocados e inicializados no array
* `cap`: *capacidade* - a quantidade de memória reservada para elementos,
mas ainda não inicializada nem contada como elementos. O array pode crescer até esse tamanho sem
  ser realocado. Normalmente o V cuida desse campo sozinho, mas há
casos em que você pode querer fazer otimizações manuais (veja [abaixo](#array-initialization)).

```v
mut nums := [1, 2, 3]
println(nums.len) // "3"
println(nums.cap) // "3" ou mais
nums = [] // O array agora está vazio
println(nums.len) // "0"
```

`data` é um campo (do tipo `voidptr`) com o endereço do primeiro
elemento. Ele serve para código [`unsafe`](../advanced/memory-unsafe-code.md) de baixo nível.

> [!NOTE]
> Os campos são somente leitura e não podem ser modificados.

### Inicialização de arrays {#array-initialization}

O tipo de um array é definido pelo primeiro elemento:

* `[1, 2, 3]` é um array de ints (`[]int`).
* `['a', 'b']` é um array de strings (`[]string`).

Você pode especificar explicitamente o tipo do primeiro elemento: `[u8(16), 32, 64, 128]`.
Os arrays do V são homogêneos (todos os elementos precisam ter o mesmo tipo).
Isso significa que um código como `[1, 'a']` não compila.

Os elementos de um array precisam ser escritos entre colchetes. As chaves só aceitam parâmetros
nomeados do inicializador; `[]int{1, 2, 3}` e `[3]int{1, 2, 3}` são erros de sintaxe.
Use `[1, 2, 3]` para um array dinâmico ou `[1, 2, 3]!` para um array fixo.

Essa sintaxe serve para poucos elementos conhecidos, mas para arrays muito grandes ou vazios
existe uma segunda sintaxe de inicialização:

```v
mut a := []int{len: 10000, cap: 30000, init: 3}
```

Isso cria um array de 10000 elementos `int`, todos inicializados com `3`. É reservado
espaço de memória para 30000 elementos. Os parâmetros `len`, `cap` e `init` são opcionais;
`len` vale `0` por padrão e `init`, a inicialização padrão do tipo do elemento (`0`
para tipos numéricos, `''` para `string` etc.). O runtime garante que a
capacidade nunca seja menor que `len` (mesmo que um valor menor seja especificado):

```v
arr := []int{len: 5, init: -1}
// `arr == [-1, -1, -1, -1, -1]`, arr.cap == 5

// Declara um array vazio:
users := []int{}
```

Definir a capacidade melhora o desempenho ao acrescentar elementos ao array,
porque evita realocações:

```v
mut numbers := []int{cap: 1000}
println(numbers.len) // 0
// Agora acrescentar elementos não causa realocação
for i in 0 .. 1000 {
	numbers << i
}
```

> [!NOTE]
> O código acima usa uma instrução [`for` com intervalo](statements-expressions.md#range-for).

Você pode inicializar o array usando a variável `index`, que dá
o índice, como mostrado aqui:

```v
count := []int{len: 4, init: index}
assert count == [0, 1, 2, 3]

mut square := []int{len: 6, init: index * index}
// square == [0, 1, 4, 9, 16, 25]
```

### Sintaxe de atualização de arrays {#array-update-syntax}

O V permite inicializar um array espalhando um array existente, seguido ou não
de mais elementos:

```v
base := [1, 2]
a := [...base, 3, 4]
assert a == [1, 2, 3, 4]

// Acrescenta a uma cópia de `base`, sem mudar o próprio `base`:
mut b := [...base]
b << 99
assert base == [1, 2]
assert b == [1, 2, 99]
```

Na prática, é o mesmo que clonar o array e acrescentar elementos a ele,
só que você não precisa declarar uma variável mutável para o valor
intermediário, e os elementos extras podem ser escritos ali mesmo.

### Tipos de array {#array-types}

Um array pode ser destes tipos:

| Tipos        | Exemplo de definição                 |
|--------------|--------------------------------------|
| Número       | `[]int,[]i64`                        |
| String       | `[]string`                           |
| Rune         | `[]rune`                             |
| Booleano     | `[]bool`                             |
| Array        | `[][]int`                            |
| Struct       | `[]MyStructName`                     |
| Channel      | `[]chan f64`                         |
| Função       | `[]MyFunctionType` `[]fn (int) bool` |
| Interface    | `[]MyInterfaceName`                  |
| Sum type     | `[]MySumTypeName`                    |
| Tipo genérico | `[]T`                               |
| Map          | `[]map[string]f64`                   |
| Enum         | `[]MyEnumType`                       |
| Apelido      | `[]MyAliasTypeName`                  |
| Thread       | `[]thread int`                       |
| Referência   | `[]&f64`                             |
| Shared       | `[]shared MyStructType`              |
| Option       | `[]?f64`                             |

**Exemplo de código:**

Este exemplo usa [structs](structs.md) e [sum types](type-declarations.md#sum-types) para criar um
array que aceita tipos diferentes de elementos (por exemplo, pontos e linhas).

```v
struct Point {
	x int
	y int
}

struct Line {
	p1 Point
	p2 Point
}

type ObjectSumType = Line | Point

mut object_list := []ObjectSumType{}
object_list << Point{1, 1}
object_list << Line{
	p1: Point{3, 3}
	p2: Point{4, 4}
}
dump(object_list)
/*
object_list: [ObjectSumType(Point{
    x: 1
    y: 1
}), ObjectSumType(Line{
    p1: Point{
        x: 3
        y: 3
    }
    p2: Point{
        x: 4
        y: 4
    }
})]
*/
```

### Arrays multidimensionais {#multidimensional-arrays}

Arrays podem ter mais de uma dimensão.

Exemplo de array 2D:

```v
mut a := [][]int{len: 2, init: []int{len: 3}}
a[0][1] = 2
println(a) // [[0, 2, 0], [0, 0, 0]]
```

Exemplo de array 3D:

```v
mut a := [][][]int{len: 2, init: [][]int{len: 3, init: []int{len: 2}}}
a[0][1][1] = 2
println(a) // [[[0, 0], [0, 2], [0, 0]], [[0, 0], [0, 0], [0, 0]]]
```

### Métodos de array {#array-methods}

Uma função literal passada para `map` usa o seu tipo de retorno nos elementos de saída. Os
parâmetros dela e as expressões de array aninhadas têm o seu próprio escopo, inclusive
parâmetros chamados `it`.

Qualquer array pode ser impresso com `println(arr)` e convertido em string
com `s := arr.str()`.

Copiar os dados do array se faz com `.clone()`:

```v
nums := [1, 2, 3]
nums_copy := nums.clone()
```

Arrays podem ser filtrados e mapeados de forma eficiente com os métodos `.filter()` e
`.map()`:

```v
nums := [1, 2, 3, 4, 5, 6]
even := nums.filter(it % 2 == 0)
println(even) // [2, 4, 6]
// filter também aceita funções anônimas
even_fn := nums.filter(fn (x int) bool {
	return x % 2 == 0
})
println(even_fn)
```

```v
words := ['hello', 'world']
upper := words.map(it.to_upper())
println(upper) // ['HELLO', 'WORLD']
// map também aceita funções anônimas
upper_fn := words.map(fn (w string) string {
	return w.to_upper()
})
println(upper_fn) // ['HELLO', 'WORLD']
```

`it` é uma variável embutida que se refere ao elemento sendo
processado nos métodos filter/map.

Métodos de structs definidos por você com o nome `map` mantêm o tipo de retorno declarado,
inclusive quando encadeados. Além disso, `.any()` e `.all()` servem para testar de forma prática
se há elementos que atendem a uma condição.

```v
nums := [1, 2, 3]
println(nums.any(it == 2)) // true
println(nums.all(it >= 2)) // false
```

Em `s.bytes().any(...)` e `s.bytes().all(...)`, o compilador pode percorrer a string diretamente,
sem alocar um array temporário de bytes, quando o predicado só compara bytes com literais ou usa
classificadores de bytes embutidos como `is_digit()`. Parâmetros explícitos da lambda podem
sombrear o receptor string: `s.bytes().all(|s| s.is_digit())` verifica se todo byte é um dígito.

Há outros métodos embutidos para arrays:

* `a.repeat(n)` concatena os elementos do array `n` vezes
* `a.insert(i, val)` insere um novo elemento `val` no índice `i` e
  desloca todos os elementos seguintes para a direita
* `a.insert(i, [3, 4, 5])` insere vários elementos
* `a.prepend(val)` insere um valor no início; equivale a `a.insert(0, val)`
* `a.prepend(arr)` insere os elementos do array `arr` no início
* `a.trim(new_len)` reduz o comprimento (se `new_length < a.len`; caso contrário, não faz nada)
* `a.clear()` esvazia o array sem mudar `cap` (equivale a `a.trim(0)`)
* `a.delete_many(start, size)` remove `size` elementos consecutivos a partir do índice `start`,
  mantendo a ordem. No backend C, reaproveita a memória e mantém a capacidade quando
  nenhum slice a compartilha
* `a.delete(index)` equivale a `a.delete_many(index, 1)`
* `a.delete_last()` remove o último elemento; no backend C, não muda `cap`
* `a.first()` equivale a `a[0]`
* `a.last()` equivale a `a[a.len - 1]`
* `a.pop()` remove o último elemento e o retorna
* `a.reverse()` cria um array novo com os elementos de `a` em ordem inversa
* `a.reverse_in_place()` inverte a ordem dos elementos no próprio `a`
* `a.join(joiner)` junta um array de strings numa string só,
  usando a string `joiner` como separador

Veja todos os métodos de [array](https://modules.vlang.io/builtin.html#array)

Veja também [vlib/arrays](https://modules.vlang.io/arrays.html).

#### Ordenar arrays {#sorting-arrays}

Ordenar arrays de qualquer tipo é bem simples e intuitivo. As variáveis especiais `a` e `b`
são usadas para escrever uma condição de ordenação própria.

```v
mut numbers := [1, 3, 2]
numbers.sort() // 1, 2, 3
numbers.sort(a > b) // 3, 2, 1
```

`sorted()` retorna uma cópia ordenada. Tipos de elemento que são apelidos mantêm o seu operador
`<` sobrecarregado, inclusive quando o receptor é um literal de array ou um literal de array entre
parênteses.

```v
struct User {
	age  int
	name string
}

mut users := [User{21, 'Bob'}, User{20, 'Zarkon'}, User{25, 'Alice'}]
users.sort(a.age < b.age) // ordena pelo campo int User.age
users.sort(a.name > b.name) // ordem inversa pelo campo string User.name
```

O V também permite ordenação personalizada, com o método de array `sort_with_compare`.
Ele espera uma função de comparação que define a ordem.
É útil para ordenar por vários campos ao mesmo tempo, com regras próprias.
O código abaixo ordena o array por `name` em ordem crescente e por `age` em ordem decrescente.

```v
struct User {
	age  int
	name string
}

mut users := [User{21, 'Bob'}, User{65, 'Bob'}, User{25, 'Alice'}]

custom_sort_fn := fn (a &User, b &User) int {
	// retorna -1 quando a vem antes de b
	// retorna 0 quando os dois estão na mesma ordem
	// retorna 1 quando b vem antes de a
	if a.name == b.name {
		if a.age < b.age {
			return 1
		}
		if a.age > b.age {
			return -1
		}
		return 0
	}
	if a.name < b.name {
		return -1
	} else if a.name > b.name {
		return 1
	}
	return 0
}
users.sort_with_compare(custom_sort_fn)
```

### Slices de arrays {#array-slices}

Percorrer um slice de array mantém o tipo do elemento do array: percorrer `[]string` dá
strings, inclusive quando a função que contém o laço é alcançada por chamadas genéricas.

Um slice é uma parte de um array pai. No início, ele se refere aos elementos
entre dois índices separados pelo operador `..`. O índice da direita precisa
ser maior ou igual ao da esquerda.

Se o índice da direita for omitido, vale o comprimento do array. Se o
índice da esquerda for omitido, vale 0.

```v
nums := [0, 10, 20, 30, 40]
println(nums[1..4]) // [10, 20, 30]
println(nums[..4]) // [0, 10, 20, 30]
println(nums[1..]) // [10, 20, 30, 40]
```

Em V, slices são eles mesmos arrays (não são um tipo à parte). Por isso,
todas as operações de array podem ser feitas com eles. Por exemplo, podem ser acrescentados a um
array do mesmo tipo:

```v
array_1 := [3, 5, 4, 7, 6]
mut array_2 := [0, 1]
array_2 << array_1[..3]
println(array_2) // `[0, 1, 3, 5, 4]`
```

Um slice é sempre criado com a menor capacidade possível, `cap == len` (veja
[`cap` acima](#array-initialization)), qualquer que seja a capacidade ou o comprimento
do array pai. Por isso, ele é realocado e copiado imediatamente para outro
lugar da memória quando o tamanho aumenta, tornando-se independente do
array pai (*cópia ao crescer*). Em especial, acrescentar elementos a um slice
não altera o pai:

Quando uma expressão de slice como `a[2..4]` é atribuída fora de `unsafe` e o array pai ou o
slice resultante é mutável, o V insere um `.clone()` implícito e mostra um aviso. Isso evita que
mudanças feitas por um array afetem o outro. Se os dois arrays forem imutáveis, o slice
reaproveita com segurança a memória do array pai, sem clonar. Por isso os exemplos de memória
compartilhada abaixo usam `unsafe {}` de propósito. Imprimir ou interpolar o array pai mostra as
mudanças feitas por esse slice compartilhado. Formatar um array assim modificado com `-b wasm`
hoje dá um erro de formatação em tempo de execução não suportada.

```v
mut a := [0, 1, 2, 3, 4, 5]

// Cria um slice que, no início, reaproveita a *mesma memória* do array pai,
// sem fazer uma nova alocação:
mut b := unsafe { a[2..4] } // o conteúdo de `b` reaproveita a memória usada pelo conteúdo de `a`.

b[0] = 7 // Repare que `b[0]` e `a[2]` se referem *ao mesmo elemento* na memória.
println(a) // `[0, 1, 7, 3, 4, 5]` - mudar `b[0]` acima mudou `a[2]` também.

// o conteúdo de `b` será realocado, para caber o elemento `9`:
b << 9
// O conteúdo de `b` agora foi realocado e é totalmente independente do conteúdo de `a`.

println(a) // `[0, 1, 7, 3, 4, 5]` - nenhuma mudança, porque o conteúdo de `b` foi realocado
// para um bloco maior antes do acréscimo.

println(b) // `[7, 3, 9]` - o conteúdo de `b` depois da realocação e do acréscimo do `9`.
```

Acrescentar ao array pai pode ou não torná-lo independente dos seus slices filhos.
O comportamento depende da *capacidade do pai* e é previsível:

```v
mut a := []int{len: 5, cap: 6, init: 2}
mut b := unsafe { a[1..4] } // o conteúdo de `b` usa parte da mesma memória que `a` também usa

a << 3
// ainda não houve realocação de `a`, porque `a.len` ainda cabe em `a.cap`
b[2] = 13 // `a[3]` é modificado, por meio do slice `b`.

a << 4
// o conteúdo de `a` agora foi realocado e é independente de `b` (`len` passou de `cap`)
b[1] = 3 // nenhuma mudança em `a`

println(a) // `[2, 2, 2, 13, 2, 3, 4]`
println(b) // `[2, 3, 13]`
```

Você pode chamar .clone() no slice se *quiser* ter uma cópia independente logo de cara:

```v
mut a := [0, 1, 2, 3, 4, 5]
mut b := a[2..4].clone()
b[0] = 7 // Observação: `b[0]` NÃO se refere a `a[2]`, como aconteceria sem o `.clone()`
println(a) // [0, 1, 2, 3, 4, 5]
println(b) // [7, 3]
```

Se o array pai ou o slice for mutável, o V faz um clone implícito
do slice e mostra um aviso. Por isso, sem a chamada a `.clone()`,
o resultado do código acima é o mesmo. Quando os dois arrays são imutáveis,
o slice reaproveita a memória do array pai, porque nenhum dos dois pode ser alterado.
Crie o slice dentro de um bloco `unsafe {}` se quiser compartilhar memória mutável;
caso contrário, use a clonagem explícita.

#### Slices com índices negativos {#slices-with-negative-indexes}

O V aceita slices de arrays e de strings com índices negativos.
O índice negativo conta a partir do final do array em direção ao início;
por exemplo, `-3` é igual a `array.len - 3`.
Slices negativos têm uma sintaxe diferente dos slices comuns: é preciso
colocar um `#` (gate) entre o nome do array e o colchete: `a#[..-3]`.
O `#` indica que é um outro tipo de slice; lembre que
o resultado fica "preso" dentro do array.
O slice retornado é sempre um array válido, ainda que possa estar vazio:

```v
a := [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]
println(a#[-3..]) // [7, 8, 9]
println(a#[-20..]) // [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]
println(a#[-20..-8]) // [0, 1]
println(a#[..-3]) // [0, 1, 2, 3, 4, 5, 6]

// arrays vazios
println(a#[-20..-10]) // []
println(a#[20..10]) // []
println(a#[20..30]) // []
```

### Encadear métodos de array {#array-method-chaining}

Você pode encadear chamadas a métodos de array como `.filter()` e `.map()` e usar
a variável embutida `it` para chegar ao clássico estilo funcional `map/filter`:

```v
// usando filter, map e slices de array negativos
files := ['pippo.jpg', '01.bmp', '_v.txt', 'img_02.jpg', 'img_01.JPG']
filtered := files.filter(it#[-4..].to_lower() == '.jpg').map(it.to_upper())
// ['PIPPO.JPG', 'IMG_02.JPG', 'IMG_01.JPG']
```

## Arrays de tamanho fixo {#fixed-size-arrays}

Mapear um array de tamanho fixo preserva o seu comprimento e usa o tipo da expressão de mapeamento
ou o tipo de retorno da função como tipo do elemento. Filtrar continua produzindo um array
dinâmico.

O V também tem arrays de tamanho fixo. Ao contrário dos arrays comuns, o
comprimento deles é constante. Não dá para acrescentar elementos nem diminuí-los.
Só é possível modificar os elementos no lugar.

Percorrer o array preserva o tipo completo do elemento, inclusive ponteiros para structs
genéricas. Por exemplo, percorrer `[2]&Box[string]` dá valores `&Box[string]`.

Por outro lado, o acesso aos elementos de arrays de tamanho fixo é mais eficiente,
eles ocupam menos memória que os arrays comuns e, ao contrário destes,
os seus dados ficam na pilha, então você pode usá-los como buffers quando
não quiser alocações extras no heap.

A maioria dos métodos foi feita para arrays comuns, não para arrays de tamanho fixo.
Você pode converter um array de tamanho fixo num array comum com um slice:

```v
mut fnums := [3]int{} // fnums é um array de tamanho fixo com 3 elementos.
fnums[0] = 1
fnums[1] = 10
fnums[2] = 100
println(fnums) // => [1, 10, 100]
println(typeof(fnums).name) // => [3]int

fnums2 := [1, 10, 100].to_fixed_size() // sintaxe de conversão explícita
fnums3 := [1, 10, 100]! // sintaxe curta, equivale a `.to_fixed_size()`

anums := fnums[..] // o mesmo que `anums := fnums[0..fnums.len]`
println(anums) // => [1, 10, 100]
println(typeof(anums).name) // => []int
```

Arrays de tamanho fixo inteiros e os seus intervalos podem ser passados a parâmetros de array
mutáveis. Esses argumentos tomam emprestados os elementos originais, então gravações feitas
pelo parâmetro ou por outro apelido ficam visíveis imediatamente pelos dois. Visões retornadas
ou guardadas continuam compartilhando esses elementos. O armazenamento local é movido para o heap
antes de se criar referências a ele, então as visões guardadas continuam válidas depois que a
variável local sai de escopo. A função chamada também pode guardar uma referência ao
cabeçalho do array, alocado à parte. Aumentar ou reatribuir esse cabeçalho segue as regras
normais de slices de array e não muda o tamanho do array fixo original. Parâmetros imutáveis que
são referência a array, incluindo cada argumento variádico, também tomam emprestados os
elementos originais. Essas regras também valem para parâmetros de referência a array declarados
por meio de apelidos. Valores de array fixo introduzidos por guardas, declarações múltiplas,
variáveis de laço ou recebimentos de `select` também recebem armazenamento durável quando
passados a um parâmetro de referência a array que os guarda. Elementos fixos indexados de arrays
dinâmicos mantêm a sua memória original, inclusive por meio de apelidos de slices gerenciados,
então os cabeçalhos guardados preservam as gravações e continuam válidos depois que o dono é
liberado. A mesma regra vale para elementos fixos obtidos com `first()` ou `last()`. Valores fixos
lidos de maps, incluindo campos embutidos, são copiados para um armazenamento durável
independente. Percorrer esses elementos fixos de forma mutável preserva o mesmo tempo de vida da
memória. Campos de ponteiro e ponteiros indexados mantêm as raízes de array fixo originais
registradas pelos seus donos. O empréstimo não clona elementos nem exige um método `clone()`.

Passar por referência o armazenamento de array fixo de uma struct local mantém a variável local
na pilha quando a função chamada só lê ou grava campos escalares e elementos do array, ou
repassa a referência, ou o endereço de um elemento (`&buf[i]`), diretamente a uma função que
faz o mesmo. Chamadas que podem guardar o armazenamento continuam movendo-o para o heap;
`-warn-about-allocs` informa essas movimentações. Isso também vale para receptores por
referência e argumentos referenciados implicitamente quando a função chamada chama uma função
que retorna Result. Tratar esse Result com `!` ou `or` não exige, por si só, armazenamento no
heap para uma variável local emprestada. Ponteiros carregados dentro de um agregado continuam
mantendo o seu armazenamento original quando a função chamada os guarda ou retorna. Chamadas por
meio de valores de função locais continuam conservadoras, inclusive valores que sombreiam nomes
de funções. Destruir explicitamente os elementos de origem que têm dono invalida as visões
desses elementos, como acontece com outros slices emprestados. Com a verificação de posse
ativada, retornar ou guardar uma visão copia o seu buffer para um armazenamento independente.
Elementos com dono são clonados, para que o valor guardado tenha donos independentes. Referências
a array guardadas, incluindo as que ficam dentro de options, recebem um cabeçalho separado, então
outros apelidos na função chamada continuam compartilhando os elementos originais. Uma operação
que separa um buffer emprestado também clona os seus elementos com dono. Esses elementos precisam
de um método `clone()` compatível ou de suporte a `IClone`. Guardar ou separar um buffer
emprestado não vazio que não pode ser clonado causa `panic`; tomá-lo emprestado ou mudar os seus
elementos no lugar é permitido. Uma visão vazia pode crescer sem clonar nenhum elemento de
origem.

Repare que o slice faz os dados do array de tamanho fixo serem copiados para
o novo array comum. A exceção é um slice em que se grava:
passá-lo como argumento `mut`, mudar os seus elementos, percorrê-lo com
`for mut` ou chamar `sort()`, `sort_with_compare()` ou `reverse_in_place()` nele
atualiza o próprio array de tamanho fixo:

```v
fn fill(mut a []int) {
	for i in 0 .. a.len {
		a[i] = 9
	}
}

mut fixed := [4, 3, 2, 1]!
fill(mut fixed[2..])
println(fixed) // => [4, 3, 9, 9]
fixed[..2].sort()
println(fixed) // => [3, 4, 9, 9]
```

Para copiar elementos para um array que já existe, use a função embutida `copy`. Como o `copy`
do Go, ela copia tantos elementos quantos os dois argumentos tiverem, retorna esse número e
funciona com argumentos sobrepostos. O destino pode ser um array comum, um array de tamanho fixo ou
um slice de qualquer um deles, e é atualizado no lugar. A origem também pode ser uma string,
quando o destino guarda bytes:

```v
items := [1, 2, 3, 4, 5]
mut fixed := [4]int{}
println(copy(mut fixed, items)) // => 4
println(fixed) // => [1, 2, 3, 4]
copy(mut fixed[2..], [9, 9, 9])
println(fixed) // => [1, 2, 9, 9]
mut buf := []u8{len: 3}
copy(mut buf, 'hello')
println(buf.bytestr()) // => hel
```

## Maps {#maps}

Métodos e referências sobre os valores ao percorrer um map apontam para o elemento guardado,
inclusive em maps aninhados. Atualizações pós-fixas num campo de um valor mutável do map, como
`m[key].level++`, atualizam a entrada guardada e, se a chave não existir, inserem antes um valor
zero. A chave é avaliada uma só vez.

```v
mut m := map[string]int{} // um map com chaves `string` e valores `int`
m['one'] = 1
m['two'] = 2
println(m['one']) // "1"
println(m['bad_key']) // "0"
println('bad_key' in m) // Use `in` para saber se a chave existe
println(m.keys()) // ['one', 'two']
m.delete('two')
```

Maps podem ter chaves do tipo string, rune, inteiro, ponto flutuante, voidptr, enum, ou arrays
fixos desses tipos de chave aceitos. Chaves struct são rejeitadas, inclusive quando um parâmetro
genérico de chave é instanciado com uma struct. O backend nativo para ARM64 mantém chaves de
array fixo distintas de chaves string mesmo quando o tamanho de armazenamento é igual.

O map inteiro pode ser inicializado com esta sintaxe curta:

```v
numbers := {
	'one': 1
	'two': 2
}
println(numbers)
```

Se a chave não for encontrada, é retornado por padrão um valor zero:

```v
sm := {
	'abc': 'xyz'
}
val := sm['bad_key']
println(val) // ''
```

```v
intm := {
	1: 1234
	2: 5678
}
s := intm[3]
println(s) // 0
```

Também é possível usar um bloco `or {}` para tratar chaves que não existem:

```v
mm := map[string]int{}
val := mm['bad_key'] or { panic('key not found') }
```

Os módulos podem optar por uma indexação de maps mais rígida:

```v
@[strict_map_index]
module main

fn main() {
	m := {
		'abc': 'xyz'
	}
	value := m['abc'] or { panic('missing map key') }
	if other := m['abc'] {
		println(other)
	}
	// m['bad_key'] // erro de compilação em módulos `@[strict_map_index]`
	println(value)
}
```

Você também pode verificar se uma chave existe e, se existir, pegar o seu valor de uma vez só:

```v
m := {
	'abc': 'def'
}
if v := m['abc'] {
	println('the map value for that key is: ${v}')
}
```

Observação: indexar um map retorna uma cópia do valor guardado, inclusive com `or {}`
e `if v := m[key] {}`. Modificar esse valor local não atualiza o valor
guardado no map.

Para atualizar um valor guardado, modifique `m[key]` diretamente ou atribua o valor modificado
de volta ao map:

```v
mut data := map[string][]int{}
key := 'odd'
value := 1
if _ := data[key] {
	data[key] << value
} else {
	data[key] = [value]
}
```

A mesma verificação com option vale para arrays:

```v
arr := [1, 2, 3]
large_index := 999
val := arr[large_index] or { panic('out of bounds') }
println(val)
// você também pode fazer isto, se quiser *propagar* o erro de acesso:
val2 := arr[333]!
println(val2)
```

O V também aceita maps aninhados:

```v
mut m := map[string]map[string]int{}
m['greet'] = {
	'Hello': 1
}
m['place'] = {
	'world': 2
}
m['code']['orange'] = 123
print(m)
```

Os maps mantêm a ordem de inserção, como os dicionários do Python. Essa ordem é um
recurso garantido da linguagem. Isso pode mudar no futuro.

Veja todos os métodos de [map](https://modules.vlang.io/builtin.html#map) e de
[maps](https://modules.vlang.io/maps.html).

## Sintaxe de atualização de maps {#map-update-syntax}

Assim como nas structs, o V permite inicializar um map aplicando uma atualização sobre
outro map:

```v
const base_map = {
	'a': 4
	'b': 5
}

foo := {
	...base_map
	'b': 88
	'c': 99
}

println(foo) // {'a': 4, 'b': 88, 'c': 99}
```

Na prática, é o mesmo que clonar o map e atualizá-lo, só que
você não precisa declarar uma variável mutável:

```v failcompile
// o mesmo que acima (só que mutável)
mut foo := base_map.clone()
foo['b'] = 88
foo['c'] = 99
```
