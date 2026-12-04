+++
title = "Programas de linha de comando com flag"
translation_of_hash = "044775bf42a0f604"
+++

# Programas de linha de comando com flag {#command-line-apps-with-flag}

Este guia monta um pequeno programa de linha de comando, o `greet`, que lê opções como
`--name Ana` e `-t 2`, mostra a própria ajuda e avisa quando a entrada está errada.
Ele usa o módulo `flag`, que preenche uma struct a partir da linha de comando.

## O programa {#the-program}

Crie um projeto e troque o `main.v` por:

```bash
v new greet
cd greet
```

```v
module main

import flag
import os

@[name: 'greet']
@[version: '1.0.0']
@[xdoc: 'Prints a greeting.']
struct Config {
	name  string = 'World' @[short: n; xdoc: 'Who to greet']
	times int    = 1       @[short: t; xdoc: 'How many times']
	shout bool             @[short: s; xdoc: 'Print in upper case']
	help  bool             @[short: h; xdoc: 'Show this help']
}

fn main() {
	config, rest := flag.to_struct[Config](os.args, skip: 1) or {
		eprintln(err.msg())
		exit(1)
	}
	if config.help {
		println(flag.to_doc[Config]()!)
		exit(0)
	}
	if rest.len > 0 {
		eprintln('unknown arguments: ${rest}')
		exit(1)
	}
	mut msg := 'Hello, ${config.name}!'
	if config.shout {
		msg = msg.to_upper()
	}
	for _ in 0 .. config.times {
		println(msg)
	}
}
```

## Como funciona {#how-it-works}

- Cada campo de `Config` é uma opção. O campo `name` vira `--name`; um campo como `dry_run`
  viraria `--dry-run`.
- `@[short: n]` acrescenta a forma curta `-n`. `@[only: n]` aceitaria *só* `-n`.
- O valor padrão do campo (`= 'World'`) vale quando a opção não é passada.
- Um campo `bool` é um interruptor: `--shout` o deixa `true`, e ele não recebe valor.
- `flag.to_struct[Config](os.args, skip: 1)` lê os argumentos. O `skip: 1` pula o
  `os.args[0]`, que é o caminho do próprio programa. Ele devolve a struct preenchida e os
  argumentos que não casaram com nenhum campo.
- Quando um valor tem o tipo errado (`-t abc`), o `to_struct` retorna um erro, e o bloco `or`
  o mostra e sai com código 1.
- `flag.to_doc[Config]()` escreve o texto de ajuda a partir dos atributos.

## Experimente {#try-it}

```bash
v -o greet .
./greet
./greet --name Ana -t 2 --shout
./greet --times=3 -n Caio
./greet -h
./greet -t abc
```

A saída de `./greet --name Ana -t 2 --shout`:

```text
HELLO, ANA!
HELLO, ANA!
```

A saída de `./greet -h`:

```text
greet 1.0.0
-----------------------------------------------
Prints a greeting.

Options:
  -n, --name <string>       Who to greet

  -t, --times <int>         How many times

  -s, --shout               Print in upper case

  -h, --help                Show this help
```

E `./greet -t abc` mostra isto e sai com código 1:

```text
can not assign non-integer value `abc` from flag `-t` to `Config.times`
```

## Códigos de saída {#exit-codes}

`exit(0)` quer dizer sucesso, e qualquer outro número quer dizer falha. Scripts e CI usam esse
código, então retorne `1` (ou outro código diferente de zero) sempre que o programa não
conseguir fazer o trabalho dele. Escreva as mensagens de erro com `eprintln`, que vai para a
saída de erro e não se mistura com a saída normal.

## Indo além {#going-further}

- Argumentos posicionais, como os nomes de arquivo em `greet a.txt b.txt`, voltam em `rest`.
- Opções repetidas (`-v -v -v`) e arrays (`-w 1 -w 2`) são aceitos. Veja o README do módulo
  [`flag`](../api/flag.html).
- Para programas com subcomandos, como `git commit` ou `v test`, use o módulo
  [`cli`](../api/cli.html).
