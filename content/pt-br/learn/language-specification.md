+++
title = "Especificação da linguagem"
source = "docs.md#language-specification"
translation_of_hash = "516924a0f0e38e6e"
+++

# Especificação da linguagem {#language-specification}

O V ainda não tem um documento formal e separado de especificação da linguagem, como a
especificação do Go.

Até o V 1.0, a referência da linguagem é definida por:
* Este documento (`doc/docs.md`), para sintaxe e semântica.
* A implementação do compilador, em `vlib/v/`.
* Os testes executáveis da linguagem, em `vlib/v/tests/`, `vlib/v/parser/tests/`,
  `vlib/v/checker/tests/` e `vlib/v/slow_tests/inout/`.

Quando a documentação e a implementação divergem, valem o comportamento do compilador e os
testes.
