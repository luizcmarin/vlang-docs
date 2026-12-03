+++
title = "Importar módulos"
source = "docs.md#module-imports"
translation_of_hash = "7cb1d556f7ac7f39"
+++

# Importar módulos {#module-imports}

Para saber como criar um módulo, veja [Módulos](modules.md).

Módulos são importados com a palavra-chave `import`:

```v
import os

fn main() {
	// lê texto da entrada padrão
	name := os.input('Enter your name: ')
	println('Hello, ${name}!')
}
```

Esse programa pode usar qualquer definição pública do módulo `os`, como
a função `input`. Veja a documentação da [biblioteca padrão](https://modules.vlang.io/)
para uma lista dos módulos mais comuns e dos seus símbolos públicos.

Por padrão, você precisa escrever o prefixo do módulo toda vez que chama uma função externa.
Isso pode parecer verboso no começo, mas deixa o código bem mais legível
e fácil de entender: fica sempre claro qual função de
qual módulo está sendo chamada. Isso ajuda especialmente em bases de código grandes.

Uma função declarada no módulo atual, ou guardada numa variável local, mantém o seu próprio
comportamento mesmo quando tem o mesmo nome de uma função da biblioteca padrão. Por exemplo,
`join_path('a', 'b')` chama essa função local; `os.join_path('a', 'b')` chama a função do `os`.
Uma função local também tem prioridade dentro do módulo da biblioteca que define
uma função com o mesmo nome.

Imports cíclicos entre módulos não são permitidos, como em Go.

## Imports seletivos {#selective-imports}

Você também pode importar funções e tipos específicos de um módulo diretamente:

```v
import os { input }

fn main() {
	// lê texto da entrada padrão
	name := input('Enter your name: ')
	println('Hello, ${name}!')
}
```

> [!NOTE]
> Isso também importa o módulo. Além disso, não vale para constantes: elas sempre
> precisam do prefixo.

Você pode importar vários símbolos específicos de uma vez:

```v
import os { input, user_os }

name := input('Enter your name: ')
println('Name: ${name}')
current_os := user_os()
println('Your OS is ${current_os}.')
```
## Hierarquia de módulos {#module-hierarchy}

> [!NOTE]
> Esta seção vale quando os arquivos .v não estão na pasta raiz do projeto.

O nome do módulo nos arquivos .v precisa ser igual ao nome da pasta deles.

Um arquivo .v `./abc/source.v` precisa começar com `module abc`. Todos os arquivos .v dessa pasta
pertencem ao mesmo módulo `abc`. Eles também devem começar com `module abc`.

Se você tem `abc/def/` e arquivos .v nas duas pastas, pode fazer `import abc`, mas também
vai precisar de `import abc.def` para chegar aos símbolos da subpasta. Os dois são independentes.

Na instrução `module nome`, o nome nunca repete a hierarquia de pastas, só a própria pasta.
Então, em `abc/def/source.v`, a primeira linha é `module def`, e não `module abc.def`.

As instruções `import nome_do_modulo` precisam respeitar a hierarquia de arquivos: você não
pode fazer `import def`, só `import abc.def`.

Para usar um símbolo do módulo, como uma função ou uma constante, basta o nome do módulo como
prefixo:

```v ignore
module def

// func é uma função de exemplo.
pub fn func() {
	println('func')
}
```

pode ser chamada assim:

```v ignore
module main

import def

fn main() {
	def.func()
}
```

Uma função que está em `abc/def/source.v` é chamada com `def.func()`, e não com
`abc.def.func()`.

Isso sempre significa um *único prefixo*, qualquer que seja a profundidade do submódulo. Esse
comportamento achata a hierarquia de módulos e submódulos. Se você tiver dois módulos com o
mesmo nome em pastas diferentes, use apelidos de import (veja abaixo).


## Apelidos de import {#module-import-aliasing}

Qualquer módulo importado pode receber um apelido com a palavra-chave `as`:

> [!NOTE]
> Este exemplo só compila se você tiver criado `mymod/sha256/somename.v` (o nome de um
> submódulo vem do caminho dele, não do nome dos arquivos .v que estão dentro).

```v failcompile
import crypto.sha256
import mymod.sha256 as mysha256

fn main() {
	v_hash := sha256.sum('hi'.bytes()).hex()
	my_hash := mysha256.sum('hi'.bytes()).hex()
	assert my_hash == v_hash
}
```

Um módulo aninhado como `app.html` pode importar um módulo diferente chamado `net.html`, com ou
sem apelido. O caminho completo de cada módulo é o que define a sua identidade. Um módulo não
pode importar o seu próprio caminho completo, mesmo quando o projeto não tem um arquivo `v.mod`.

Não é possível dar apelido a uma função ou a um tipo importado.
Mas você _pode_ redeclarar um tipo.

```v
import time
import math

type MyTime = time.Time

fn (mut t MyTime) century() int {
	return int(1.0 + math.trunc(f64(t.year) * 0.009999794661191))
}

fn main() {
	mut my_time := MyTime{
		year:  2020
		month: 12
		day:   25
	}
	println(time.new(my_time).http_header_string())
	println('Century: ${my_time.century()}')
}
```
