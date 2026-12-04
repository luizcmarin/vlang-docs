+++
title = "Atributos"
source = "docs.md#attributes"
translation_of_hash = "537c8c6277120b3c"
+++

# Atributos {#attributes}

O V tem vários atributos que mudam o comportamento de funções e structs.

`@[noalloc]` verifica que o código alcançável a partir de uma função não aloca memória, com
uma exceção: aumentar um parâmetro array mutável que já existe. `@[noalloc: strict]` proíbe
também esse aumento. Veja [Contratos de alocação](noalloc.md) para as verificações
conservadoras e os contratos de funções externas.

Um atributo é uma instrução para o compilador, escrita dentro de `[]` logo antes da declaração
de uma função, struct ou enum, e vale só para a declaração seguinte. Atributos com argumentos
aceitam tanto a sintaxe `name: value` quanto a de chamada `name(value)`. Os atributos no estilo de
chamada também aceitam argumentos nomeados.

O backend C emite `@[_constructor]` e `@[_destructor]` como atributos de função do GNU, antes do
declarador da função, para que as definições compilem com GCC e Clang. Quando o compilador C
suporta, essas funções rodam antes de `main` e depois que ela retorna. Elas não podem depender
do runtime do V já estar inicializado. Os dois são atributos embutidos e não exigem esquema de
atributo definido pelo usuário. O MSVC ignora esses atributos.

```v
// @[flag] permite usar tipos Enum como campos de bits

@[flag]
enum BitField {
	read
	write
	other
}

fn main() {
	assert 1 == int(BitField.read)
	assert 2 == int(BitField.write)
	mut bf := BitField.read
	assert bf.has(.read | .other) // testa se *pelo menos uma* das flags está ligada
	assert !bf.all(.read | .other) // testa se *todas* as flags estão ligadas
	bf.set(.write | .other)
	assert bf.has(.read | .write | .other)
	assert bf.all(.read | .write | .other)
	bf.toggle(.other)
	assert bf == BitField.read | .write
	assert bf.all(.read | .write)
	assert !bf.has(.other)
	empty := BitField.zero()
	assert empty.is_empty()
	assert !empty.has(.read)
	assert !empty.has(.write)
	assert !empty.has(.other)
	mut full := empty
	full.set_all()
	assert int(full) == 7 // 0x01 + 0x02 + 0x04
	assert full == .read | .write | .other
	mut v := full
	v.clear(.read | .other)
	assert v == .write
	v.clear_all()
	assert v == empty
	assert BitField.read == BitField.from('read')!
	assert BitField.other == BitField.from('other')!
	assert BitField.write == BitField.from(2)!
	assert BitField.zero() == BitField.from('')!
}
```

Os métodos que alteram flags exigem um receiver mutável em código seguro. Um bloco `unsafe` pode
alterar um valor de flag endereçável por meio de uma referência ou variável imutável.
Constantes nomeadas e expressões sem armazenamento endereçável continuam sendo receivers
inválidos.

```v
// @[_allow_multiple_values] permite que um enum tenha valores repetidos.
// Use com cuidado, só quando realmente precisar.

@[_allow_multiple_values]
enum ButtonStyle {
	primary   = 1
	secondary = 2
	success   = 3

	blurple = 1
	grey    = 2
	gray    = 2
	green   = 3
}

fn main() {
	assert int(ButtonStyle.primary) == 1
	assert int(ButtonStyle.blurple) == 1

	assert int(ButtonStyle.secondary) == 2
	assert int(ButtonStyle.gray) == 2
	assert int(ButtonStyle.grey) == 2

	assert int(ButtonStyle.success) == 3
	assert int(ButtonStyle.green) == 3

	assert ButtonStyle.primary == ButtonStyle.blurple
	assert ButtonStyle.secondary == ButtonStyle.grey
	assert ButtonStyle.secondary == ButtonStyle.gray
	assert ButtonStyle.success == ButtonStyle.green
}
```

Descontinuação de campos de struct:

```v oksyntax
module abc

// Só acessos *diretos* a Xyz.d em *outros módulos* geram avisos de descontinuação:
pub struct Xyz {
pub mut:
	a int
	d int @[deprecated: 'use Xyz.a instead'; deprecated_after: '2999-03-01']
	// as tags acima geram só uma nota, já que a data de descontinuação está bem no futuro
}
```

Descontinuação de funções e métodos:

As funções são descontinuadas antes de serem removidas de vez, para dar tempo de os usuários
migrarem o código. Na maioria dos casos, é melhor informar uma data. Uma mudança imediata, sem
data de descontinuação, pode ser usada em funções que se mostraram conceitualmente erradas e
foram superadas por algo muito melhor. Fora isso, é recomendável definir uma data, para dar aos
usuários um período de carência.

Funções descontinuadas geram avisos, que viram erros no build com `-prod`. Para não quebrar o CI
de imediato, é recomendável definir uma data futura, posterior à data em que o código entra.
Isso dá a quem desenvolve projetos em V a chance de ver o aviso pelo menos uma vez e corrigir os
usos. Uma data dentro dos próximos 30 dias supõe que essas pessoas vão compilar o projeto à
mão pelo menos uma vez nesse período. Para mudanças pequenas, é tempo de sobra. Para mudanças
complexas, pode ser preciso mais tempo.

Projetos e mantenedores diferentes podem, com razão, escolher políticas de descontinuação
diferentes. Dependendo do tipo e do impacto da mudança, talvez valha consultá-los antes de
descontinuar uma função.


