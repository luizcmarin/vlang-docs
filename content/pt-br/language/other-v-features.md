+++
title = "Outros recursos do V"
source = "docs.md#other-v-features"
translation_of_hash = "5bf1ca0bafbee5a8"
+++

# Outros recursos do V {#other-v-features}

## Assembly embutido {#inline-assembly}

<!-- ignore because it doesn't pass fmt test (why?) -->

```v ignore
a := 100
b := 20
mut c := 0
asm amd64 {
    mov rax, a
    add rax, b
    mov c, rax
    ; =r (c) as c // saída
    ; r (a) as a // entrada
      r (b) as b
}
println('a: ${a}') // 100
println('b: ${b}') // 20
println('c: ${c}') // 120
```

Blocos estruturados `amd64` e `x86` validam o prefixo `lock`. O prefixo e a instrução precisam
estar na mesma linha do código. Ele pode vir antes de `add`, `adc`, `and`, `btc`, `btr`, `bts`,
`cmpxchg`, `cmpxchg8b`, `cmpxchg16b`, `dec`, `inc`, `neg`, `not`, `or`, `sbb`, `sub`, `xor`, `xadd`
ou `xchg`. Os sufixos de tamanho `b`, `w`, `l` e `q` também são reconhecidos, por exemplo `addq`
e `cmpxchgq`. Sem uma instrução permitida na mesma linha, o parser acusa
`The lock prefix cannot be used on this instruction`. Um `lock:` na mesma linha continua válido
como rótulo; uma quebra de linha dentro de um comentário também separa o prefixo, a instrução
ou os dois-pontos do rótulo.

O backend C traduz blocos `rv64` e `riscv64` ao compilar com `-arch riscv64`.
O assembly RISC-V estruturado mantém a ordem com o destino primeiro e traduz `[base]` e
`[base + displacement]` para operandos de memória do GNU. Registradores de ponto flutuante como
`f1` mantêm o nome; escreva um rótulo numérico para a frente entre aspas, como `'1f'`, para
diferenciá-lo de um registrador.

O backend C também aceita templates de assembly GNU crus. Num bloco `raw`, o V repassa cada string
de template entre aspas duplas sem mudanças, mas continua verificando as listas de saída, entrada
e clobber. Os operandos podem usar a forma nomeada do GNU ou a forma do V,
`constraint (expression) as alias`:

```v ignore
mut value := i32(40)
increment := i32(2)
asm amd64 raw {
    "addl %[increment], %[value]\n\t"
    ; [value] "+r" (value)
    ; [increment] "r" (increment)
    ; cc
}
assert value == 42
```

Os operandos são `i32` porque `addl` é uma instrução de 32 bits: um `int` comum tem 64 bits num
alvo de 64 bits, então o compilador C usaria um registrador de 64 bits, que o assembler GNU recusa
numa instrução com sufixo `l`.

Templates crus são o nível certo para kernels escritos à mão que precisam de recursos do
assembler GNU, como rótulos locais ou modificadores de operando explícitos. Um rótulo feito com
`%=` ganha um sufixo numérico único em cada instrução de assembly embutido, então prefira
nomes como `.Lloop%=` para laços em funções reutilizáveis. Rótulos locais numéricos como
`1:`, com referências `1b` (para trás) e `1f` (para a frente), também são úteis em desvios
curtos. Não use um rótulo com cara de global comum num bloco cru, a não ser que ele seja
exportado de propósito: senão, duas instâncias de uma função podem definir o mesmo símbolo do
assembler. Em blocos crus de x86 e arm64, o compilador avisa sobre um rótulo assim dentro de uma
função, a não ser que seja um rótulo numérico sem aspas, use `%=` ou seja exportado com
`.globl`, `.global` ou `.weak`. Definições de símbolo entre aspas também são verificadas:
`"1":` é um símbolo comum, não um rótulo local numérico.

