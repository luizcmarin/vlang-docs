+++
title = "Depurador"
source = "docs.md#debugger"
translation_of_hash = "17af44c7f7332356"
+++

# Depurador {#debugger}

Para usar o *depurador nativo do V*, coloque a instrução `$dbg` no seu código, no ponto onde
você quer que o depurador seja chamado.

```v
fn main() {
	a := 1
	$dbg;
}
```

Ao executar esse código V, o programa para no REPL do depurador quando a execução chega à
instrução `$dbg`.

```
$ v run example.v
Break on [main] main in example.v:3
example.v:3 vdbg>
```

Nesse ponto a execução está parada e o depurador está disponível.

Para ver os comandos disponíveis, digite
?, h ou help. (O autocompletar de comandos funciona, exceto no Windows.)

```
example.v:3 vdbg> ?
vdbg commands:
  anon?                 check if the current context is anon
  bt                    prints a backtrace
  c, continue           continue debugging
  generic?              check if the current context is generic
  heap                  show heap memory usage
  h, help, ?            show this help
  l, list [lines]       show some lines from current break (default: 3)
  mem, memory           show memory usage
  method?               check if the current context is a method
  m, mod                show current module name
  p, print <var>        prints an variable
  q, quit               exits debugging session in the code
  scope                 show the vars in the current scope
  u, unwatch <var>      unwatches a variable
  w, watch <var>        watches a variable
```

Vamos experimentar o comando `scope`, para inspecionar o contexto do escopo atual.

```
example.v:3 vdbg> scope
a = 1 (int)
```

Ótimo! Temos o nome da variável, o seu valor e o nome do seu tipo.

E para imprimir só uma variável, e não o escopo inteiro?

É só digitar `p a`.

Para observar (watch) uma variável pelo nome, use:

`w a` (onde `a` é o nome da variável)

Para parar de observar a variável (`unwatch`), use `u a`.

Vejamos mais um exemplo:

```
fn main() {
	for i := 0; i < 4; i++ {
		$dbg
	}
}
```

Executando de novo, temos: `Break on [main] main in example.v:3`

Se quisermos ler o código-fonte em volta, podemos usar o comando `l` ou `list`.

```
example.v:3 vdbg> l
0001  fn main() {
0002    for i := 0; i < 4; i++ {
0003>           $dbg
0004    }
0005  }
```

O padrão é ler 3 linhas antes e 3 linhas depois, mas você pode
passar um parâmetro ao comando para ler mais linhas, como `l 5`.

Agora vamos observar a variável mudando neste laço.

```
example.v:3 vdbg> w i
i = 0 (int)
```

Para continuar até o próximo ponto de parada, digite o comando `c` ou `continue`.

```
example.v:3 vdbg> c
Break on [main] main in example.v:3
i = 1 (int)
```

`i` e o seu valor são impressos automaticamente, porque `i` está na lista de observação.

Para repetir o último comando dado, neste caso o `c`,
basta apertar a tecla *Enter*.

```
example.v:3 vdbg>
Break on [main] main in example.v:3
i = 2 (int)
example.v:3 vdbg>
Break on [main] main in example.v:3
i = 3 (int)
example.v:3 vdbg>
```

Você também pode ver o uso de memória com o comando `mem` ou `memory`,
verificar se o contexto atual é uma função anônima (`anon?`), um método (`method?`)
ou um método genérico (`generic?`) e limpar a janela do terminal (`clear`).
