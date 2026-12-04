+++
title = "Ajuste de desempenho"
source = "docs.md#performance-tuning"
translation_of_hash = "e10df0c9b9e46455"
+++

# Ajuste de desempenho {#performance-tuning}

Quando compilado com `-prod`, o código C gerado pelo V costuma ter bom desempenho. Mas, em
cenários específicos, opções de compilação e atributos adicionais podem otimizar ainda mais o
executável em desempenho, uso de memória ou tamanho.

> [!NOTE]
> Isso é *raramente* necessário e não deve ser usado a menos que você *meça o seu código*
> (profiling) e veja que há benefícios significativos. Citando a documentação do GCC:
> "Programmers are notoriously bad at predicting how their programs actually perform"
> (programadores são notoriamente ruins em prever como os seus programas de fato se saem).

| Ajuste                   | Benefícios               | Desvantagens                                  |
|--------------------------|--------------------------|-----------------------------------------------|
| `@[inline]`              | Desempenho               | Executável maior                              |
| `@[direct_array_access]` | Desempenho               | Riscos de segurança                           |
| `@[packed]`              | Uso de memória           | Possível perda de desempenho                  |
| `@[minify]`              | Desempenho, memória      | Pode quebrar serialização binária/reflexão    |
| `_likely_/_unlikely_`    | Desempenho               | Risco de piorar o desempenho                  |
| `-fast-math`             | Desempenho               | Risco de resultados matemáticos incorretos    |
| `-d no_segfault_handler` | Tempo de compilação, tam.| Perde o rastro (trace) do segfault            |
| `-cflags -march=native`  | Desempenho               | Risco de menor compatibilidade de CPU         |
| `-compress`              | Tamanho                  | Mais difícil de depurar, depende do `upx`     |
| `PGO`                    | Desempenho, tamanho      | Uso mais complexo                             |

## Detalhes de cada ajuste {#tuning-operations-details}

### `@[inline]` {#inline}

Você pode marcar funções com `@[inline]` para que o compilador C tente colocá-las em linha
(inline), o que em alguns casos pode melhorar o desempenho, mas pode aumentar o tamanho do
executável.

**Quando usar**

- Funções chamadas com frequência em laços críticos para o desempenho.

**Quando evitar**

- Funções grandes, porque isso pode inchar o código e acabar piorando o desempenho.
- Funções grandes em expressões `if`: podem prejudicar o cache de instruções.

### `@[direct_array_access]` {#direct_array_access}

Em funções marcadas com `@[direct_array_access]`, o compilador traduz as operações com arrays
diretamente em operações com arrays C, sem verificar os limites. Isso pode economizar muito tempo
numa função que percorre um array, mas ao custo de deixar a função insegura, a não ser que
quem programa verifique os limites.

Gravações de elementos continuam válidas quando o lado direito faz o array crescer.

**Quando usar**

- Em laços apertados que acessam elementos de arrays, onde os limites foram verificados
  manualmente ou você tem certeza de que o índice de acesso é válido.

**Quando evitar**

- Em todo o resto.

### `@[packed]` {#packed}

O atributo `@[packed]` pode ser aplicado a uma estrutura para criar um layout de memória sem
alinhamento, o que diminui o espaço total que a estrutura ocupa na memória. Usar o atributo
`@[packed]` pode prejudicar o desempenho ou até ser proibido em certas arquiteturas de CPU.

**Quando usar**

- Quando o uso de memória importa mais que o desempenho, por exemplo em sistemas embarcados.

**Quando evitar**

- Em arquiteturas de CPU que não suportam acesso desalinhado à memória, ou quando é preciso
  acesso rápido à memória.

### `@[aligned]` {#aligned}

O atributo `@[aligned]` pode ser aplicado a uma estrutura ou union para definir um alinhamento
mínimo (em bytes) para as variáveis desse tipo. Com o atributo `@[aligned]` você só consegue
*aumentar* o alinhamento padrão. Use `@[packed]` se quiser *diminuí-lo*. O alinhamento de
qualquer struct ou union deve ser pelo menos um múltiplo exato do mínimo múltiplo comum dos
alinhamentos de todos os membros da struct ou union. Arrays fixos alocados no heap de structs
alinhadas, inclusive apelidos de arrays fixos, mantêm esse alinhamento. Uma struct local alinhada
também mantém o seu alinhamento quando o compilador a move para o heap, inclusive com o MSVC.