O alvo C PowerPC de 32 bits (`-arch ppc`) aceita `asm ppc raw`, incluindo operandos nomeados,
clobbers e assembly no escopo do módulo. Use a sintaxe do assembler GNU PowerPC dentro dos
templates; o compilador C precisa suportar o alvo. Assembly PowerPC estruturado, sem `raw`, não é
suportado. Com o backend C, blocos vazios e templates vazios só com o clobber `memory` são
aceitos sem `raw`, mesmo compilando para outro alvo. Os outros backends recusam esses blocos
PowerPC na análise sintática. Por exemplo:

```v ignore
mut ticks := u32(0)
asm volatile ppc raw {
    "mftb %[ticks]"
    ; [ticks] "=r" (ticks)
}
```

Em blocos crus de x86, o compilador também verifica se um sufixo de tamanho como `movl` ou `incq`
combina com a largura do registrador ou do operando nomeado em que ele atua, e acusa erro quando
não combina, como faz o assembler GNU. Use um modificador de operando como `%k[name]` para pegar
uma parte mais estreita de um operando nomeado, ou mude o sufixo.

Para um laço sobre um buffer do V, ligue um ponteiro e uma contagem de blocos a operandos de
registrador de leitura e escrita, avance o ponteiro dentro do template e decremente a contagem até
chegar a zero:

```v ignore
mut ptr := data.data
mut len := u64(data.len)
asm amd64 raw {
    "testq %[len], %[len]\n\t"
    "jz .Ldone%=\n\t"
    ".Lloop%=:\n\t"
    "... load and process one block ...\n\t"
    "addq $16, %[ptr]\n\t"
    "subq $1, %[len]\n\t"
    "jnz .Lloop%=\n\t"
    ".Ldone%=:"
    ; [ptr] "+r" (ptr)
      [len] "+r" (len)
    ;
    ; memory
    ; cc
}
```

Use `memory` quando o assembly lê ou escreve memória que não está descrita por um operando, e
use `cc` quando ele muda ou observa as flags de condição. Templates crus deixam para o compilador
C escolhido os detalhes de `r`, `m` e do endereçamento explícito de memória. Use `r` para
ponteiros quando o template faz aritmética de endereços; use `m` quando o template precisa que o
compilador formate um operando de memória. Mantenha as restrições do ponteiro e do tamanho como
leitura e escrita quando o template as altera.

Kernels SIMD usam os mesmos operandos nomeados. Um ponteiro para array fixo, como `&[16]u8` ou
`&[4]u32`, pode usar a restrição `r` e um deslocamento explícito em bytes; a restrição `m` é
útil quando o compilador deve escolher a forma de memória. Deixe as exigências de alinhamento no
contrato do kernel. Liste todo registrador vetorial que o template sobrescreve, incluindo de `xmm6`
a `xmm15` no Win64: GCC e Clang tratam esses registradores como não voláteis e conseguem
preservá-los quando eles estão listados como clobbers. O MSVC x64 não suporta assembly embutido
GNU, então os testes com GNU cru usam guardas `!msvc`. Instruções como `pclmulqdq` e o `pmull`
do ARM64 são recursos opcionais da CPU; testes que as executam precisam verificar se a máquina
tem o recurso antes de entrar no bloco cru. `asm goto` emite `asm goto` do GNU e só está
disponível com o backend C. A quinta seção, separada por ponto e vírgula, lista os rótulos do
V para os quais o assembly pode desviar. Use o nome do rótulo numa instrução de desvio
estruturada; um template `raw` usa a forma `%l[label]` do GNU. Os destinos não podem entrar nem
sair de um escopo `lock` do V.

```v ignore
asm goto amd64 {
    jne done
    ; ; ; ; done
}
done:
```

Use `intel` para assembly x86 estruturado com o destino primeiro. O V coloca o template gerado
entre `.intel_syntax noprefix` e `.att_syntax prefix` e não reordena os operandos:

