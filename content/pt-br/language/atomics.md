+++
title = "Atomics"
source = "docs.md#atomics"
translation_of_hash = "3285845baa89b7f2"
+++

# Atomics {#atomics}

O V ainda não tem suporte próprio para atomics, mas dá para tratar variáveis como atomics
[chamando funções C](../advanced/v-and-c.md) a partir do V. As funções atômicas padrão do
C11, como `atomic_store()`, normalmente são definidas com macros e truques do compilador C, para
oferecer uma espécie de *função C sobrecarregada*. Como o V, de propósito, não tem sobrecarga
de funções, existem funções de embrulho definidas em headers C chamados `atomic.h`, que fazem
parte da infraestrutura do compilador V.

Há funções de embrulho para todos os tipos inteiros sem sinal e para ponteiros (o `u8` não é
totalmente suportado no Windows). O nome da função termina com o nome do tipo, por exemplo
`C.atomic_load_ptr()` ou `C.atomic_fetch_add_u64()`.

Para usar essas funções, é preciso incluir o header C do sistema operacional em uso e declarar
as funções que você vai chamar. Exemplo:

```v globals
$if windows {
	#include "@VEXEROOT/thirdparty/stdatomic/win/atomic.h"
} $else {
	#include "@VEXEROOT/thirdparty/stdatomic/nix/atomic.h"
}

// declare as funções que vamos usar - o V não lê o header C
fn C.atomic_store_u32(&u32, u32)
fn C.atomic_load_u32(&u32) u32
fn C.atomic_compare_exchange_weak_u32(&u32, &u32, u32) bool
fn C.atomic_compare_exchange_strong_u32(&u32, &u32, u32) bool

const num_iterations = 10000000

// veja a seção "Variáveis globais" mais adiante
__global (
	atom u32 // variável comum, mas usada como atomic
)

fn change() int {
	mut races_won_by_change := 0
	for {
		mut cmp := u32(17) // valor endereçável para comparar e para guardar o valor encontrado
		// versão atômica de `if atom == 17 { atom = 23 races_won_by_change++ } else { cmp = atom }`
		if C.atomic_compare_exchange_strong_u32(&atom, &cmp, 23) {
			races_won_by_change++
		} else {
			if cmp == 31 {
				break
			}
			cmp = 17 // atribui de novo, porque foi sobrescrito com o valor de atom
		}
	}
	return races_won_by_change
}

fn main() {
	C.atomic_store_u32(&atom, 17)
	t := spawn change()
	mut races_won_by_main := 0
	mut cmp17 := u32(17)
	mut cmp23 := u32(23)
	for i in 0 .. num_iterations {
		// versão atômica de `if atom == 17 { atom = 23 races_won_by_main++ }`
		if C.atomic_compare_exchange_strong_u32(&atom, &cmp17, 23) {
			races_won_by_main++
		} else {
			cmp17 = 17
		}
		desir := if i == num_iterations - 1 { u32(31) } else { u32(17) }
		// versão atômica de `for atom != 23 {} atom = desir`
		for !C.atomic_compare_exchange_weak_u32(&atom, &cmp23, desir) {
			cmp23 = 23
		}
	}
	races_won_by_change := t.wait()
	atom_new := C.atomic_load_u32(&atom)
	println('atom: ${atom_new}, #exchanges: ${races_won_by_main + races_won_by_change}')
	// imprime `atom: 31, #exchanges: 10000000`)
	println('races won by\n- `main()`: ${races_won_by_main}\n- `change()`: ${races_won_by_change}')
}
```

Neste exemplo, tanto `main()` quanto a thread `change()` tentam trocar o valor `17` da global
`atom` por `23`. A troca no sentido contrário é feita exatamente 10000000 vezes. A última troca
é por `31`, o que faz a thread `change()` terminar.

Não dá para prever quantas trocas acontecem em cada thread, mas a soma é sempre 10000000. (Com
os comandos não atômicos dos comentários, o valor fica maior ou o programa trava, dependendo da
otimização usada pelo compilador.)
