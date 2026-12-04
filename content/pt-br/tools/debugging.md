+++
title = "Depuração"
source = "docs.md#debugging"
translation_of_hash = "e9c37a5936c74b93"
+++

# Depuração {#debugging}

## Executáveis do backend C (padrão) {#c-backend-binaries-default}

Para depurar problemas no executável gerado (opção: `-b c`), você pode passar estas opções:

- `-g` - gera um executável menos otimizado e com mais informação de depuração.
  O C gerado usa diretivas `#line`, para que depuradores e stack traces de `panic` apontem
  para as posições nos arquivos .v originais. Em geral é melhor passar -g, a não ser que
  você esteja escrevendo código de baixo nível; nesse caso, use a próxima opção, `-cg`.
- `-cg` - gera um executável menos otimizado e com mais informação de depuração.
  Neste caso o executável usa os números de linha do código C. Ela costuma ser usada junto
  com `-keepc`, para você poder inspecionar o programa C gerado em caso de `panic`, ou para
  que o seu depurador (`gdb`, `lldb` etc.) possa mostrar o código C gerado. O backend C
  mantém o diretório `.<executável>.v3cc.*` de cada build ao lado do executável, para que os
  caminhos de código-fonte na informação de depuração continuem disponíveis. Você pode
  apagar esse diretório depois de depurar.
- `-showcc` - imprime o comando C usado para compilar o programa.
- `-show-c-output` - imprime a saída que o seu compilador C produziu
  ao compilar o seu programa.
- `-keepc` - não apaga o arquivo de código C gerado depois de uma compilação bem-sucedida.
  Também continua usando o mesmo caminho de arquivo, o que o torna mais estável
  e mais fácil de manter aberto num editor/IDE.

Os builds de teste (`v test` e `v arquivo_test.v`) descartam o C gerado depois da compilação,
mesmo com um backend explícito como `-b c`. Use `-keepc` ou `-o arquivo.c` para mantê-lo;
o `-cg` também mantém o seu diretório de build, para depurar o código C.

No macOS, os builds de depuração mantêm o seu pacote `.dSYM` ao lado do executável final.

Para a melhor experiência de depuração, se você está escrevendo um wrapper de baixo nível
para uma biblioteca C existente, pode passar várias dessas opções ao mesmo tempo:
`v -keepc -cg -showcc seuprograma.v`, e então é só rodar o seu depurador (gdb/lldb) ou IDE no
executável gerado, `seuprograma`.

Se você só quer inspecionar o código C gerado,
sem compilar mais nada, também pode usar a opção `-o` (por exemplo, `-o arquivo.c`).
Isso faz o V produzir o `arquivo.c` e parar.

Se você quer ver o código C gerado de *uma única* função C,
por exemplo `main`, pode usar: `-printfn main -o arquivo.c`.

Para depurar o próprio executável do V, você precisa compilá-lo do código-fonte com
`./v -g -o v cmd/v`.

Você pode depurar testes com, por exemplo, `v -g -keepc prog_test.v`. A opção `-keepc` é
necessária para que o executável não seja apagado depois de criado e executado.

Para ver a lista detalhada de todas as opções que o V aceita,
use `v help`, `v help build` e `v help build-c`.

**Depuração pela linha de comando**

