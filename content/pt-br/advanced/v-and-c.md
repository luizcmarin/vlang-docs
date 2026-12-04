+++
title = "V e C"
source = "docs.md#v-and-c"
translation_of_hash = "d7f53712cc0ed945"
+++

# V e C {#v-and-c}

A correspondência básica entre os tipos do C e do V está descrita em
[C and V Type Interoperability](https://github.com/vlang/v/blob/master/doc/c_and_v_type_interoperability.md)
(em inglês).

## Chamando C a partir do V {#calling-c-from-v}

Hoje o V não tem um parser de código C. Isso significa que, embora ele deixe você usar
`#include` com arquivos de cabeçalho e de código C existentes, ele não sabe nada das
declarações que estão neles. A instrução `#include` só aparece no código C gerado, para ser
usada pelo próprio compilador C do backend.

**Exemplo de #include**
```v oksyntax
#include <stdio.h>
```
Depois dessa instrução, o V *não* sabe nada das funções e structs declaradas em `stdio.h`,
mas, se você tentar compilar o arquivo .v, ele acrescenta o include no código C gerado; assim, se
esse arquivo de cabeçalho estiver faltando, você recebe um erro do C (neste caso específico não
vai receber, se tiver um compilador C bem configurado, já que `<stdio.h>` faz parte da biblioteca
padrão do C).

Para contornar essa limitação (o V não ter um parser de C), o V exige que você declare de novo
as funções e structs C, do lado do V, nos seus arquivos `.c.v`. Funções V podem ter os mesmos
nomes de funções de bibliotecas C, como `mktemp` e `truncate`. Use o prefixo `C.` para se referir
à função C. Repare que essas redeclarações só precisam ter detalhes suficientes sobre as
funções/structs que você quer usar. Repare também que elas *não precisam* estar completas,
diferente das que estão nos arquivos .h.

Redeclarações `fn C.` compatíveis em módulos diferentes mantêm o tipo de retorno de cada
módulo. Por exemplo, declarar um retorno de ponteiro C como `&u8` num módulo e `voidptr` em outro
deixa a aritmética de ponteiros do primeiro módulo independente da ordem dos imports. Chamadas
sem uma declaração local ou importada usam a declaração embutida, quando houver uma.

Uma função C que recebe o endereço de uma variável local pode mudar o valor dela. As
expressões seguintes leem esse valor, mesmo que a variável V tenha sido declarada sem `mut`.

Nomes de parâmetros em declarações de funções `C.` podem começar com letra maiúscula, como
nos cabeçalhos C. A regra de nomes em minúsculas continua valendo para os parâmetros das
funções V comuns.

Os campos de uma struct C retornada por valor podem ser acessados direto na chamada, por exemplo
`C.get_point(5).row`, sem atribuir antes o resultado a uma variável.


Um nome de campo C escapado, como `@type`, também corresponde a uma variável declarada com o nome
simples `type`. Um campo V escapado exato tem prioridade, inclusive campos promovidos de structs
embutidas. O recurso de palavra-chave C segue o embed dono do campo C, tanto no tipo quanto no
armazenamento.

**Redeclaração de structs C.** Por exemplo, se uma struct tem 3 campos do lado C, mas você só
quer se referir a 1 deles, pode declará-la assim:

**Exemplo de redeclaração de struct C**

No macOS, um `#include` ou `#import` de `<Cocoa/Cocoa.h>`, `<AppKit/AppKit.h>` ou
`<AppKit/NSFont.h>` faz uma declaração opaca `C.NSFont` se referir à classe Objective-C do
Cocoa.

```v oksyntax
struct C.NameOfTheStruct {
	a_field int
}
```
Outro recurso muito usado na interoperabilidade com C é o atributo `@[typedef]`. Ele serve para
marcar structs `C.` que são definidas com `typedef struct SomeName { ..... } TypeName;` nos
cabeçalhos C.

Nesse caso, você vai ter de escrever algo assim no seu arquivo .c.v:
```v oksyntax
@[typedef]
pub struct C.TypeName {
}
```
Repare que o nome da struct `C.` no V é o que vem *depois* de `struct SomeName {...}`. Esse
atributo também é necessário para typedefs C anônimos, como `typedef struct { int x; } Foo;`. O
V não deduz declarações typedef varrendo os cabeçalhos incluídos com `#include` ou `#insert`.
O acompanhamento de dependências de cabeçalhos nativos e a posse das declarações são
responsabilidade do compilador C. Um build cujo próprio código inclui ou insere um cabeçalho ou
código C que não vem com o V, usa `#pkgconfig` ou tem opções C que apontam para arquivos
nativos ou diretórios de include fora da instalação do V não usa os caches de objetos de
módulo e de programa inteiro do V; e o `v crun` ou um script `.vsh` o recompila a cada execução.
Cabeçalhos do sistema (`#include <...>`) e cabeçalhos só de declarações que vêm com o V
mantêm os caches ligados. Um módulo que vem com o V e compila um código C, ou a implementação
de uma biblioteca de cabeçalho único, dentro do programa (como fazem `gg`, `sokol`,
`compress.szip` e `compress.zstd`) também faz o build pular os caches, mas o `v crun` ainda
reaproveita o executável enquanto nenhuma das suas entradas muda. Se um cabeçalho precisa da
sintaxe do Objective-C, escolha a linguagem com `#flag -x objective-c`; o V não deduz a linguagem
pelo conteúdo do cabeçalho.

**Passando structs C por valor**

Uma `struct Foo` do V e uma `struct Foo` do C são tipos diferentes, mesmo quando os campos
batem. Para uma função C que recebe ou retorna uma struct por valor, declare de novo o tipo
nativo com `struct C.Foo`. Se o cabeçalho define um typedef, use também `@[typedef]`.
Um apelido de tipo público pode expô-lo com um nome de módulo V:

```v oksyntax
module native

#include "native.h"

@[typedef]
pub struct C.CallbackInfo {
pub:
	callback fn (voidptr) = unsafe { nil }
	userdata voidptr
}

pub type CallbackInfo = C.CallbackInfo

fn C.request(info C.CallbackInfo)

// request passa para o C o valor nativo de callback-info.
pub fn request(info CallbackInfo) {
	C.request(info)
}
```

Quem chama pode então usar `native.CallbackInfo{callback: on_ready, userdata: data}`. O apelido
preserva a identidade do tipo nativo; converter uma struct V declarada à parte para o seu próprio
tipo V não a transforma no tipo C nativo. Use os nomes exatos dos campos C na redeclaração e na
inicialização, inclusive em camelCase. Aplique a mesma regra a structs aninhadas, a structs
passadas para callbacks e a structs retornadas. Por exemplo, uma ligação (binding) com WebGPU
precisa de declarações nativas para `WGPURequestAdapterCallbackInfo`, `WGPUStringView` e
`WGPUFuture`, e não de structs V separadas com esses nomes. Mantenha também os tipos dos campos
coerentes com o cabeçalho: `size_t` do C corresponde a `uint` do V, e `int` do C corresponde a
`i32` do V.

**Redeclaração de funções C.** Com funções `C.` é parecido. Se você vai chamar só 1
função de uma biblioteca, mas o cabeçalho .h dela declara dezenas, você só precisa declarar
essa função, por exemplo:

**Exemplo de redeclaração de função C**
```v oksyntax
fn C.name_of_the_C_function(param1 int, const_param2 &char, param3 f32) f64
```
... e depois você pode chamá-la do mesmo jeito que chamaria uma função V:
```v oksyntax
f := C.name_of_the_C_function(123, c'here is some C style string', 1.23)
dump(f)
```

Um parâmetro de array fixo numa declaração `C.` segue o ajuste para ponteiro do C:
`fn C.load_matrix(values [16]f32)` aceita um `&f32` ou `voidptr` correspondente, inclusive o
`.data` de um array dinâmico. Os parâmetros de array fixo das funções V comuns continuam
exigindo valores de array. Ponteiros tipados devem usar a representação de elemento do C. Para um
array de `int` C declarado como `fn C.sum(values [2]int) int`, use armazenamento `i32`, como
`values := [i32(10), 20]`, e passe `&values[0]`; o armazenamento `int` do V, com a largura da
plataforma, é incompatível em destinos de 64 bits. Constantes de ponteiro como `C.NULL` e
`C.INVALID_HANDLE_VALUE` mantêm o seu tipo de ponteiro em atribuições e comparações.

Identificadores V comuns como `near`, `far`, `pascal`, `cdecl`, `min` e `max` também podem ser
usados ao compilar para Windows. O backend C escapa esses nomes para evitar as macros dos
cabeçalhos do Windows, inclusive em funções, variáveis locais e campos de structs. Referências
`C.` explícitas mantêm os nomes C originais.
O TinyCC também suporta structs locais com alinhamento explícito no Windows, pelo seu intrínseco
`alloca`. Identificadores V chamados `alloca` são escapados, para não poderem esconder esse
intrínseco.

Variáveis globais C também podem ser expostas do lado V. Use `@[c_extern] __global nome C.Tipo`
quando quiser declarar de novo, explicitamente, um símbolo externo, ou
`@[c_extern] __global const nome C.Tipo` para um símbolo externo `extern const`. Globais de
propriedade externa, inclusive arrays fixos, mantêm os valores iniciais dados pelo código nativo.
O V não aloca o armazenamento delas nem aplica a elas os inicializadores padrão do V. Quando o
tipo já vem do contexto V, também dá para usar referências diretas como `buffer = C.buffer` e
`[4]u8(C.buffer)`.

**Exemplo de uso de uma função C do stdio, declarando-a de novo do lado V**
```v
#include <stdio.h>

// int dprintf(int fd, const char *format, ...)
fn C.dprintf(fd int, const_format &char, ...voidptr) int

value := 12345
x := C.dprintf(0, c'Hello world, value: %d\n', value)
dump(x)
```

Se o compilador C do backend estiver bem configurado, você deve ver algo assim ao executar:
```console
#0 10:42:32 /v/examples> v run a.v
Hello world, value: 12345
[a.v:8] x: 26
#0 10:42:33 /v/examples>
```

Repare que as redeclarações de funções C se parecem muito com as funções V, com algumas
diferenças: 1) Não têm corpo (são definidas do lado C). 2) Os nomes começam com `C.`. 3) Os
nomes podem ter letras maiúsculas (diferente dos nomes V, que precisam usar snake_case).