```v ignore
mut value := 40
increment := 2
asm amd64 intel {
    add value, increment
    ; +r (value)
    ; r (increment)
    ; cc
}
```

Blocos `intel` estruturados só aceitam restrições `r` (só registrador) nos operandos de entrada
e saída. O V usa o modificador de operando `%V` do GNU x86 para que GCC e Clang coloquem os nomes
dos registradores sem o prefixo `%` da sintaxe AT&T. Restrições que aceitam memória, como `m`,
são recusadas, porque os compiladores ainda podem formatar esses marcadores com endereçamento
AT&T. Num bloco `raw intel`, o template passa sem mudanças, então use os modificadores de
operando explícitos do compilador C escolhido.

`%V` é o único modificador de operando que omite o prefixo `%`, e ele imprime o registrador
nativo do alvo da compilação: 64 bits para código de máquina de 64 bits e 32 bits para código
de 32 bits, inclusive quando `-m32` substitui uma arquitetura explícita. Isso não depende da
arquitetura declarada no bloco de assembly. Em instruções cujos operandos registrador precisam
ter a mesma largura, o V recusa um operando nomeado combinado com um registrador fixo explícito de
largura diferente. Por exemplo, num build de 64 bits, `mov eax, some_value` chegaria ao assembler
como `mov eax, rcx`, então o V o recusa em tempo de compilação. Operandos nomeados ainda podem
usar tipos V mais estreitos em operações que preservam o resultado na largura menor, como um
`add` só de apelidos cujas flags não são observadas depois no bloco. O V recusa operandos mais
estreitos onde o significado da instrução muda com a largura, incluindo deslocamentos,
rotações, multiplicação e divisão implícitas, contagem de bits, teste de bits, inversão de
bytes e as origens do CRC32. Ele também recusa operandos com sinal mais estreitos em `cmp` e
`test`, e aritmética estreita quando uma instrução posterior observa as flags. Operandos
nomeados não podem ser origem de `movsx`, `movsxd` ou `movzx`. Origens endereçadas de `movsx` e
`movzx` também são recusadas, porque o assembly estruturado não tem como especificar a largura
dos dados. Contagens de deslocamento nomeadas não são suportadas, porque a restrição `r` não
consegue escolher `cl`. Endereços efetivos não podem ter três operandos registrador, e
componentes de endereço com sinal precisam ter a largura nativa do alvo. Use um bloco `raw intel`
para escolher a largura dos operandos explicitamente com `%k`, `%w` e modificadores parecidos.

Os modificadores `raw` e `intel` afetam o assembly embutido no estilo GNU emitido pelo backend C. O
MSVC não suporta essa forma de assembly embutido em alvos de 64 bits, e instruções ou
restrições específicas ainda podem depender do compilador C e da arquitetura escolhidos.

Quando o V compila um binário com `-cc msvc`, ele para com erro no primeiro bloco de assembly
embutido que o programa usa. Proteja esse bloco com `$if !msvc`.

## Funções inteiras em assembly {#whole-function-assembly}

Use um arquivo-fonte de assembly externo quando um kernel precisa de prólogo, epílogo, quadro de
pilha ou instruções `call` próprios. Mantenha juntos o arquivo-fonte e o caminho do objeto, e
exponha o ponto de entrada da ABI ao V com uma declaração C:

```v ignore
#flag @VMODROOT/vlib/v/slow_tests/assembly/util/v_sha256_block.o

@[c_extern]
fn C.v_sha256_block(&u32, &u8)
```

Quando o objeto está faltando ou desatualizado, o backend C pode compilar um arquivo `.S`
correspondente ao lado dele; também dá para distribuir um `.o` já pronto. A função em assembly
precisa seguir a ABI C do alvo, incluindo os registradores de argumento, os registradores
preservados pela função chamada, o alinhamento da pilha e o nome dos símbolos. Mantenha
arquivos-fonte ou objetos prontos separados para alvos com ABIs diferentes. Os arquivos `.S` GNU
precisam de um compilador compatível com GNU; quem usa MSVC deve fornecer um `.obj` compatível
com MASM ou proteger a função do V para os outros compiladores.