1. compile o seu executável com informação de depuração: `v -g hello.v`
2. depure com [lldb](https://lldb.llvm.org) ou [GDB](https://www.gnu.org/software/gdb/),
   por exemplo `lldb hello`

[Resolvendo problemas (depurando) executáveis criados com V no GDB](https://github.com/vlang/v/wiki/Troubleshooting-(debugging)-executables-created-with-V-in-GDB)
(em inglês)

**Configuração de depuração visual:**

* [CodeLite](codelite.md)
* [Visual Studio Code](vscode.md)

## Panics e stack traces {#panics-and-stack-traces}

Um `panic` imprime a sua mensagem, o arquivo .v e a linha da chamada a `panic()` e um stack
trace (pilha de chamadas) das funções que levaram até ele, da mais interna para fora:

```text
V panic: boom 3
     at: p.v:3 in main.inner()
 v hash: afbcf1d
    pid: 0x2d72
    tid: 0x2d72

inner()
middle()
main()
(build with `-g` to see the .v line of every frame)
```

Sem `-g`, o executável não tem informação de linhas, então só a chamada a `panic()` tem linha
.v. Os executáveis `-prod` também a deixam de fora, para não conterem caminhos de
código-fonte. Compile com `-g` para ver a linha .v de cada quadro da pilha, como no Go:

```text
inner()
	/home/user/p.v:3
middle()
	/home/user/p.v:9
main()
	/home/user/p.v:15
```

No macOS as linhas vêm do `atos`, que não lê a informação de depuração do TinyCC; por isso,
lá use `-cc clang -g`. No Linux elas vêm do `addr2line`. Os panics que o próprio runtime
dispara, como um índice de array fora do intervalo, mostram a linha .v do seu código apenas
nesse stack trace.

## Executáveis dos backends nativos {#native-backend-binaries}

Por padrão, o `v self` compila o compilador só com o backend C. Escolher outro backend, como
em `v -b arm64 arquivo.v`, compila e executa automaticamente um compilador completo no cache
de ferramentas. Os pedidos seguintes o reaproveitam até o compilador ou as dependências de
código dele mudarem. Com `VTOOLS_NO_CACHE=1`, um compilador completo temporário é compilado a
cada pedido. Para incluir backends opcionais no próprio `v`, use
`v -compile-backend arm64 self` ou `v -all-backends self`.

Use `v -native arquivo.v` ou `v -b native arquivo.v` para escolher o backend nativo da arquitetura
de destino. Sem `-arch`, o destino é a arquitetura da máquina do compilador. Passe `-arch amd64`
para escolher `-b amd64` (`-b x64`), ou `-arch arm64` para escolher `-b arm64`. A opção de
arquitetura pode vir antes ou depois da opção do backend nativo. A escolha explícita do backend
continua disponível, com os mesmos requisitos de plataforma: macOS ARM64, Linux AMD64 e Linux
ARM64 geram executáveis. Por exemplo, `v -b native -arch arm64 hello_world.v` no Linux gera um
executável ELF ARM64. A ligação cruzada usa o `aarch64-linux-gnu-gcc` ou o
`aarch64-linux-musl-gcc`, quando disponíveis; use `-cc` para escolher outro toolchain Linux ARM64,
com os seus arquivos de inicialização e a sua libc. A ligação no Linux ARM64 respeita as
bibliotecas e os objetos declarados nas diretivas `#flag` do código. As `CFLAGS` do ambiente são
aplicadas antes das opções `-cflags` explícitas. O lançador compila um compilador opcional para
a máquina atual antes de compilar o destino. Ele aplica as `CFLAGS` e `LDFLAGS` do destino ao
compilar e ligar o destino. As funções V exportadas e as suas dependências continuam
disponíveis para o código C ligado. A saída como objeto (`-o hello_world.o`) funciona sem um
ligador do destino, inclusive a partir de uma máquina AMD64. Para um objeto ELF Linux AMD64, use
`v -b amd64 -o hello_world.o hello_world.v`.

Os backends nativos ainda não ligam um coletor de lixo, então sempre compilam como se `-gc none`
tivesse sido passado. No AMD64, `-prod` ativa a otimização SSA, a alocação de registradores
escalares e auxiliares C otimizados. Módulos AMD64 muito grandes podem pular a passada SSA global,
para limitar a memória do compilador. O backend ARM64 mantém o seu comportamento de otimização
atual. A ligação de executáveis ARM64 é silenciosa por padrão; use `-stats` para mostrar o
tempo de cada etapa do compilador. Os builds ARM64 recusam arquivos de código nativo incluídos
com `#include`, `#insert`, `#preinclude` ou `#postinclude`, porque o ligador dele ainda não
consegue ligar esse código. Para eles, use o backend C. O ARM64 resolve um conjunto fixo de
constantes C da plataforma. Outras constantes C dão erro; use o backend C quando um cabeçalho
define uma constante que o backend nativo não suporta. O conjunto suportado inclui as constantes
de ordem de memória e de compatibilidade com pthread usadas pelo runtime de sincronização do V.
O backend AMD64 é experimental. Chamadas sem implementação nativa fazem a compilação ou a
ligação falhar, em vez de gerar implementações de mentira. Ele exige uma máquina Linux AMD64.
Passar ou retornar structs e arrays C por valor ainda não é suportado e gera um diagnóstico;
passe ponteiros para os agregados C.

O backend AMD64 gera código objeto ELF e usa o toolchain C da máquina para ligar um executável
Linux. `-b x64`, `-b x86_64` e `-b x86-64` continuam sendo apelidos de `-b amd64`. Para compilar e
executar o hello world no Linux AMD64:

```sh
v -b amd64 -o hello_world examples/hello_world.v
./hello_world
```

Valores de função C armazenados aceitam argumentos inteiros e ponteiros, com retorno inteiro
de 64 bits, ponteiro ou void. Pegar o endereço de uma função C variádica, de uma com
argumentos ou retorno de ponto flutuante, ou de uma que retorna um inteiro mais estreito gera
um diagnóstico. Chamadas C diretas mantêm a sua convenção de chamada escalar.
Callbacks C passados para funções C, ou retornados por elas, aceitam argumentos inteiros de
64 bits e ponteiros, e retorno inteiro de 64 bits, ponteiro ou void. Convenções de callback
não suportadas, incluindo assinaturas com ponto flutuante, inteiros estreitos, agregados e
variádicas, geram um diagnóstico.

Os inteiros nativos de 128 bits aceitam hoje alargamento de inteiros, cópia, `&`, `|`, `^` bit a
bit, adição, subtração, comparações e deslocamentos com quantidade constante de 0 a 127. O
alargamento de escalares com sinal estende o sinal tanto para `i128` quanto para `u128`; o
alargamento de escalares sem sinal preenche com zeros. O `i128 >>` com sinal preserva o sinal;
`u128 >>` e `>>>` preenchem com zeros. Multiplicação, divisão, resto, negação e complemento
unários, deslocamentos por variável, atribuições compostas, incremento/decremento, conversões
de estreitamento e conversões de ou para ponto flutuante não são suportados e geram um
diagnóstico. Iterar por um intervalo com valores de 128 bits também não é suportado. Índices
de arrays e strings e limites de slices devem usar inteiros escalares. Os literais inteiros devem
caber numa única parte (limb) de 64 bits; monte valores maiores com deslocamentos e operações
bit a bit. Para o conjunto completo de operações de 128 bits, use o backend C.

Hoje não há suporte a depuração para executáveis criados pelos backends nativos.

## Backend JavaScript {#javascript-backend}

Para depurar a saída JavaScript gerada, você pode ativar os source maps:
`v -b js -sourcemap hello.v -o hello.js`

Para ver todas as opções suportadas, consulte a ajuda mais recente:
`v help build-js`
