+++
title = "Constantes"
source = "docs.md#constants"
translation_of_hash = "4e7f07de24b70f6d"
+++

# Constantes {#constants}

Dentro do próprio módulo, uma constante pode ser escrita com o nome do módulo na frente,
inclusive nos testes do módulo.

Uma constante array fixo pode ser inicializada por uma chamada de função; a chamada roda durante
a inicialização. Constantes array fixo podem conter arrays dinâmicos, incluindo outras
constantes e literais de array. Os elementos delas são inicializados na partida do programa,
depois das constantes de que dependem. Constantes sum type com variantes agregadas são
inicializadas na partida do programa, inclusive ao compilar com GCC. O sum type resolvido delas
continua o mesmo quando um alias de import tem o mesmo prefixo de módulo.

```v
const pi = 3.14
const world = '世界'

println(pi)
println(world)
```

Constantes são declaradas com `const`. Elas só podem ser definidas no nível do módulo (fora das
funções). Variáveis globais podem deduzir o tipo a partir de constantes, inclusive constantes
inicializadas por funções. Ponteiros globais para literais de array fixo são inicializados na
partida do programa, incluindo elementos aninhados calculados por chamadas de função.

O valor de uma constante nunca pode ser alterado. Você também pode declarar uma constante
sozinha:

```v
const e = 2.71828
```

O inicializador de uma constante pode chamar uma função de mesmo nome, como
`const answer = answer()`. Ler a própria constante no seu inicializador continua sendo um ciclo.
As dependências nas expressões do inicializador e nas funções auxiliares chamadas são
resolvidas no módulo e no arquivo-fonte do inicializador. Esse contexto se mantém quando a
inicialização espera por outra constante.

As constantes do V são mais flexíveis que as da maioria das linguagens. Você pode atribuir
valores mais complexos:

```v
struct Color {
	r int
	g int
	b int
}

fn rgb(r int, g int, b int) Color {
	return Color{
		r: r
		g: g
		b: b
	}
}

const numbers = [1, 2, 3]
const red = Color{
	r: 255
	g: 0
	b: 0
}
// avalia a chamada de função em tempo de compilação*
const blue = rgb(0, 0, 255)

println(numbers)
println(red)
println(blue)
```

\* Em andamento: por enquanto, as chamadas de função são avaliadas na partida do programa.

Normalmente variáveis globais não são permitidas, então isso pode ser muito útil.

**Módulos**

Constantes podem ser tornadas públicas com `pub const`:

```v oksyntax
module mymodule

pub const golden_ratio = 1.61803

fn calc() {
	println(golden_ratio)
}
```

A palavra-chave `pub` só é permitida antes da palavra-chave `const` e não pode ser usada dentro
de um bloco `const ( )`.

Dentro do módulo onde foram definidas, as constantes podem ser usadas sem o prefixo do módulo.
Para acessar uma constante pública de outro módulo, coloque o nome do módulo na frente.

## Prefixo de módulo obrigatório {#required-module-prefix}

Os nomes de constantes precisam estar em `snake_case`. Fora do módulo onde a constante foi
definida, é preciso escrever o caminho completo. Por exemplo, use `math.pi` para acessar a
constante pública `pi` de outro módulo. Dentro do módulo `math`, dá para usar só `pi`.

<!--
Many people prefer all caps consts: `TOP_CITIES`. This wouldn't work
well in V, because consts are a lot more powerful than in other languages.
They can represent complex structures, and this is used quite often since there
are no globals:

```v oksyntax
println('Top cities: ${top_cities.filter(.usa)}')
```
-->
