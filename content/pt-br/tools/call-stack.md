+++
title = "Pilha de chamadas"
source = "docs.md#call-stack"
translation_of_hash = "3ff07c94d2f5fd69"
+++

# Pilha de chamadas {#call-stack}

Você também pode mostrar a pilha de chamadas (call stack) atual com o `v.debug`.

Para ativar esse recurso, acrescente a opção `-d callstack` ao compilar ou executar
o seu código:

```v
import v.debug

fn test(i int) {
	if i > 9 {
		debug.dump_callstack()
	}
}

fn do_something() {
	for i := 0; i <= 10; i++ {
		test(i)
	}
}

fn main() {
	do_something()
}
```

```
$ v -d callstack run example.v
Backtrace:
--------------------------------------------------
example.v:16   | > main.main
example.v:11   |  > main.do_something
example.v:5    |   > main.test
--------------------------------------------------
```