```v nofmt
// Chamar esta função gera um aviso de descontinuação
@[deprecated]
fn old_function() {}

// Também é possível mostrar uma mensagem própria
@[deprecated: 'use new_function() instead']
fn legacy_function() {}

// Sintaxe equivalente, no estilo de chamada:
@[deprecated('use new_function() instead')]
fn legacy_function_call_style() {}

// Também dá para informar uma data a partir da qual a função passa a
// ser considerada descontinuada. Antes dessa data, as chamadas geram
// notas do compilador: você as vê, mas a compilação não é afetada.
// Depois dessa data, as chamadas viram avisos: a compilação comum
// continua funcionando, mas com -prod não (com -prod, todo aviso é
// tratado como erro).
// 6 meses depois da data de descontinuação, as chamadas viram erros
// de compilação.

@[deprecated: 'use new_function2() instead']
@[deprecated_after: '2021-05-27']
fn legacy_function2() {}

// Sintaxe equivalente, no estilo de chamada:
@[deprecated(msg: 'use new_function2() instead', after: '2021-05-27')]
fn legacy_function2_call_style() {}
```

```v globals
// As chamadas desta função serão expandidas no lugar (inline).
@[inline]
fn inlined_function() {
}

// As chamadas desta função NÃO serão expandidas no lugar.
@[noinline]
fn function() {
}

// Chamadas desta função em expressões de enum podem ser avaliadas em tempo de compilação,
// quando todos os argumentos são constantes de compilação. Parâmetros inteiros, conversões
// e retornos usam a largura declarada. Deslocamentos e divisões de u64 sem sinal mantêm os
// bits altos. Inicializadores de const continuam sendo chamadas em tempo de execução.
@[comptime]
fn make_mask(value u32, shift u32) u32 {
	return value << shift
}

// Esta função NÃO retorna para quem a chamou.
// Funções assim podem ser usadas no fim de blocos or,
// como exit/1 ou panic/1. Elas não podem ter tipo de
// retorno e devem terminar em for{} ou chamando outras
// funções `[noreturn]`.
@[noreturn]
fn forever() {
	for {}
}

// A struct a seguir precisa ser alocada no heap. Por isso, só pode ser usada como
// referência (`&Window`) ou dentro de outra referência (`&OuterStruct{ Window{...} }`).
// Veja a seção "Pilha e heap"
@[heap]
struct Window {
}

// As chamadas da função a seguir precisam estar em blocos unsafe{}.
// O código no corpo de `risky_business()` continua sendo verificado,
// a não ser que você também o coloque em blocos `unsafe {}`.
// Isso é útil quando você quer uma função `[unsafe]` que faz
// verificações antes/depois de uma operação insegura e que continua
// aproveitando os recursos de segurança do V.
@[unsafe]
fn risky_business() {
	// código que será verificado, talvez checando pré-condições
	unsafe {
		// código que *não será* verificado, como aritmética de ponteiros,
		// acesso a campos de union, chamadas a outras funções `[unsafe]` etc.
		// Em geral, é bom deixar o mínimo possível de código
		// dentro de unsafe{}.
		// Veja também [Código inseguro para a memória](#memory-unsafe-code)
	}
	// código que será verificado, talvez checando pós-condições e/ou
	// mantendo invariantes
}

// O mecanismo autofree do V não cuida do gerenciamento de memória nesta função.
// Nela, liberar a memória é responsabilidade sua.
// Nota: isso NÃO tem relação com o coletor de lixo. Só faz o mecanismo
// -autofree ignorar o corpo dessa função.
@[manualfree]
fn custom_allocations() {
}

// A memória apontada pelos argumentos ponteiro desta função não será
// liberada pelo coletor de lixo (se estiver em uso) antes de a função retornar.
// Só para interoperação com C.
@[keep_args_alive]
fn C.my_external_function(voidptr, int, voidptr) int

// A tag @[weak] diz ao compilador C que a próxima declaração é fraca: na hora de ligar,
// se houver outra declaração de um símbolo com o mesmo nome (uma "forte"), ela é usada
// no lugar, *sem erros do linker sobre símbolos duplicados*.
// Só para interoperação com C.

@[weak]
__global abc = u64(1)

// Diz ao V que a global a seguir foi definida no lado C,
// então o V não a inicializa, só dá acesso a ela.
// Só para interoperação com C.

@[c_extern]
__global my_instance C.my_struct
struct C.my_struct {
	a int
	b f64
}

// Diz ao V que a struct a seguir é definida com `typedef struct` no C.
// Só para interoperação com C.
@[typedef]
pub struct C.Foo {}

// Define uma convenção de chamada para a função: stdcall, fastcall ou cdecl.
// A lista também vale para aliases de tipo (veja abaixo).
// Só para interoperação com C.
@[callconv: 'stdcall']
fn C.DefWindowProc(hwnd int, msg int, lparam int, wparam int)

// Define uma convenção de chamada para aliases de tipo função.
// Só para interoperação com C.

@[callconv: 'fastcall']
type FastFn = fn (int) bool

// As chamadas da função a seguir precisam usar o valor de retorno de alguma forma.
// Ignorá-lo gera avisos.
@[must_use]
fn f() int {
	return 42
}

fn g() {
	// só chamar `f()` aqui geraria um aviso
	println(f()) // assim está certo, porque o retorno foi usado como argumento
}

// Só no Windows (e obsoleto; em vez dele, compile com `-subsystem windows`)
// Sem este atributo, todo aplicativo gráfico se comporta assim no Windows:
// Se rodar de um console ou terminal, o terminal fica aberto e mostra os (e)println.
// Se rodar, por exemplo, com dois cliques no Explorer, o aplicativo abre, mas sem
// terminal, e a saída dos (e)println não aparece.
// Use-o para forçar a abertura de um terminal, mesmo quando o aplicativo é iniciado
// pelo Explorer. Só vale antes de main().
@[console]
fn main() {
}
```
