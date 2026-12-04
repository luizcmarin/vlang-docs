+++
title = "Apêndice II: Operadores"
source = "docs.md#appendix-ii-operators"
translation_of_hash = "a7584fb4c9150cd6"
+++

# Apêndice II: Operadores {#appendix-ii-operators}

Esta lista cobre só os operadores dos [tipos primitivos](v-types.md#primitive-types).

Valores booleanos, inclusive aliases de `bool` sem um operador `<` sobrecarregado, não podem ser
ordenados com `<`, `>`, `<=` ou `>=`. Hoje o checker não aplica essa restrição em comparações
entre operandos genéricos especializados para `bool` ou para os aliases dele.

```v ignore
+    soma                   inteiros, floats, strings
-    diferença              inteiros, floats
*    produto                inteiros, floats
**   potência               inteiros, floats
/    quociente              inteiros, floats
%    resto                  inteiros

~    NOT bit a bit          inteiros
&    AND bit a bit          inteiros
|    OR bit a bit           inteiros
^    XOR bit a bit          inteiros

!    NOT lógico             bools
&&   AND lógico             bools
||   OR lógico              bools
!=   XOR lógico             bools

<<   desloca à esquerda     inteiro << inteiro sem sinal
>>   desloca à direita      inteiro >> inteiro sem sinal
>>>  desloca à direita      inteiro >> inteiro sem sinal
     sem sinal


Precedência   Operador
    6            **
    5            *  /  %  <<  >> >>> &
    4            +  -  |  ^
    3            ==  !=  <  <=  >  >=
    2            &&
    1            ||


Operadores de atribuição
+=   -=   *=   /=   %=
&=   |=   ^=
>>=  <<=  >>>=
&&= ||=
```

Nota: no V, `assert -10 % 7 == -3` passa. Em programação, o sinal do resto depende dos sinais
do divisor e do dividendo. Para aritmética modular no estilo de calendário, use divisão
arredondada para baixo: `math.divide_floored(-10, 7)` dá quociente `-2` e resto `4`, e
`math.modulo_floored(-10, 7) == 4`. Para floats, use `math.floor_div` com `math.floor_mod`.
Novos operadores `//` e `%%` chegaram a ser considerados, mas `//` entraria em conflito com os
comentários de linha, então essas funções da biblioteca são o caminho oficial.
