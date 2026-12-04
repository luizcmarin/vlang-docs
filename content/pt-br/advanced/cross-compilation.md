+++
title = "Compilação cruzada"
source = "docs.md#cross-compilation"
translation_of_hash = "9938a21929adce81"
+++

# Compilação cruzada {#cross-compilation}

A compilação cruzada (gerar o executável de outro sistema) é suportada para Windows, Linux e
FreeBSD.

Para fazer a compilação cruzada do seu projeto, basta rodar:

```shell
v -os windows .
```

ou

```shell
v -os linux .
```

ou

```shell
v -os freebsd .
```

No macOS, `-os linux` com o compilador C padrão ou com o Clang usa o sysroot Linux amd64
incluído. O V liga automaticamente `$if cross_compile ?` para esse toolchain, para que módulos
como o `db.pg` escolham os cabeçalhos Linux e o código de compatibilidade incluídos.

> [!NOTE]
> Fazer a compilação cruzada de um executável Windows numa máquina Linux ou macOS exige
> instalar antes o compilador GNU C para MinGW-w64 (com destino Win64). Sem `-arch` e `-cc`,
> `-os windows` gera um executável amd64 com o `x86_64-w64-mingw32-gcc`, também numa máquina
> arm64.

Em distribuições baseadas em Ubuntu/Debian:

```shell
sudo apt install gcc-mingw-w64-x86-64
```

Em distribuições baseadas em Arch:

```shell
sudo pacman -S mingw-w64-gcc
```

No macOS, com Homebrew:

```shell
brew install mingw-w64
```

(No momento, não é possível fazer compilação cruzada para macOS.)

Se você não tem nenhuma dependência C, isso é tudo que precisa fazer. Funciona até ao compilar
aplicativos GUI que usam o módulo `ui` ou aplicativos gráficos que usam o `gg`.

Se precisar de um compilador cruzado específico, passe `-cc <compilador>` num build, ou defina
`VCROSS_COMPILER_NAME` no seu ambiente. Exemplo:

```shell
v -os linux -cc cosmocc .
```

Você vai precisar instalar o Clang e o ligador LLD e baixar um arquivo zip com bibliotecas e
arquivos de cabeçalho para Windows e Linux. O V mostra o link.

## Saída C portável (`-os cross`) {#portable-c-output--os-cross}

`-os cross` não é uma plataforma. Ele pede C *portável*, isto é, C que não está preso a um
sistema operacional, arquitetura ou compilador C, para que um único arquivo gerado possa ser
compilado em qualquer um deles. É assim que se produz o snapshot de bootstrap do próprio V,
`vc/v.c`, e ele só faz sentido com `-o arquivo.c`:

```shell
v -os cross -o /tmp/v.c cmd/v
cc -o v_from_c /tmp/v.c -lm -lpthread
```

A opção `-cross` pede a mesma saída, mas como um modificador que se combina com um destino
explícito; é assim que se produz o snapshot de bootstrap do Windows:

```shell
v -cross -os windows -cc msvc -o /tmp/v_win.c cmd/v
```

As duas formas também ligam as definições personalizadas `cross` e `no_backtrace`, para que as
proteções `$if cross ?` da biblioteca padrão escolham o caminho portável em vez de uma chamada
de sistema da plataforma.

Nesse modo, o V não decide um `$if` que depende do destino ao gerar o código. Ele mantém todos
os ramos e escreve a condição como uma proteção do pré-processador C, deixando a escolha para
o compilador C que for compilar o arquivo:

```v okfmt
$if linux {
	linux_only()
} $else {
	everywhere_else()
}
```

vira

```c
#if (defined(__linux__) && !defined(__ANDROID__))
linux_only();
#else
everywhere_else();
#endif
```

Condições que não dependem do destino (`$if prealloc`, `$if debug`, valores de `-d`) continuam
sendo resolvidas ao gerar o código, exatamente como num build comum.
`#include`s escritos dentro de um `$if`, ou com prefixo de destino como
`#include linux <sys/timerfd.h>`, são protegidos do mesmo jeito, e cabeçalhos ou código C que
acompanham o seu código são embutidos na saída, em vez de referenciados por um caminho que não
vai existir na máquina que compilar o arquivo.

O que *não* é portável e, por isso, é decidido ao gerar o código, para a máquina onde o V
roda:

* Um `$if` usado como *expressão*. Os seus ramos podem ter tipos diferentes (por exemplo,
  `closure_thunk` em `vlib/builtin/closure` é um array fixo de tamanho diferente em cada
  arquitetura), e nenhuma proteção em volta de uma expressão consegue expressar isso. Quando um
  valor desses precisa seguir o destino, escolha-o com `$if`s de instrução numa função usada
  sob `$if cross ?`, como a `vlib/builtin` faz com `min_int`, `max_int` e os thunks de closure.
* Um `$if` no escopo do arquivo contendo *declarações*. Uma função, tipo, constante ou
  variável
  global não pode ser envolvida em `#if` pelo backend; então só o ramo da máquina atual é
  gerado. Já as diretivas (`#include`, `#flag`) escritas no escopo do arquivo *são* mantidas de
  todos os ramos e protegidas, e é isso que torna os cabeçalhos portáveis.
* [Arquivos específicos de ambiente](../language/conditional-compilation.md#environment-specific-files).
  Um módulo dividido em `x_linux.c.v` e `x_darwin.c.v` contribui só com a variante da máquina
  que gera o código; por isso, gere o C portável na plataforma cujas variantes são as
  portáveis.
* Os limites dos literais. Eles são verificados para o destino que gera o código; então um
  literal `int` que só cabe em 64 bits é aceito, e truncado quando a saída for compilada para um
  destino de 32 bits. Use `i64` para esses valores.

A própria largura dos ponteiros fica a cargo do compilador C. O `int` do V é escrito como
`__v_int`, um typedef de `i64` ou `i32` que a saída define a partir do destino do compilador, e
os callbacks de map para chaves `int` e ponteiro e o tamanho padrão da pilha das threads também
seguem essa largura.

O snapshot do próprio compilador (`v -cross cmd/v`, que é o `vc/v.c`) escreve ele mesmo as
declarações da libc de que precisa, com os layouts dos destinos de 64 bits. Nos destinos de 32
bits as bibliotecas C discordam desses layouts (glibc e musl diferem em `time_t`, `off_t` e
`struct stat`); por isso o snapshot também traz uma variante que inclui os cabeçalhos do
sistema. O compilador C a escolhe nos destinos de 32 bits; compile com
`-D__V_HEADERLESS_LIBC=0` para usá-la também num de 64 bits.