Exemplo:
```v
// Cada u16 do campo `data` abaixo ocupa 2 bytes, e temos 3 deles = 6 bytes.
// A menor potência de 2 maior que 6 é 8; ou seja, com `@[aligned]`, o alinhamento
// da struct U16s inteira será 8:
@[aligned]
struct U16s {
	data [3]u16
}
```
**Quando usar**

- Só se as instâncias dos seus tipos forem usadas em trechos críticos para o desempenho, ou com
  instruções de máquina especializadas que exigem um alinhamento específico para funcionar.

**Quando evitar**

- Em arquiteturas de CPU que não suportam acesso desalinhado à memória. Se você não está
  trabalhando em algoritmos críticos para o desempenho, não precisa disso de verdade, já que o
  alinhamento mínimo adequado depende da CPU e o compilador normalmente já escolhe um bom padrão
  para você.

> [!NOTE]
> Você pode omitir o fator de alinhamento, ou seja, usar só `@[aligned]`. Nesse caso o compilador
> alinha o tipo no maior alinhamento útil para a máquina de destino para a qual você está
> compilando, isto é, o maior alinhamento usado por qualquer tipo de dados nessa máquina. Isso
> muitas vezes deixa as cópias mais eficientes, porque o compilador pode escolher as instruções
> que copiam os maiores blocos de memória ao copiar de ou para variáveis de tipos que você
> alinhou desse jeito.