Repare também no segundo parâmetro, `const char *format`, que foi declarado de novo como
`const_format &char`. O prefixo `const_` nessa redeclaração pode parecer arbitrário, mas é
importante se você quiser compilar o código com `-cstrict` ou com ferramentas de análise
estática de C de terceiros. Hoje o V não tem outro jeito de expressar que esse parâmetro é
const (isso provavelmente vai mudar no V 1.0).

A convenção `const_` também vale para tipos de função callback C e seus apelidos. Por exemplo,
`type NativeCallback = fn (const_buf &u8, len int) int` mantém o qualificador const do buffer.
Quando você passa uma função V pelo nome para um parâmetro callback de uma `fn C.`, o V adapta
os tipos dos parâmetros e do retorno dela à ABI do C.

Para algumas funções C que usam parâmetros variádicos (`...`), o V aceita uma sintaxe especial
para os parâmetros, `...voidptr`, que não existe nas funções V comuns (os variádicos do V
*precisam* ter exatamente o mesmo tipo). Normalmente são funções da família printf/scanf, ou
seja, `printf`, `fprintf`, `scanf`, `sscanf` etc., e outras funções de
formatação/análise/registro (log).

**Exemplo**

```v
#flag freebsd -I/usr/local/include -L/usr/local/lib

// Usa o SQLite do sistema quando houver; senão, compila o amalgamation que
// `v vlib/db/sqlite/install_thirdparty_sqlite.vsh` baixa, como faz o `db.sqlite`.
$if $pkgconfig('sqlite3') {
	#pkgconfig sqlite3
} $else $if darwin {
	#flag -lsqlite3
} $else {
	#flag -I @VEXEROOT/thirdparty/sqlite
	$if tinyc {
		#flag -DSQLITE_DISABLE_INTRINSIC
	}
	$if windows {
		#flag @VEXEROOT/thirdparty/sqlite/sqlite3.o
	} $else {
		#flag @VEXEROOT/thirdparty/sqlite/sqlite3.c
		#flag -lm
	}
}

#include "sqlite3.h" # Run: v vlib/db/sqlite/install_thirdparty_sqlite.vsh
// Veja também o exemplo em https://www.sqlite.org/quickstart.html
pub struct C.sqlite3 {
}

pub struct C.sqlite3_stmt {
}

type FnSqlite3Callback = fn (voidptr, int, &&char, &&char) int

fn C.sqlite3_open(&char, &&C.sqlite3) int

fn C.sqlite3_close(&C.sqlite3) int

fn C.sqlite3_column_int(stmt &C.sqlite3_stmt, n int) int

// ... você também pode definir só o tipo do parâmetro e omitir o prefixo C.

fn C.sqlite3_prepare_v2(&C.sqlite3, &char, int, &&C.sqlite3_stmt, &&char) int

fn C.sqlite3_step(&C.sqlite3_stmt)

fn C.sqlite3_finalize(&C.sqlite3_stmt)

fn C.sqlite3_exec(db &C.sqlite3, query &char, cb FnSqlite3Callback, cb_arg voidptr, emsg &&char) int

fn C.sqlite3_free(voidptr)

fn my_callback(arg voidptr, howmany int, cvalues &&char, cnames &&char) int {
	unsafe {
		for i in 0 .. howmany {
			print('| ${cstring_to_vstring(cnames[i])}: ${cstring_to_vstring(cvalues[i]):20} ')
		}
	}
	println('|')
	return 0
}

fn main() {
	db := &C.sqlite3(unsafe { nil }) // isto quer dizer `sqlite3* db = 0`
	// passar um literal de string numa chamada de função C gera uma string C, não uma string V
	C.sqlite3_open(c'users.db', &db)
	// C.sqlite3_open(db_path.str, &db)
	query := 'select count(*) from users'
	stmt := &C.sqlite3_stmt(unsafe { nil })
	// Observação: você também pode usar o campo `.str` de uma string V
	// para obter a representação dela no estilo C, terminada em zero
	C.sqlite3_prepare_v2(db, &char(query.str), -1, &stmt, 0)
	C.sqlite3_step(stmt)
	nr_users := C.sqlite3_column_int(stmt, 0)
	C.sqlite3_finalize(stmt)
	println('There are ${nr_users} users in the database.')

	error_msg := &char(unsafe { nil })
	query_all_users := 'select * from users'
	rc := C.sqlite3_exec(db, &char(query_all_users.str), my_callback, voidptr(7), &error_msg)
	if rc != C.SQLITE_OK {
		eprintln(unsafe { cstring_to_vstring(error_msg) })
		C.sqlite3_free(error_msg)
	}
	C.sqlite3_close(db)
}
```

