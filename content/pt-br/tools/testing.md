+++
title = "Testes"
source = "docs.md#testing"
translation_of_hash = "96a5ca533b06c2b0"
+++

# Testes {#testing}

## Asserts {#asserts}

```v
fn foo(mut v []int) {
	v[0] = 1
}

mut v := [20]
foo(mut v)
assert v[0] < 4
```

Uma instrução `assert` verifica se a sua expressão dá `true`. Se um assert falha, o programa
normalmente aborta. Asserts devem ser usados só para detectar erros de programação. Quando um
assert falha, isso é informado na *stderr*, e os valores de cada lado de um operador de
comparação (como `<`, `==`) são impressos quando possível. Isso ajuda a encontrar facilmente um
valor inesperado. Instruções assert podem ser usadas em qualquer função, não só nas de teste,
o que é prático ao desenvolver algo novo, para manter as suas invariantes sob controle. Os
relatórios de falha mantêm nomes de tipos e literais de string como foram escritos no assert.

> [!NOTE]
> Todas as instruções `assert` são *removidas* quando você compila o programa com a
> opção `-prod`, exceto as que estão em arquivos `_test.v`: `v -prod test` também as verifica.

## Asserts com uma mensagem extra {#asserts-with-an-extra-message}

Esta forma da instrução `assert` imprime a mensagem extra quando falha. Repare que você pode
usar ali qualquer expressão string: literais de string, funções que retornam uma string, strings
que interpolam variáveis etc.

```v
fn test_assertion_with_extra_message_failure() {
	for i in 0 .. 100 {
		assert i * 2 - 45 < 75 + 10, 'assertion failed for i: ${i}'
	}
}
```

## Asserts que não abortam o programa {#asserts-that-do-not-abort-your-program}

Quando você está prototipando funcionalidades e testes, às vezes é melhor
ter asserts que não param o programa, só imprimem as falhas. Para isso,
marque as funções que contêm os asserts com a tag `[assert_continues]`.
Por exemplo, rodar este programa:

```v
@[assert_continues]
fn abc(ii int) {
	assert ii == 2
}

for i in 0 .. 4 {
	abc(i)
}
```

... produz esta saída:

```
assert_continues_example.v:3: FAIL: fn main.abc: assert ii == 2
   left value: ii = 0
   right value: 2
assert_continues_example.v:3: FAIL: fn main.abc: assert ii == 2
   left value: ii = 1
  right value: 2
assert_continues_example.v:3: FAIL: fn main.abc: assert ii == 2
   left value: ii = 3
  right value: 2
```

> [!NOTE]


## Arquivos de teste {#test-files}

```v
// hello.v
module main

fn hello() string {
	return 'Hello world'
}

fn main() {
	println(hello())
}
```

```v failcompile
// hello_test.v
module main

fn test_hello() {
	assert hello() == 'Hello world'
}
```

Para rodar o arquivo de teste acima, use `v hello_test.v`. Isso verifica se a função `hello`
produz a saída correta. O V executa todas as funções de teste do arquivo.

> [!NOTE]
> Todos os arquivos `_test.v` (externos e internos) são compilados como *programas
> separados*. Ou seja, você pode ter quantos arquivos `_test.v` e quantos testes quiser neles:
> eles não afetam em nada a compilação normal do resto do código nos arquivos `.v`, só quando
> você roda explicitamente `v file_test.v` ou `v test .`.

* Todas as funções de teste precisam estar num arquivo de teste cujo nome termina em `_test.v`.
* Os nomes das funções de teste precisam começar com `test_` para serem executadas.
* Funções normais também podem ser definidas em arquivos de teste e precisam ser chamadas
  manualmente. Outros
  símbolos também podem ser definidos em arquivos de teste, como tipos.
* Há dois tipos de teste: externos e internos.
* Testes internos precisam *declarar* o seu módulo, como todos os outros arquivos .v
  do mesmo módulo. Testes internos podem até chamar funções privadas do
  mesmo módulo.
* Testes externos precisam *importar* os módulos que testam. Eles não
  têm acesso às funções e tipos privados dos módulos. Só podem testar
  a API externa/pública que um módulo oferece.

No exemplo acima, `test_hello` é um teste interno que pode chamar
a função privada `hello()`, porque `hello_test.v` tem `module main`,
assim como `hello.v`, ou seja, os dois fazem parte do mesmo módulo. Repare também que,
como `module main` é um módulo comum como os outros, testes internos também podem
ser usados para testar funções privadas nos arquivos .v do seu programa principal.

Você também pode definir estas funções de teste especiais num arquivo de teste:

* `testsuite_begin`, que roda *antes* de todas as outras funções de teste.
* `testsuite_end`, que roda *depois* de todas as outras funções de teste.

Se uma função de teste tem um tipo de retorno com erro, qualquer erro propagado faz o teste
falhar:

```v
import strconv

fn test_atoi() ! {
	assert strconv.atoi('1')! == 1
	assert strconv.atoi('one')! == 1 // o teste vai falhar
}
```

## Rodar testes {#running-tests}

Para rodar as funções de teste de um arquivo de teste, use `v foo_test.v`.

Para testar um módulo inteiro, use `v test mymodule`. Você também pode usar `v test .` para
testar tudo o que está na pasta atual (e nas subpastas). Passe a opção `-stats` para ver mais
detalhes sobre cada teste executado.

Você pode colocar dados de teste extras, inclusive arquivos-fonte .v, numa pasta chamada
`testdata`, logo ao lado dos seus arquivos _test.v. O framework de testes do V *ignora*
essas pastas ao procurar testes para rodar. Isso é útil se você quer
colocar arquivos .v com código V inválido, ou outros testes, inclusive alguns que se sabe que
falham, que devem ser rodados de um jeito ou com opções específicas por um arquivo _test.v
pai.

> [!NOTE]
> O caminho do compilador V está disponível em @VEXE, então um arquivo _test.v pode
> facilmente rodar *outros* arquivos de teste assim:

```v oksyntax
import os

fn test_subtest() {
	res := os.exec([@VEXE, 'other_test.v'])
	assert res.exit_code == 1
	assert res.output.contains('other_test.v does not exist')
}
```

## Cobertura de testes {#test-coverage}

O backend C pode registrar a cobertura de linhas e de funções de uma execução de testes:

```sh
v -no-skip-unused -coverage vcov/ test mymodule/
v cover vcov/
v cover vcov/ --functions
v cover vcov/ --uncovered
v cover vcov/ --json coverage.json
```

`-no-skip-unused` mantém no build as funções que nenhum teste chama. A cobertura de funções
registra a entrada numa função, inclusive numa com corpo vazio; ela não mede ramos. Os
relatórios somam as chamadas de funções de todos os arquivos de teste. Apague a pasta de
cobertura antes de registrar uma execução nova, para que as execuções anteriores não somem
chamadas.

`v cover vcov/ --write-tests --filter mymodule/` acrescenta testes iniciais ao lado dos
arquivos-fonte escolhidos, dentro do diretório de trabalho. Use `--dry-run` para ver antes o
conteúdo gerado. Os testes existentes são preservados. O teste inicial pode chamar funções com
argumentos simples de valor zero; assinaturas genéricas, com option, result, tupla e outras
complexas recebem um comentário no lugar. Troque o `assert true` gerado por um assert que faça
sentido antes de usar os testes.