Veja também
["What Every Programmer Should Know About Memory", de Ulrich Drepper](https://people.freebsd.org/~lstewart/articles/cpumemory.pdf)
(em inglês).

### `@[minify]` {#minify}

O atributo `@[minify]` pode ser colocado numa struct para permitir que o compilador reordene os
campos de modo a diminuir os vãos internos, mantendo o alinhamento. Usar o atributo `@[minify]`
pode causar problemas com serialização binária ou reflexão. Tenha em mente esses possíveis
efeitos colaterais ao usar este atributo.

**Quando usar**

- Quando você quer diminuir o uso de memória e não usa serialização binária nem reflexão.

**Quando evitar**

- Quando usa serialização binária ou reflexão, porque pode causar comportamento inesperado.

### `_likely_/_unlikely_` {#_likely__unlikely_}

São duas dicas para o compilador C, com usos opostos. No backend JS, nenhuma das duas faz nada.

**`_likely_`**

`if _likely_(expressão bool) {` avisa o compilador C de que a expressão booleana passada é muito
provavelmente verdadeira, para que ele gere código assembly com menos chance de erro na previsão
de desvio (branch misprediction).

**Quando usar**

- Quando o ramo do `if` é claramente o mais executado, como o caminho normal de um laço
  apertado, em que a condição quase sempre dá `true`.

**Quando evitar**

- Quando a condição dá `false` com frequência: a previsão errada custa desempenho.

**`_unlikely_`**

`if _unlikely_(expressão bool) {` é parecido com `_likely_(x)`, mas avisa que a expressão
booleana é muito improvável.

**Quando usar**

- Quando o ramo do `if` raramente roda, como o tratamento de erros, limites ou casos
  excepcionais dentro de um trecho crítico para o desempenho.

**Quando evitar**

- Quando o caso "raro" na verdade acontece com frequência: a previsão errada custa desempenho.

### `-fast-math` {#-fast-math}

Esta opção liga otimizações que deixam de lado a obediência estrita ao padrão IEEE de
aritmética de ponto flutuante. Isso pode deixar o código mais rápido, mas pode produzir
resultados matemáticos incorretos ou menos precisos.

O conjunto completo de operações matemáticas afetadas pelo `-fast-math` pode ser visto
[aqui](https://clang.llvm.org/docs/UsersManual.html#cmdoption-ffast-math) (em inglês).

**Quando usar**

- Em aplicações em que o desempenho importa mais que a precisão, como certas tarefas de
  renderização gráfica.

**Quando evitar**

- Em aplicações que exigem precisão matemática rigorosa, como simulações científicas ou
  cálculos
  financeiros.

### `-d no_segfault_handler` {#-d-no_segfault_handler}

Esta opção omite o tratador de segfault, diminuindo o tamanho do executável e talvez o tempo de
compilação. Mas, no caso de uma falha de segmentação, a saída não terá informação de stack
trace, o que dificulta a depuração. Um estouro de pilha (por exemplo, de uma recursão sem fim)
também deixa de ser informado como `V panic: stack overflow`.

No Windows, o V reserva espaço de pilha para o tratamento de exceções na thread principal e nas
threads iniciadas com `spawn`. Um tratador vetorizado só para estouro grava
`V panic: stack overflow` na stderr e encerra o processo com código de saída diferente de zero,
mesmo com `-d no_backtrace`. As outras exceções seguem para os tratadores que já existem. Builds
com os sanitizers Address, Thread, Memory e HWAddress deixam o tratamento de estouro de pilha a
cargo do runtime do sanitizer.

No macOS, os tratadores de sinal instalados antes de o V começar continuam tendo prioridade,
inclusive os tratadores de backtrace do TCC. O V informa estouros de pilha quando o sinal ainda
tem o seu tratamento padrão; compile com `-cc clang` para usar esse relato sem os tratadores
anteriores do TCC.

**Quando usar**

- Em utilitários pequenos e bem testados, em que um stack trace não é essencial para depurar.

**Quando evitar**

- Em aplicações grandes e complexas, em que é preciso uma depuração robusta.

### `-cflags -march=native` {#-cflags--marchnative}

Esta opção manda o compilador C gerar instruções otimizadas para a CPU da máquina atual. Isso
pode melhorar o desempenho, mas gera um executável incompatível com outras CPUs, ou mais antigas.

**Quando usar**

- Quando o software vai rodar só na máquina do build ou num ambiente controlado, com hardware
  idêntico.

**Quando evitar**

- Ao distribuir o software para usuários que podem ter CPUs mais antigas.

### `-compress` {#-compress}

Esta opção executa o `upx` para comprimir o executável gerado, diminuindo o seu tamanho em cerca
de 50%-70%. O executável é descomprimido em tempo de execução, então leva um pouco mais de
tempo para iniciar. Ele também usa mais RAM no começo, já que a versão comprimida do aplicativo
é carregada na memória e depois expandida em outro bloco de memória. Depurar um aplicativo assim
pode ser um pouco mais difícil, se você não levar isso em conta. Alguns antivírus também usam
heurísticas que disparam com mais frequência para aplicativos comprimidos.

**Quando usar**

- Em ambientes realmente pequenos, em que o tamanho do executável no sistema de arquivos, ou na
  hora de implantar, importa (contêineres docker, discos de recuperação etc.).

**Quando evitar**

- Quando você precisa depurar o aplicativo
- Quando o tempo de inicialização do aplicativo é extremamente importante (em que 1-2 ms podem
  fazer diferença para você)
- Quando você não pode alocar mais memória durante a inicialização do aplicativo
- Quando você distribui um aplicativo para usuários com antivírus que pode identificá-lo
  erradamente como malicioso, só porque ele descomprime o seu código em tempo de execução.

### PGO (otimização guiada por profile) {#pgo-profile-guided-optimization}

O PGO (Profile-Guided Optimization) permite que o compilador otimize o código com base no
comportamento dele em execuções de amostra. Isso pode melhorar o desempenho e diminuir o tamanho
do executável gerado, mas deixa o processo de build mais complexo.

**Quando usar**

- Em aplicações críticas para o desempenho, em que a complexidade extra no build se justifica.

**Quando evitar**

- Em projetos pequenos, de vida curta ou que mudam rápido, em que a complexidade extra no build
  não se justifica.

**PGO com o Clang**

Este é um exemplo de script bash que você pode usar para otimizar o seu programa V de linha de
comando sem interação do usuário. Na maioria dos casos, você vai precisar adaptar o script para
o seu programa.

```bash
#!/usr/bin/env bash

# Pega o caminho completo do diretório atual
CUR_DIR=$(pwd)

# Remove os dados de PGO existentes
rm -f *.profraw
rm -f default.profdata

# Build inicial com instrumentação de PGO
v -cc clang -prod -cflags -fprofile-generate -o pgo_gen .

# Executa 10 vezes o executável instrumentado
for i in {1..10}; do
    ./pgo_gen
done

# Junta os dados coletados
llvm-profdata merge -o default.profdata *.profraw

# Compila a versão otimizada usando os dados de PGO
v -cc clang -prod -cflags "-fprofile-use=${CUR_DIR}/default.profdata" -o optimized_program .

# Remove os dados de PGO e o executável instrumentado
rm *.profraw
rm pgo_gen
```