## Chamando V a partir do C {#calling-v-from-c}

Como o V pode compilar para C, chamar código V a partir do C é muito fácil, quando você sabe
como.

Use `v -o arquivo.c seu_arquivo.v` para gerar um arquivo C correspondente ao código V.

Use `v -o arquivo.o seu_arquivo.v` para gerar um arquivo objeto para ligar depois. Os builds de
objeto de produção mantêm o código de máquina, em vez de ligar o LTO automaticamente. No
Windows, `-cc msvc` prepara um arquivo `.obj` e o move para o caminho de saída pedido, inclusive
um caminho `.o`.

Mais detalhes no [exemplo call_v_from_c](../examples/call_v_from_c).

## Passando opções de compilação C {#passing-c-compilation-flags}

Use `-dump-c-flags arquivo.txt` para inspecionar as opções do compilador C escolhido, um
argumento por linha; opções que recebem valor ficam na linha do valor, como `-I "/caminho"`. Use
`-dump-c-flags -` para a saída padrão. Os builds monolíticos com o TCC incluído compartilham
esse plano de opções com o comando real, inclusive as opções de aviso do `-cstrict`. No macOS,
tanto o dump quanto o comando do TCC resolvem as opções de framework para os arquivos de
ligação dos frameworks.

Acrescente diretivas `#flag` no começo dos seus arquivos V para dar opções de compilação C,
como:

