+++
title = "Trace"
source = "docs.md#trace"
translation_of_hash = "4477b1bb5631c4c5"
+++

# Trace {#trace}

Outro recurso do `v.debug` é poder acrescentar funções de gancho (hooks)
antes e depois de cada chamada de função.

Para ativar esse recurso, acrescente a opção `-d trace` ao compilar ou executar
o seu código:

```v
import v.debug

fn main() {
	hook1 := debug.add_before_call(fn (fn_name string) {
		println('> before ${fn_name}')
	})
	hook2 := debug.add_after_call(fn (fn_name string) {
		println('> after ${fn_name}')
	})
	anon := fn () {
		println('call')
	}
	anon()

	// se quiser, você pode remover os hooks:
	debug.remove_before_call(hook1)
	debug.remove_after_call(hook2)
	anon()
}
```

```
$ v -d trace run example.v
> before anon
call
> after anon
call
```