O exemplo completo
[asm_external_sha256_test.amd64.v](https://github.com/vlang/v/tree/master/vlib/v/slow_tests/assembly/asm_external_sha256_test.amd64.v)
liga, a partir de V puro, um kernel de compressão SHA-256 escrito inteiro em assembly.

Mais exemplos em
[vlib/v/slow_tests/assembly/asm_test.amd64.v](https://github.com/vlang/v/tree/master/vlib/v/slow_tests/assembly/asm_test.amd64.v)

## Recarga de código a quente {#hot-code-reloading}

O jeito recomendado de iterar sobre um programa em execução é o `v watch`, que recompila e roda
de novo o programa sempre que um dos arquivos `.v` dele muda:

```bash
v watch run message.v
```

Em aplicações web com veb, o `v watch` vai além e atualiza o navegador para você. Rode a
aplicação com o define `veb_livereload`:

```bash
v watch -d veb_livereload run .
```

Mudanças de folha de estilo são aplicadas no lugar; edições de página ou template atualizam o
navegador mantendo a posição de rolagem, o foco e o que foi digitado nos formulários. A página
mostra um aviso enquanto a aplicação recompila (para escondê-lo, use
`-d veb_livereload_no_toast`), e ambientes sem server-sent events podem consultar periodicamente
(`-d veb_livereload_polling`, com `-d veb_livereload_poll_ms=500`), com intervalo crescente
enquanto a aplicação reinicia (`-d veb_livereload_retry_max_ms=1000`). Veja o
[README do veb](https://github.com/vlang/v/tree/master/vlib/veb/README.md#quick-start)
para a lista completa de opções.

### Recarga por função com `@[live]` {#per-function-reloading-with-live}

Nota: hoje a recarga com `@[live]` não tem efeito com o compilador padrão (veja
[vlang/v#30198](https://github.com/vlang/v/issues/30198)); use o `v watch`, descrito acima, para
recompilar e reiniciar o programa. Reiniciar o programa também zera o estado dele em execução.
O exemplo e os comandos a seguir descrevem o mecanismo por função.

```v live
module main

import time

@[live]
fn print_message() {
	println('Hello! Modify this message while the program is running.')
}

fn main() {
	for {
		print_message()
		time.sleep(500 * time.millisecond)
	}
}
```

Compile este exemplo com `v -live message.v`.

Você também pode rodá-lo com `v -live run message.v`.
Garanta que o comando use o caminho de um arquivo V, **não** o de uma pasta (como em
`v -live run .`): nesse caso, você precisaria mudar o conteúdo da pasta (adicionar um arquivo
novo, por exemplo), porque mudanças em *message.v* não teriam efeito.

As funções que você quer recarregar precisam ter o atributo `@[live]` antes da definição.

Por enquanto não é possível mudar tipos com o programa rodando.

### Recarga no backend nativo (experimental, macOS ARM64) {#native-backend-reloading-experimental-macos-arm64}

No macOS ARM64, funções `@[live]` também podem ser recarregadas alterando o binário em
execução, em vez de carregar uma biblioteca compartilhada. Compile com `-b arm64`; as chamadas a
funções `@[live]` passam por um ponteiro que o recarregador atualiza com código de máquina
recém-compilado. As verificações de recarga rodam nos laços de `main`; as mudanças são
instaladas antes da próxima iteração. As páginas de código publicadas continuam executáveis,
então ponteiros de função guardados continuam funcionando. Recompilações que falham mantêm a
função antiga e são tentadas de novo na próxima verificação. Cada arquivo com funções
`@[live]` é vigiado pela própria data de modificação, então editar outro arquivo-fonte live
também dispara uma recarga.

```bash
v -b arm64 run native_counter.v
```

Funções isoladas podem ser extraídas como código de máquina cru com `-hot-fn`:

```bash
v -b arm64 -hot-fn next_value -o next_value.bin native_counter.v
```

A extração omite a inicialização do programa e a das variáveis locais de thread. Por enquanto,
só funções `@[live]` independentes são suportadas: funções que precisam de ajuste de
endereços (chamadas, literais string, globais) são recusadas na extração, em vez de gerar em
silêncio código de máquina quebrado. Por isso, `examples/hot_reload/message.v` não funciona
pelo caminho nativo (a função live dele chama outras funções e imprime strings); ele continua
sendo exemplo para o fluxo com biblioteca compartilhada C.

A saída para Linux ARM64 é experimental e suporta a ligação de executáveis com uma toolchain
Linux ARM64, além de objetos relocáveis (`v -b arm64 -os linux -o program.o program.v`). A
recarga live nativa no Linux ainda não é suportada.

Mais exemplos, incluindo uma aplicação gráfica:
[github.com/vlang/v/tree/master/examples/hot_reload](https://github.com/vlang/v/tree/master/examples/hot_reload).

### Sobre manter o estado em funções recarregadas com v -live run {#about-keeping-states-in-hot-reloading-functions-with-v--live-run}
A recarga de código a quente do V depende de marcar com `@[live]` as funções que você quer
recarregar, compilar uma biblioteca compartilhada com essas funções `@[live]` e, depois, fazer o
seu programa V carregar essa biblioteca em tempo de execução.

O V (com a opção -live) inicia uma thread nova que vigia os arquivos-fonte. Quando detecta
mudanças, ela recompila a biblioteca compartilhada e a recarrega em tempo de execução, para que
as novas chamadas às funções @[live] usem a biblioteca recém-carregada.

Todo o estado acumulado é mantido (variáveis locais fora das funções @[live], variáveis no
heap e globais), o que permite ajustar rápido o código das funções recarregadas.

Quando as mudanças são maiores (em estruturas de dados ou em funções que não foram marcadas),
você vai precisar reiniciar a aplicação à mão.

## Scripts de shell multiplataforma em V {#cross-platform-shell-scripts-in-v}

O V pode substituir o Bash na escrita de scripts de deploy, de build etc.

A vantagem de usar V para isso é a simplicidade e a previsibilidade da linguagem, além de ser
multiplataforma. "Scripts V" rodam em sistemas tipo Unix e também no Windows.

Para usar o modo script do V, salve o arquivo-fonte com a extensão `.vsh`. Isso torna globais
todas as funções do módulo `os` (para você poder usar `mkdir()` em vez de `os.mkdir()`, por
exemplo). Métodos de array funcionam sobre os resultados já desembrulhados dessas chamadas, por
exemplo `ls(path)!.filter(it.ends_with('.v'))`.

O V também sabe compilar e rodar arquivos `.vsh` na hora, então não é preciso um passo separado
para compilá-los. E o V só recompila o executável gerado a partir de um `.vsh` *quando ele é
mais antigo que o arquivo .vsh*; ou seja, as execuções depois da primeira são mais rápidas, já
que não é preciso recompilar um script que não mudou.

Um exemplo, `deploy.vsh`:

```v oksyntax
#!/usr/bin/env -S v

// Nota: a linha shebang acima associa o arquivo .vsh ao V em sistemas tipo Unix,
// então ele pode ser rodado só indicando o caminho do .vsh, depois de torná-lo
// executável com `chmod +x deploy.vsh`; ou seja, depois desse chmod, você pode
// rodar o script .vsh só digitando o nome/caminho dele assim: `./deploy.vsh`

// imprime o comando e depois o executa
fn sh(cmd string) {
	println('❯ ${cmd}')
	print(execute_or_exit(cmd).output)
}

// Remove build/ se existir; ignora erros se não existir
rmdir_all('build') or {}

// Cria build/; nunca falha, já que build/ não existe
mkdir('build')!

// Move os arquivos *.v para build/
result := execute('mv *.v build/')
if result.exit_code != 0 {
	println(result.output)
}

sh('ls')

// Parecido com:
// files := ls('.')!
// mut count := 0
// if files.len > 0 {
//     for file in files {
//         if file.ends_with('.v') {
//              mv(file, 'build/') or {
//                  println('err: ${err}')
//                  return
//              }
//         }
//         count++
//     }
// }
// if count == 0 {
//     println('No files')
// }
```

Agora você pode compilar isso como um programa V normal e ter um executável para levar e rodar em
qualquer lugar: `v -skip-running deploy.vsh && ./deploy`

Ou rodá-lo como um script Bash tradicional:
`v run deploy.vsh` (ou simplesmente `v deploy.vsh`)

Em plataformas tipo Unix, o arquivo pode ser rodado direto depois de torná-lo executável com
`chmod +x`: `./deploy.vsh`

## Scripts vsh sem extensão {#vsh-scripts-with-no-extension}

Normalmente o V não aceita scripts vsh sem a extensão própria, mas há um jeito de contornar
essa regra e ter um arquivo com nome e shebang totalmente livres. O recurso existe, mas só é
recomendado para usos específicos, como scripts que vão ficar no PATH, e **não** deve ser usado
em coisas como scripts de build ou de deploy. Para usá-lo, comece o arquivo com
`#!/usr/bin/env -S v -raw-vsh-tmp-prefix tmp`, onde `tmp` é o prefixo do executável gerado. Isso
roda em modo crun: só recompila se o script mudou e guarda o binário como `tmp.<scriptfilename>`.
**Cuidado**: se esse nome de arquivo já existir, o arquivo será sobrescrito. Se você quer
recompilar sempre e não guardar o binário, use `#!/usr/bin/env -S v -raw-vsh-tmp-prefix tmp run`.

Nota: há um pequeno script de shell, `cmd/tools/vrun`, que pode ser útil em sistemas que têm o
programa env (`/usr/bin/env`), mas cujo env não aceita a opção `-S` (como BusyBox e OpenBSD).
Mais detalhes em https://github.com/vlang/v/blob/master/cmd/tools/vrun.

## Posições no código-fonte em código gerado {#source-locations-in-generated-code}

Um compilador que traduz outra linguagem para V pode marcar o código V que gera com diretivas
`#line`, como no C, para que o V informe as posições no código-fonte original.
A linha depois de `#line N "file"` é a linha `N` de `file`, e as linhas seguintes contam a partir
dali, até a próxima diretiva. `#line N` mantém o arquivo atual. A diretiva precisa ficar numa
linha só dela, no nível de cima de um arquivo ou entre as instruções de uma função.

```v
fn main() {
	#line 42 "src/app.zbr"
	x := 6 * 7
	#line 43
	println(x)
}
```

O V então usa essas posições:
- em erros, avisos e notas do compilador. O trecho de código mostrado abaixo de uma mensagem vem
  do arquivo indicado, se o V conseguir lê-lo; senão, é a linha V gerada, numerada como a linha
  do arquivo indicado. As colunas são sempre as da linha V gerada.
- nas posições compiladas para dentro do programa: `assert`s que falham, `dump()`,
  `@FILE`, `@LINE`, `@FILE_LINE`, `@LOCATION` e os panics de builds com `-g`.
- nas diretivas `#line` do código C que o `-g` gera, para que depuradores e backtraces
  nativos mostrem o código-fonte original.
- na contagem de linhas do `-coverage`.

Ao contrário do C, uma diretiva num ramo de `$if` que não é compilado continua valendo para as
linhas depois dela. Um nome de arquivo relativo é relativo ao diretório onde o V roda. `@DIR`,
`@VMODROOT` e `$embed_file()` continuam se referindo ao arquivo `.v` gerado, já que eles
localizam arquivos no disco.