- `-I` para acrescentar caminhos de busca de arquivos de include C
- `-l` para acrescentar nomes de bibliotecas C que você quer ligar
- `-L` para acrescentar caminhos de busca de arquivos de bibliotecas C
- `-D` para definir variáveis de tempo de compilação

Você pode passar um arquivo de código local com `#flag "@VMODROOT/my_test_cshim.c"`. Arquivos
`.c` em minúsculas compilam como C; `.C` em maiúsculas, `.cc` e `.cpp` compilam como C++. Um
`#flag -x c` ou `#flag -x c++` explícito, inclusive nas formas juntas `-xc` e `-xc++`, passa por
cima da linguagem deduzida pelo nome do arquivo, até que `#flag -x none` volte a deduzi-la pelo
nome. As duas grafias também escolhem o padrão de compilação nativo e as bibliotecas de runtime
correspondentes, inclusive quando uma opção `.o` compila um código vizinho no cache de objetos.

Os códigos C nativos e os arquivos objeto vindos de `#flag` são ligados antes das bibliotecas de
todos os módulos, inclusive dos módulos importados. As opções de bibliotecas mantêm a sua
ordem relativa. As escolhas explícitas de linguagem com `-x` continuam presas às entradas nativas
quando elas são reordenadas. A última escolha de linguagem também vale para códigos passados
depois por `-ldflags`.

Você também pode usar diretivas `#flag` para ligar bibliotecas C estáticas, que serão
acrescentadas por último (repare no sufixo .a):
```v oksyntax
#flag /path/to/ffi.a
```
Quando um módulo liga uma biblioteca por um caminho terminado em `.a`, `.so`, `.dylib` ou
`.lib`, o V gera protótipos para as suas declarações `fn C.` se o módulo não inclui nenhum
cabeçalho C. Quando o módulo inclui um cabeçalho, é o cabeçalho que fornece essas
declarações.

Se você precisa inverter a ordem (pôr a biblioteca no começo da seção de bibliotecas da linha
de compilação C, antes das outras), use:
```v oksyntax
#flag /path/to/ffi.a@START_LIBS
#flag -lffi@START_LIBS
```

