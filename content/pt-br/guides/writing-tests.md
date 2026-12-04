+++
title = "Escrevendo testes"
translation_of_hash = "e522b458c9866c66"
+++

# Escrevendo testes {#writing-tests}

O V tem um executor de testes embutido: não precisa de biblioteca nem de configuração. Este guia
testa um pequeno módulo e mostra os padrões que você mais vai usar. A referência está em
[Testes](../tools/testing.md).

## O código a testar {#the-code-to-test}

Um projeto com um módulo `mathx`, na pasta `mathx/`:

```v oksyntax
module mathx

// parse_percent transforma '42%' em 42.
pub fn parse_percent(s string) !int {
	if !s.ends_with('%') {
		return error('missing %: ${s}')
	}
	n := s.trim_right('%').int()
	return clamp(n, 0, 100)
}

fn clamp(n int, lo int, hi int) int {
	return if n < lo {
		lo
	} else if n > hi {
		hi
	} else {
		n
	}
}
```

## Os testes {#the-tests}

Os testes ficam num arquivo cujo nome termina em `_test.v`, ao lado do código:
`mathx/mathx_test.v`.

```v oksyntax
module mathx

fn testsuite_begin() {
	println('starting the mathx tests')
}

fn testsuite_end() {
	println('done')
}

// Uma função privada pode ser testada, porque este arquivo está no mesmo módulo.
fn test_clamp() {
	assert clamp(5, 0, 10) == 5
	assert clamp(-1, 0, 10) == 0
	assert clamp(99, 0, 10) == 10
}

fn test_parse_percent_table() {
	cases := {
		'0%':   0
		'42%':  42
		'150%': 100
	}
	for input, want in cases {
		got := parse_percent(input)!
		assert got == want, 'input: ${input}'
	}
}

fn test_parse_percent_error() {
	parse_percent('42') or {
		assert err.msg() == 'missing %: 42'
		return
	}
	assert false, 'expected an error'
}

// Um teste pode retornar um erro com `!`: se retornar, o teste falha.
fn test_with_result() ! {
	assert parse_percent('7%')! == 7
}
```

O que cada parte faz:

- Toda função chamada `test_...` é um teste. Ela não recebe argumentos.
- `assert condição` faz o teste falhar quando a condição é falsa. Depois de uma vírgula, uma
  mensagem explica qual caso falhou: útil dentro de laços.
- A **tabela** em `test_parse_percent_table` confere muitas entradas com um laço só.
  Acrescentar um caso é acrescentar uma linha.
- Para testar um **erro**, chame a função com `or { }`, confira o `err.msg()` dentro dele e dê
  `return`; se nenhum erro veio, o `assert false` faz o teste falhar.
- `testsuite_begin` e `testsuite_end`, se existirem, rodam uma vez antes e depois de todos os
  testes do arquivo: abra ali um banco temporário, por exemplo.
- Um arquivo de teste com `module mathx` enxerga as funções privadas de `mathx`. Um arquivo de
  teste com `import mathx` enxerga só o que é `pub`, como um usuário do módulo enxergaria.

## Rode os testes {#run-them}

```bash
v test .
```

```text
---- Testing... ----------------------------------------------------------------
OK     556.157 ms .../mathx/mathx_test.v
--------------------------------------------------------------------------------
Summary for all V _test.v files: 1 passed, 1 total.
```

| Tarefa | Comando |
|---|---|
| Todos os testes abaixo de uma pasta | `v test .` |
| Um arquivo | `v test mathx/mathx_test.v` |
| Só alguns testes | `v test . -run-only test_clamp` (aceita `*` e `,`) |
| Cada teste e os asserts dele | `v -stats test mathx/` |

## Quando um teste falha {#when-a-test-fails}

Se a tabela dissesse `'42%': 41`, a saída seria:

```text
FAIL   644.181 ms .../mathx/mathx_test.v
mathx/mathx_test.v:26: fn test_parse_percent_table
   > assert got == want, 'input: ${input}'
     Left value (len: 2): `42`
    Right value (len: 2): `41`
        Message: input: 42%
```

O V mostra a linha, o `assert`, o valor de cada lado e a mensagem. Por isso o `assert a == b`
simples basta: não há necessidade de funções como `assert_equal`.

## Dicas {#tips}

- Mantenha cada teste independente: ele deve passar sozinho e em qualquer ordem.
- Grave arquivos temporários em `os.temp_dir()` e apague-os no fim.
- No CI, o `v test .` sai com código diferente de zero quando algum teste falha.