Você pode (se quiser) usar opções diferentes para destinos diferentes. Todo sistema operacional
listado em
[Código de tempo de compilação](../language/conditional-compilation.md#compile-time-code) é
aceito nas opções.

> [!NOTE]
> Cada opção deve ficar numa linha própria (por enquanto)

```v oksyntax
#flag linux -lsdl2
#flag linux -Ivig
#flag linux -DCIMGUI_DEFINE_ENUMS_AND_STRUCTS=1
#flag linux -DIMGUI_DISABLE_OBSOLETE_FUNCTIONS=1
#flag linux -DIMGUI_IMPL_API=
```

No comando de build pelo console, você pode usar:

* `-cc` para trocar o compilador C padrão do backend.
* `-cflags` para passar opções próprias ao compilador C do backend (passadas antes das outras
  opções C).
* `-ldflags` para passar opções próprias ao ligador C do backend (passadas depois de todas as
  outras opções C).
* `-parallel-cc` para compilar as unidades C geradas ao mesmo tempo, com um compilador C
  compatível.
* Por exemplo: `-cc gcc-9 -cflags -fsanitize=thread`.

Os builds C paralelos mantêm numa só unidade o runtime de tratamento de sinais e as ações de
sinal que ele guarda. Os builds com cache de módulos mantêm esse runtime no prefixo do programa;
os objetos em cache usam as declarações dele. As exportações em builds sem um `main` V também
compartilham um único inicializador de runtime protegido entre os módulos em cache, inclusive os
stubs de backtrace usados em sistemas musl. Cabeçalhos nativos que não podem compartilhar estado
com segurança entre unidades usam uma única unidade de compilação. O relato de estouro de pilha
do Windows suporta compilação C paralela.

Para escolher o C23 com um compilador que o suporte, use
`v -cc gcc -cflags '-std=gnu23' programa.v`. O C gerado usa as palavras-chave booleanas padrão no
C23 e fornece definições de compatibilidade para os dialetos C mais antigos.

Você pode definir a variável de ambiente `VFLAGS` no seu terminal para guardar as suas opções
`-cc` e `-cflags`, em vez de colocá-las no comando de build toda vez.

## #pkgconfig {#pkgconfig}

Acrescente diretivas `#pkgconfig` para dizer ao compilador quais módulos devem ser usados para
compilar e ligar, usando os arquivos pkg-config fornecidos pelas respectivas dependências.

Resolver a diretiva executa o comando `pkg-config`, então esse comando precisa estar instalado e
precisa dar certo. Quando ele falha (não está instalado, o pacote é desconhecido, uma
dependência não se resolve), o gerador C padrão não acrescenta nenhuma opção para essa
diretiva e não avisa nada. Se as opções que ele daria forem necessárias e não vierem de outro
lugar, o build falha mais adiante, num cabeçalho que o compilador não encontra ou num símbolo
que o ligador não consegue resolver.

Por isso, o melhor é proteger a diretiva `#pkgconfig`, para que o programa ainda informe as suas
opções quando a resolução falhar. É o que fazem os módulos da biblioteca padrão que se ligam
a uma biblioteca externa.

Se nenhuma opção for passada, ele acrescenta `--cflags` e `--libs` ao pkgconfig (não ao V).
Em outras palavras, as duas linhas abaixo fazem a mesma coisa:

```v oksyntax
#pkgconfig r_core
#pkgconfig --cflags --libs r_core
```

Os arquivos `.pc` são procurados nos caminhos padrão do próprio pkg-config; o usuário pode
acrescentar caminhos com a variável de ambiente `PKG_CONFIG_PATH`. Vários módulos podem ser
passados.

Para conferir se um pkg-config existe, use `$pkgconfig('pkg')` como condição de "if" de tempo de
compilação. Se ele existir, o ramo é gerado. Use `$else` ou `$else $if` para tratar os outros
casos.

```v ignore
$if $pkgconfig('mysqlclient') {
	#pkgconfig mysqlclient
} $else $if $pkgconfig('mariadb') {
	#pkgconfig mariadb
}
```

A condição executa o mesmo comando; por isso informa todo pacote como ausente quando o
`pkg-config` não está instalado. É isso que a torna uma proteção útil: quando o comando não
consegue rodar, ou a consulta a um pacote falha, o ramo `$else` é escolhido e pode fornecer
opções alternativas.

O `vlib/db/sqlite/sqlite.c.v` protege a sua diretiva desse jeito, informando ele mesmo as opções
quando `sqlite3` não se resolve (resumido aqui; ele também tem um ramo `windows`):

```v ignore
$if $pkgconfig('sqlite3') {
	#pkgconfig sqlite3
	#include "sqlite3.h"
} $else $if darwin {
	// o macOS já vem com a libsqlite3, então não exija um amalgamation baixado à parte.
	#flag darwin -lsqlite3
} $else {
	#flag -I@VEXEROOT/thirdparty/sqlite
	#include "sqlite3.h"
	#flag @VEXEROOT/thirdparty/sqlite/sqlite3.c
}
```

Quando uma diretiva cita vários pacotes, consulte todos. Uma proteção em só um deles ainda
entra na diretiva quando o que falta é outro, e ali as opções se perdem.

## Incluindo código C {#including-c-code}

Você também pode incluir código C direto no seu módulo V.
Por exemplo, digamos que o seu código C está numa pasta chamada 'c' dentro da pasta do módulo.
Então:

* Coloque um arquivo v.mod na pasta de cima do seu módulo (se você criou o módulo com `v new`,
  já tem um arquivo v.mod). Por exemplo:

```v ignore
Module {
	name: 'mymodule',
	description: 'My nice module wraps a simple C library.',
	version: '0.0.1'
	dependencies: []
}
```

* Acrescente estas linhas no começo do seu módulo:

```v oksyntax
#flag -I @VMODROOT/c
#flag @VMODROOT/c/implementation.o
#include "header.h"
```

> [!NOTE]
> O V substitui @VMODROOT pela *pasta-mãe mais próxima onde há um arquivo v.mod*. Qualquer
> arquivo .v ao lado ou abaixo da pasta do arquivo v.mod pode usar `#flag @VMODROOT/abc` para se
> referir a essa pasta. A pasta @VMODROOT também é *colocada no começo* do caminho de busca de
> módulos, então você pode *importar* outros módulos dentro da sua @VMODROOT só pelo nome.

As instruções acima fazem o V procurar um arquivo .o compilado em
`pasta_do_módulo/c/implementation.o`. Se o V o encontrar, o arquivo .o é ligado ao executável
principal que usou o módulo. Se não encontrar, o V supõe que existe um arquivo
`@VMODROOT/c/implementation.c`, tenta compilá-lo para um arquivo .o e usa esse.

Isso permite ter código C contido num módulo V, o que facilita a sua distribuição. Você pode
ver aqui um exemplo mínimo completo de uso de código C num módulo V que o envolve (wrapper):
[project_with_c_code](https://github.com/vlang/v/tree/master/vlib/v/tests/project_with_c_code).
Outro exemplo, mostrando como passar structs do C para o V e de volta:
[interoperate between C to V to C](https://github.com/vlang/v/tree/master/vlib/v/tests/project_with_c_code_2).

Funções V do módulo `main` chamadas `near`, `far`, `pascal` ou `cdecl` usam nomes C reservados
para evitar as macros definidas pelos cabeçalhos do Windows. Chamadas diretas e valores de
função usam os mesmos nomes. Elas continuam distintas das funções V chamadas `main__near`,
`main__far`, `main__pascal` ou `main__cdecl`. As declarações no namespace `C` mantêm os seus
nomes C.

## Tipos C {#c-types}

Métodos V declarados numa struct C podem ser chamados por campos importados e por cópias locais
dessa struct. O método mantém a visibilidade do módulo V que o declarou.
As chamadas enxergam métodos de módulos importados diretamente pelo caminho completo do módulo.
Se um apelido V dessa struct C declara o mesmo método, as chamadas no apelido usam o método dele.

Apelidos de structs com base C também podem inicializar constantes, inclusive ao compilar com o
MSVC. Um apelido V público de uma struct C pode ser inicializado a partir de outro módulo sem
tornar pública a declaração C por baixo. Nomes de apelidos privados mantêm as restrições de
visibilidade de sempre.

Strings C comuns, terminadas em zero, podem ser convertidas em strings V com
`unsafe { &char(cstring).vstring() }` ou, se você já sabe o tamanho delas, com
`unsafe { &char(cstring).vstring_with_len(len) }`.

> [!NOTE]
> Os métodos `.vstring()` e `.vstring_with_len()` NÃO criam uma cópia da `cstring`;
> por isso você NÃO deve liberá-la depois de chamar o método `.vstring()`.
> Se você precisa fazer uma cópia da string C (algumas APIs da libc, como `getenv`, praticamente
> exigem isso, porque retornam ponteiros para memória interna da libc), pode usar
> `cstring_to_vstring(cstring)`.

No Windows, as APIs C muitas vezes retornam as chamadas strings `wide` (codificação UTF-16).
Elas podem ser convertidas em strings V com `string_from_wide(&u16(cwidestring))`.

O V tem estes tipos para facilitar a interoperabilidade com o C:

- `voidptr` para o `void*` do C,
- `&u8` para o `byte*` do C e
- `&char` para o `char*` do C.
- `&&char` para o `char**` do C

Para converter um `voidptr` numa referência V, use `user := &User(user_void_ptr)`.
A conversão usa o valor de ponteiro guardado, mesmo quando o endereço da variável local
`voidptr` escapa e o armazenamento dela vai para o heap. Já `&user_void_ptr` continua apontando
para essa posição do ponteiro.

Passar `unsafe { nil }` para um parâmetro ponteiro passa um ponteiro nulo, inclusive para
ponteiros de handles que são apelidos de `voidptr`. Resultados de referência de chamadas
genéricas também passam o valor do ponteiro para parâmetros `voidptr`. Por exemplo,
`isnil(identity[&User](unsafe { nil }))` testa se o ponteiro retornado é nulo. Um bloco mutável
que produz `&T` pode passar esse ponteiro para um parâmetro `mut T`, inclusive em funções
genéricas e em funções de módulos importados. Passar um `voidptr` como argumento `mut T`
também repassa o seu ponteiro para o armazenamento original. Ele não copia nem desreferencia o
valor apontado antes de chamar a função, então a função chamada pode verificar se o ponteiro
bruto é nulo antes de acessá-lo. Já um parâmetro `mut voidptr` recebe a posição do ponteiro
de quem chamou e pode substituir o valor de ponteiro guardado ali.

Um `voidptr` também pode ser desreferenciado para uma struct V por conversão:
`user := User(user_void_ptr)`.

[um exemplo de módulo que chama código C a partir do V](https://github.com/vlang/v/blob/master/vlib/v/tests/project_with_c_code/mod1/wrapper.c.v)

## Declarações C {#c-declarations}

Os identificadores C são acessados com o prefixo `C`, de forma parecida com o acesso aos
identificadores de um módulo. As funções precisam ser declaradas de novo no V antes de poderem
ser usadas. Qualquer tipo C pode ser usado depois do prefixo `C`, mas os tipos precisam ser
declarados de novo no V para que se possa acessar os seus membros. Uma declaração `struct C.Nome`
que ninguém usa não gera uma definição de struct C. Inclua o cabeçalho C dono dela ao usar uma
struct definida num cabeçalho. Usar uma struct C em `sizeof` ou `__offsetof` faz referência ao
layout dela, mesmo sem um valor desse tipo. Os wrappers de option gerados, os apelidos de callbacks
e as declarações de arrays fixos também mantêm os layouts de structs C de que precisam.

Para declarar de novo tipos complexos, como no código C a seguir:

```c
struct SomeCStruct {
	uint8_t implTraits;
	uint16_t memPoolData;
	union {
		struct {
			void* data;
			size_t size;
		};

		DataView view;
	};
};
```

os membros das subestruturas de dados podem ser declarados direto na struct que as contém, como
abaixo:

```v
pub struct C.DataView {}

pub struct C.SomeCStruct {
	implTraits  u8
	memPoolData u16
	// Estes membros fazem parte de subestruturas de dados que hoje não dá para representar no V.
	// Declará-los direto assim basta para acessá-los.
	// union {
	// struct {
	data voidptr
	size uint
	// }
	view C.DataView
	// }
}
```

Assim o V fica sabendo que esses membros de dados existem, e eles podem ser usados sem recriar
exatamente a estrutura original.

Outra opção é [embutir](../language/structs.md#embedded-structs) as subestruturas de dados, para
manter uma estrutura de código paralela.

## Exportar para biblioteca compartilhada {#export-to-shared-library}

Por padrão, todas as funções V têm este esquema de nomes no C:
`[nome do módulo]__[nome_da_fn]`.

Por exemplo, `fn foo() {}` no módulo `bar` vira `bar__foo()`.

Para usar um nome de exportação próprio, use o atributo `@[export]`:

```
@[export: 'my_custom_c_name']
fn foo() {
}
```

O mesmo atributo `@[export]` expõe uma variável `__global` numa biblioteca compartilhada,
inclusive em builds que escondem os outros símbolos por padrão.

Ao compilar uma DLL do Windows com `-shared`, o V gera um `DllMain` padrão que chama
`_vinit_caller()` em `DLL_PROCESS_ATTACH` e `_vcleanup_caller()` em `DLL_PROCESS_DETACH`.

Se você exportar o seu próprio `DllMain`, o V não gera o padrão. Chame `C._vinit_caller()` e
`C._vcleanup_caller()` no seu ponto de entrada para manter a preparação e o encerramento padrão
do runtime do V:

```v oksyntax
pub type C.BOOL = int
pub type C.DWORD = u32
pub type C.HINSTANCE = voidptr
pub type C.LPVOID = voidptr

fn C._vinit_caller()
fn C._vcleanup_caller()

@[export: 'DllMain']
pub fn dll_main(hinst C.HINSTANCE, reason C.DWORD, reserved C.LPVOID) C.BOOL {
	_ = hinst
	_ = reserved
	if reason == C.DWORD(1) {
		C._vinit_caller()
	} else if reason == C.DWORD(0) {
		C._vcleanup_caller()
	}
	return C.BOOL(1)
}
```

No exemplo acima, `C.DWORD(1)` é `DLL_PROCESS_ATTACH` e `C.DWORD(0)` é `DLL_PROCESS_DETACH`.

## Traduzindo C para V {#translating-c-to-v}

Arquivos marcados com `@[translated]` mantêm as regras de armazenamento do C: declarações
globais e gravações por ponteiros não exigem opções extras nem blocos `unsafe`. Essas regras
só valem para esses arquivos. Chamadas que retornam ponteiros também podem receber atribuições
de campos. Ponteiros para `char`, `i8` e `u8` com a mesma profundidade de ponteiro são
intercambiáveis em atribuições, retornos, argumentos de função e outros valores tipados dos
arquivos traduzidos. Os arquivos V comuns mantêm as suas verificações de tipo de ponteiro; as
chamadas a funções C também aceitam esses ponteiros de caracteres.

Nos arquivos traduzidos, arrays fixos viram ponteiros para os seus elementos, inclusive quando
comparados com ponteiros. Literais de arrays aninhados mantêm o tipo de array completo nessas
comparações. O C gerado para eles usa inicializadores com chaves aninhadas, suportados por GCC,
Clang e TinyCC.

Arquivos marcados com `@[translated]` mantêm as conversões escalares do C entre números, enums e
booleanos. Esses escalares podem ser misturados em expressões aritméticas e atribuições
compostas. Escalares inteiros podem ser usados em expressões bit a bit. Valores escalares e
ponteiros, inclusive ponteiros de função, podem servir de condição. Os arquivos V comuns
mantêm as verificações de tipo e de condição do V, mesmo quando compilados junto com arquivos
traduzidos. Conversões para o `int` traduzido usam a largura do `int` C do destino em
atribuições, chamadas e retornos. Atribuições compostas com números misturados usam as
conversões aritméticas do C antes de guardar o resultado. Isso inclui `rune` como inteiro sem
sinal de 32 bits e enums com os seus tipos base declarados.

Arquivos marcados com `@[translated] module ...` também aceitam condições de expressão geradas
pelo C2V, inclusive expressões `if` aninhadas e subtração de um operando negativo.
Atualizações de ponteiro pós-fixas seguidas de uma atribuição com desreferência na linha
seguinte encerram a instrução atual, inclusive atribuições compostas. As outras operações
aritméticas continuam depois da quebra de linha. Um `sizeof` traduzido reconhece operandos
constantes mesmo quando as declarações deles aparecem mais adiante no módulo. Só os arquivos de
código escolhidos para o destino e as definições de tempo de compilação contribuem com
declarações. Apelidos de tipo em minúsculas declarados no mesmo arquivo continuam sendo
operandos de tipo do `sizeof`. Variáveis C locais traduzidas podem ser atualizadas sem uma
declaração `mut` explícita.

Código gerado por outros compiladores muitas vezes só precisa que as regras de nomes do V sejam
afrouxadas, sem a semântica C acima. Marque um módulo desses com `@[generated]`:

```v
@[generated]
module main

struct _zbr_ty_Point {
	xPos int
}

fn _zbr_ty_Point.new(xPos int) _zbr_ty_Point {
	return _zbr_ty_Point{
		xPos: xPos
	}
}

fn camelCase(p _zbr_ty_Point) int {
	_value := p.xPos
	return _value + 1
}

fn main() {
	println(camelCase(_zbr_ty_Point.new(41)))
}
```

O atributo tem de ficar numa linha `module` explícita, incluindo `module main`, e vale só para o
arquivo onde está; por isso marque cada arquivo gerado de um módulo. Num arquivo desses, os nomes
de funções, métodos, variáveis, parâmetros, constantes, campos e globais podem usar camelCase
e começar com `_`, e os nomes de tipos não precisam começar com letra maiúscula. Só os nomes
de tipos podem começar com letra maiúscula, porque o V depende disso para distinguir `Tipo{}` e
`Tipo(x)` de valores.

Alguns nomes continuam inválidos, porque o código C gerado precisa deles: nenhum nome pode conter
`__`, nomes de tipos não podem terminar com `_`, e os outros nomes não podem começar com `_` e
uma letra maiúscula, nem ser formados por `_`, letras minúsculas e dígitos, como `_t1`. Um tipo
não pode ter o mesmo nome de uma função ou constante do seu módulo, nem de uma função
embutida, e interfaces não podem ter os campos `_typ` e `_object`. As palavras-chave continuam
reservadas, os nomes de módulos seguem as regras de sempre e todo o resto, inclusive as
verificações de tipo e a mutabilidade, funciona exatamente como nos arquivos V comuns.
Conversões como `t(x)` para um tipo cujo nome começa em minúscula funcionam dentro do módulo
dele.

O V consegue traduzir o seu código C para código V legível e gerar wrappers V por cima de
bibliotecas C.

Hoje o C2V usa a AST do Clang para gerar V; então, para traduzir um arquivo C para V, você
precisa ter o Clang instalado na máquina.
No primeiro uso, o `v translate` baixa e compila o C2V automaticamente.

Primeiro, vamos criar um programa simples, `test.c`:

```c
#include "stdio.h"

int main() {
	for (int i = 0; i < 10; i++) {
		printf("hello world\n");
	}
        return 0;
}
```

Rode `v translate test.c`, e o V gera `test.v`:

```v
fn main() {
	for i := 0; i < 10; i++ {
		println('hello world')
	}
}
```

Para gerar um wrapper por cima de uma biblioteca C, use este comando:

```bash
v translate wrapper c_code/libsodium/src/libsodium
```

Isso gera um diretório `libsodium` com um módulo V.

Exemplo de um wrapper da libsodium gerado pelo C2V:

https://github.com/vlang/libsodium

<br>

Quando você deve traduzir código C e quando deve só chamar código C a partir do V?

Se você tem código C bem escrito e bem testado, é claro que sempre pode só chamar esse código
C a partir do V.

Traduzi-lo para V dá várias vantagens:

- Se você pretende continuar desenvolvendo esse código, agora tem tudo numa linguagem só, que é
  muito mais segura e mais fácil de desenvolver que o C.
- A compilação cruzada fica muito mais fácil. Você não precisa se preocupar com ela.
- Também acabam as opções de build e os arquivos de include.

## Contornando problemas do C {#working-around-c-issues}

Em alguns casos, a interoperabilidade com o C pode ser muito difícil.
Um desses casos é quando os cabeçalhos conflitam entre si.
Por exemplo, o V precisa incluir as bibliotecas de cabeçalhos do Windows para que os seus
executáveis V funcionem sem problemas em todas as plataformas.

Mas, como as bibliotecas de cabeçalhos do Windows usam nomes extremamente genéricos, como
`Rectangle`, isso causa um conflito se você quiser usar código C que também define um nome
`Rectangle`.

Por padrão, o V usa `WIN32_LEAN_AND_MEAN` nos seus cabeçalhos Windows embutidos, inclusive nos
carregados pelo coletor de lixo. Isso exclui cabeçalhos opcionais, como os de OLE e de
multimídia. Inclua explicitamente os cabeçalhos opcionais do Windows de que precisar, ou use
`#flag windows -DWIN32_FULL` para pedir o conjunto completo de cabeçalhos do Windows. Um
pré-include de configuração também pode definir `WIN32_FULL`.

Para casos bem específicos como esse, o V tem as diretivas `#preinclude` e `#postinclude`.

Essas diretivas permitem configurar coisas *antes* de o V acrescentar as suas bibliotecas
embutidas, e *depois* de toda a geração de código V ter terminado (e, portanto, quando todos os
protótipos, declarações e definições já estão presentes).

Exemplo de uso:
```v ignore
// Isto é incluído antes de as bibliotecas embutidas serem usadas.
#preinclude "pre_include.h"

// Isto é incluído depois de as bibliotecas embutidas serem usadas.
#include "include.h"

// Isto é incluído depois de toda a geração de código V terminar,
// inclusive a da função main do projeto
#postinclude "post_include.h"
```

Um exemplo do que pode ser incluído em `pre_include.h`
pode ser [visto aqui](https://github.com/irishgreencitrus/raylib.v/blob/main/include/pre.h).

Já a diretiva `#postinclude` é útil para integrar frameworks como SDL3 ou Sokol, que insistem em
ter callbacks no seu código, em vez de se comportar como bibliotecas comuns e deixar você decidir
quando chamá-las.

OBSERVAÇÃO: estes são recursos avançados e só serão necessários em casos bem específicos de
interoperabilidade com C. Fora deles, usá-los pode causar mais problemas do que resolve.

Considere usá-los como último recurso!
