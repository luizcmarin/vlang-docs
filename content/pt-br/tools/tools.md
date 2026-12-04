+++
title = "Ferramentas"
source = "docs.md#tools"
translation_of_hash = "b7d743fdc42a25c3"
+++

# Ferramentas {#tools}

## v fmt {#v-fmt}

Você não precisa se preocupar em formatar o código nem em definir regras de estilo.
O `v fmt` cuida disso:

```shell
v fmt file.v
```

Recomenda-se configurar o editor para rodar `v fmt -w` a cada vez que você salva.
Rodar o vfmt costuma ser bem barato (leva menos de 30 ms).

Rode sempre `v fmt -w arquivo.v` antes de enviar (push) o seu código.

O formatador confere a sintaxe sem exigir que o código passe nas verificações semânticas.
Por exemplo, ele preserva as capturas das closures e a mutabilidade das variáveis de laço
enquanto você edita um código ainda incompleto.

Campos vizinhos de uma struct alinham os seus atributos na mesma linha, inclusive campos com
valor padrão. Quando há campos `volatile` misturados com campos comuns, a largura do prefixo
`volatile ` entra na conta. O alinhamento leva em conta o tipo, o separador ` = ` e o valor
padrão:

```v
struct SearchOptions {
	quiet bool      @[long: quiet; short: q]
	thold f64 = 0.9 @[long: thold; short: t]
	query string    @[tail]
}
```

Campos escritos numa linha só, com ponto e vírgula, mantêm o alinhamento dos atributos depois da
formatação. Um valor padrão com atributos que ocupa várias linhas separa os grupos de
alinhamento de atributos em volta dele. Comentários entre um valor padrão e os seus atributos
ficam com esse campo, depois dos atributos. Comentários na linha adiados se alinham com os
comentários de fim de linha dos campos vizinhos já na primeira passada. Os campos que vêm depois
de um valor padrão com atributos de várias linhas começam um novo grupo de alinhamento de
comentários de fim de linha. Comentários dentro de uma expressão de valor padrão ficam dentro
dessa expressão.

Opções de backend antes de `fmt`, como em `v -b arm64 fmt arquivo.v`, ou em `VFLAGS`, são
respeitadas. Os backends `arm64` e `eval` usam as mesmas regras de formatação do `c`.

Uma função, laço, ramo de `if` ou ramo de `match` cujo corpo é uma única instrução
continua numa linha só quando você o escreve assim e ele cabe em 100 colunas:

```v
struct Point {
	x int
	y int
}

fn (p Point) sum() int { return p.x + p.y }

fn first_positive(a []int) int {
	for x in a { if x > 0 { return x } }
	return 0
}
```

Um comentário depois da chave de fechamento de um ramo compacto de `match` fica com esse ramo,
inclusive no ramo final `else`.

Durante a transição do formatador, `v fmt -verify` e `v fmt -c` aceitam arquivos que batem
tanto com a saída atual quanto com a saída antiga do vfmt. `v fmt -w` usa a formatação atual,
então pode reescrever um arquivo que qualquer um dos dois modos de verificação aceitou.

### Desligando a formatação num trecho {#disabling-the-formatting-locally}

Para desligar a formatação num bloco de código, envolva-o com os comentários `// vfmt off` e
`// vfmt on`.

Essas diretivas mantêm a sua ordem no código em relação aos atributos dos campos de struct.
Grupos de atributos que atravessam o limite de uma diretiva mantêm o texto original do campo
afetado. Isso vale também para o primeiro campo de uma struct. Membros de tempo de compilação
também servem de limite para os atributos dos campos seguintes. Comentários de linha do
cabeçalho ficam em linhas separadas do texto preservado do corpo. Finais de linha CRLF nos
prefixos de campo preservados são normalizados para LF. Uma região de diretiva já fechada antes
de um atributo deixa o campo ativo sujeito à formatação.

```bash
// Not affected by fmt
// vfmt off

... your code here ...

// vfmt on

// Affected by fmt
... your code here ...
```

## Hook de pre-commit do Git {#git-pre-commit-hook}

`v git-fmt-hook install`, rodado dentro de um repositório Git, instala um hook de pre-commit
que roda `v fmt -w` nos arquivos V preparados (staged) antes de cada commit, para que código
sem formatação nunca chegue ao repositório remoto:

```shell
cd my-project
v git-fmt-hook install
```

`v git-fmt-hook status` informa se o hook está instalado e atualizado, e
`v git-fmt-hook remove` o remove. Passe `--no-verify` ao `git commit` para pular o hook num
commit. Defina `git config --bool --add hooks.stopCommitOfNonVfmtedVFiles true` para que o hook
recuse arquivos sem formatação, em vez de formatá-los.

No Windows o hook roda no Git Bash, MSYS2 ou Cygwin, que encontram o `v` pelo `env`. Isso só
funciona se o `v` estiver visível ali: depois do `v symlink`, um symlink nativo atende a todos os
shells e, onde só dá para criar o `v.bat` alternativo, um pequeno script de shell POSIX (shim) é
instalado ao lado dele com o mesmo objetivo. O shim preserva os argumentos e trata literalmente
espaços, cifrões, crases e apóstrofos no caminho do compilador. Se o hook falhar com
`env: 'v': No such file or directory`, rode `v symlink` de novo com um V atual e reinicie o shell.

## v mcp {#v-mcp}

O `v mcp` roda um servidor [Model Context Protocol](https://modelcontextprotocol.io) que dá a
um agente de programação a visão que o próprio compilador V tem de um projeto: o que o código
declara, o que não compila, a que um símbolo se refere e as skills incluídas que descrevem a
linguagem.

```shell
v mcp serve                     # por stdio, que é como um cliente MCP o inicia
v mcp serve --http 127.0.0.1:0  # por Streamable HTTP
v mcp serve --root DIR          # resolve caminhos relativos a partir de DIR
v mcp serve --read-only         # não registra nenhuma ferramenta que grave arquivo
v mcp tools                     # lista as ferramentas e o que cada uma responde
```

O servidor não é um índice separado. Ele chama o parser, o checker e o formatador do V no
próprio processo, então responde corretamente sobre código que ainda não compila. Só as
ferramentas que de fato compilam ou executam algo iniciam o compilador.

As ferramentas se dividem em grupos:

- Projeto: `v_project_info`, `v_modules`, `v_files`.
- Código: `v_ast`, `v_symbols`, `v_symbol_at`, `v_references`, `v_stdlib_doc`.
- Verificação: `v_check`, `v_test_run`, `v_doctor`, `v_veb_routes`, `v_skills`.
- Execução: `v_run`, `v_eval`.
- Edição: `v_edit_replace`, `v_rename_symbol`, `v_format`.

Por padrão, as ferramentas de edição informam um plano em vez de gravar: `v_rename_symbol` e
`v_format` só simulam, a menos que se peça o contrário, e `v_edit_replace` exige que quem chama
devolva o texto que espera encontrar, para recusar gravar por cima de uma mudança feita ao
mesmo tempo. Com `--read-only`, elas nem são registradas.

A renomeação de símbolos inclui as chaves nomeadas na inicialização de structs e preserva o
prefixo `@` nas chamadas de método escapadas. A formatação recusa código com erros de parser e
preserva o arquivo original.

Para usá-lo num cliente MCP, aponte o cliente para o comando:

```json
{
  "mcpServers": {
    "v": { "command": "v", "args": ["mcp", "serve"] }
  }
}
```

O servidor também publica as suas instruções para o modelo, que descrevem a ordem em que as
ferramentas devem ser chamadas. Imprima-as com `v mcp serve --instructions`.

## v skills {#v-skills}

O `v skills` instala as skills para agentes que vêm com o compilador. Uma skill é um diretório
com um ponto de entrada `SKILL.md`, a estrutura que os agentes de programação já leem.

```shell
v skills list                    # o catálogo incluído e a situação de cada skill
v skills add v-mcp               # instala em .agents/skills/ deste projeto
v skills add v-mcp --global      # instala em ~/.agents/skills deste usuário
v skills remove v-mcp            # desinstala
v skills path v-mcp              # onde uma skill está instalada
v skills update                  # atualiza instalações não alteradas a partir de pacotes novos
```

Uma instalação no projeto entra no commit e é compartilhada com a equipe; uma instalação
`--global` vale para todos os projetos da máquina. Instalar uma skill que já está lá é pulado,
não sobrescrito, para que uma edição local sobreviva; `--force` restaura a cópia incluída.
`v skills list` marca como `stale` as instalações não alteradas vindas de pacotes antigos, e
como `edited or unrecorded` as editadas localmente ou sem registro. Cada situação mostra o
comando de atualização para aquele escopo; instalações globais precisam de
`v skills update --global`. Um arquivo instalado que foi apagado também conta como edição local.

O `v skills update` usa o resumo (digest) registrado na instalação para atualizar as skills não
alteradas a partir de pacotes mais novos. Instalações editadas localmente ou sem registro ficam
de fora, a não ser que se passe `--force`; arquivos ilegíveis são tratados como desconhecidos e
também ficam de fora. Use `--dry-run` para ver as atualizações antes. O arquivo de procedência
`origin.json` deve ser um arquivo comum: a instalação recusa symlinks e outros tipos de arquivo
antes de substituir o conteúdo da skill. `v.skills.content_digest` retorna um erro se algum
arquivo pedido não puder ser lido.

A instalação prepara todos os arquivos incluídos num diretório vizinho antes de substituir uma
skill existente. Uma falha na preparação preserva a cópia instalada; uma tentativa de
substituição que falha restaura o diretório anterior. Arquivos já existentes no destino da
skill são recusados, inclusive com `--force`.

A API `v.skills.refresh_candidates` retorna listas separadas das atualizações seguras e das
instalações que ficaram de fora por mudanças locais ou falta de procedência. A API
`out_of_date` só compara o conteúdo e não distingue esses casos.

Os nomes de skills só podem ter letras minúsculas, dígitos e hifens simples, e devem bater com
o nome incluído. A instalação fica restrita a um filho direto do diretório de skills, inclusive
com `--force`; os caminhos de arquivos incluídos não podem sair daquela skill e devem apontar
para arquivos comuns. O script de verificação `v-workflow` sai com status diferente de zero
quando alguma verificação de compilação, formatação ou vet falha. O executor `v-testing`
incluído usa o relator filho normal, preservando as outras opções de `VFLAGS`, e trata uma
seleção de testes vazia como falha.

As skills são lidas da árvore de código-fonte em tempo de execução, e não embutidas no
executável; assim, uma skill pode ser revisada e comparada (diff) no repositório, e acrescentar
uma não exige recompilar.

## v clean {#v-clean}

Um build do V grava o executável ao lado do código de onde foi compilado, com o nome dele. Isso
é prático para `v run arquivo.v` e incômodo num projeto que você vem compilando no lugar,
porque os executáveis vão se acumulando ao lado do código e nada mais nas ferramentas os
acompanha.

O `v clean` remove os executáveis que um build padrão produziria para os caminhos que você
informar:

```shell
v clean                 # o diretório atual
v clean ./cmd/mytool    # uma pasta de projeto
v clean hello.v         # um arquivo de código
```

Para um diretório, o executável tem o nome do diretório; para um arquivo `.v`, o nome do
arquivo, exatamente como faz o compilador. Então `v clean .` depois de um build `v .` remove o
executável que esse build deixou:

```shell
$ v clean .
removed `/home/me/mytool/mytool`
```

Todo o resto do diretório fica intacto. O `v clean` remove só o nome que o próprio compilador
teria gravado e nada mais; um executável perdido ou um arquivo de código sobrevivem a ele.

Use `-n` para ver antes o que ele faria, e `-x` para que ele imprima cada remoção como um
comando:

```shell
$ v clean -n .
rm /home/me/mytool/mytool
```

Um caminho cujo nome de executável não dá para deduzir com certeza é recusado, em vez de
adivinhado, e o comando sai com 1. Isso importa porque este comando apaga arquivos.

O `v clean` não mexe no cache de build. Isso é o `v wipe-cache`, mantido separado porque afeta
todos os projetos da máquina, e não só os que foram informados aqui.

## v env {#v-env}

O `v env` imprime as variáveis de ambiente que orientam o compilador V e as suas ferramentas.
Cada configuração sai numa linha própria `NOME="valor"`, o que deixa a saída fácil de ler num
script:

```shell
v env
```

```
VEXE="/home/me/v/v"
VROOT="/home/me/v"
VOS="linux"
VARCH="amd64"
VVERSION="V 0.5.2 8e2b0f4c1a"
VMODULES="/home/me/.vmodules"
VTMP="/tmp/v_1000"
VFLAGS=""
CFLAGS=""
LDFLAGS=""
...
```

Uma variável não definida mostra o valor que o V usaria de qualquer jeito; assim, `VMODULES` e
`VTMP` mostram os seus caminhos padrão, e não uma string vazia. Isso faz do `v env` o lugar
para olhar quando um build pega uma configuração que você não esperava, ou quando você quer
saber em que pasta o V grava arquivos temporários.

Peça uma configuração só para receber apenas o valor dela, sem aspas e sem outras linhas, que
é o que uma substituição de shell quer:

```shell
# instala um módulo sem escrever fixo onde isso fica
v install --path "$(v env VMODULES)"
```

Use `-json` para receber os mesmos valores como um objeto JSON:

```shell
v env -json
```

`v env NOME` falha com um erro que lista as configurações conhecidas se o nome não for uma
delas. Para um relato de bug, use `v doctor`: ele também mostra as versões dos compiladores, o
estado do git e detalhes do toolchain C.

No Windows, o V desliga as caixas de diálogo do carregador do sistema para os seus processos
filhos. Por isso, uma ferramenta sem uma DLL pode falhar sem travar comandos como `v doctor`
numa janela. O status de saída da ferramenta continua sendo informado normalmente; instale ou
conserte as dependências dela para poder usá-la.

Repare que `VOSARGS` substitui a linha de comando inteira de cada chamada ao `v`; então,
exportá-la num shell faz cada chamada seguinte ao `v` ignorar os próprios argumentos.

## v shader {#v-shader}

Você pode usar shaders de GPU em aplicativos gráficos V. Você escreve os shaders num
[dialeto GLSL anotado](https://github.com/vlang/v/blob/master/examples/sokol/02_cubes_glsl/cube_glsl.glsl)
e usa o `v shader` para compilá-los para todas as plataformas suportadas.

```shell
v shader /path/to/project/dir/or/file.v
```

Hoje você precisa
[incluir um cabeçalho e declarar uma função de ligação](https://github.com/vlang/v/blob/master/examples/sokol/02_cubes_glsl/cube_glsl.v#L25-L28)
antes de usar o shader no seu código.

## v tool {#v-tool}

O VPM instala módulos, não executáveis; então, hoje, uma ferramenta de linha de comando escrita
em V tem de ser executada pelo caminho: `v run ~/.vmodules/mytool`, ou `v run ../mytool` para um
checkout ao lado do projeto. Os dois exigem um caminho que você precisa saber e manter certo.

O `v tool NOME` resolve `NOME` como um import faria e então compila e executa esse módulo:

```shell
$ v tool greet
hello from the tool
```

Como reaproveita a própria busca de módulos do compilador, ele encontra tanto uma ferramenta
instalada com `v install` quanto uma ferramenta da qual você tem um checkout ao lado do
projeto, sem que nenhum dos caminhos esteja escrito em lugar algum.

Sem argumento, o `v tool` lista os módulos-ferramenta do projeto e das pastas globais de
módulos, para que você não precise lembrar os nomes:

```shell
$ v tool
myproject
mytool
```

Um módulo é uma ferramenta quando a sua raiz tem um `main.v`. Um módulo de biblioteca pedido
pelo nome é recusado, em vez de tentado, e um nome que não resolve para nada é um erro.

Executar uma ferramenta compila e inicia o módulo, ou seja, executa código de um módulo do
caminho de busca de módulos. É a mesma confiança que o `v install` já deposita num módulo que
você escolheu instalar, mas vale saber disso antes de executar um nome que você mesmo não
instalou.

## Profiling {#profiling}

O V tem bom suporte a profiling (medir onde o programa gasta tempo):
`v -profile profile.txt run arquivo.v`. Isso gera um arquivo `profile.txt` quando o programa
termina, que você pode então analisar. Se o arquivo de saída for omitido, como em
`v -profile run arquivo.v`, o relatório vai para a saída padrão. `-prof` é um apelido de
`-profile`.

O compilador suporta profiling no backend C. Os outros backends recusam `-profile`. Ele também
aceita estas opções de seleção, por compatibilidade:

- `-profile-fns nome1,nome2` mede só as funções indicadas e as funções chamadas por elas. Use
  os nomes de função que aparecem na saída do profile, como `main__work`.
- `-profile-no-inline` deixa fora do relatório as funções marcadas com `@[inline]`.
- `-d no_profile_startup` exclui as chamadas feitas durante a inicialização dos módulos.

Use as opções de seleção junto com `-profile`. O arquivo de profile gerado tem linhas com 5
colunas:

1. Quantas vezes uma função foi chamada.
2. Quanto tempo no total uma função levou (em ms).
3. Quanto tempo uma função levou sozinha (em ms), sem as chamadas feitas dentro dela.
   As medições de aninhamento usam estado local da thread quando o tcc não é usado, mas os
   contadores totais continuam sem sincronização; por isso os resultados com várias threads
   são aproximados.
4. Quanto tempo, em média, levou uma chamada à função (em ns).
5. O nome da função V.

Você pode ordenar pela coluna 3 (tempo exclusivo por função) com:
`sort -n -k3 profile.txt | tail`

Também dá para usar cronômetros para medir explicitamente só partes do código:

```v
import time

fn main() {
	sw := time.new_stopwatch()
	println('Hello world')
	println('Greeting the world took: ${sw.elapsed().nanoseconds()}ns')
}
```

### Profiling do compilador {#profiling-the-compiler}

O compilador também é um programa V, então o `-profile` funciona nele. O `-profile` instrumenta
o programa que está sendo *compilado*, e o relatório é gravado quando esse programa termina.
Para fazer o profiling do compilador, compile uma cópia instrumentada dele com outro nome e use
essa cópia para compilar alguma coisa:

```shell
v -cc gcc -profile compiler_profile.txt -o vprof cmd/v
./vprof -o v2 cmd/v
```

O `compiler_profile.txt` é gravado quando o `./vprof` termina. Compilar o próprio compilador,
como acima, é uma boa carga de trabalho, mas qualquer programa serve.

Não use `v -profile compiler_profile.txt self` para isso. O `v self` substitui o seu `v` pelo
build instrumentado e, daí em diante, todo comando `v`, até `v version`, reescreve o arquivo de
profile.

O compilador roda várias das suas etapas em várias threads; por isso, compile a cópia
instrumentada com um compilador C que não seja o tcc, como `-cc gcc` (usado acima) ou
`-cc clang`. Com eles, o profiler mede o tempo que uma função levou sozinha (a terceira coluna)
separadamente para cada thread. Com o tcc essa medição é compartilhada por todas as threads, e
a coluna passa a ter valores errados, inclusive negativos. Seja qual for o compilador C, os
próprios contadores são variáveis comuns, sem sincronização entre threads; então os números
das funções que várias threads chamam ao mesmo tempo são aproximados.

Algumas dicas para ler o relatório do compilador:

- Rode antes `v -show-timings` na mesma entrada. Ele imprime o tempo de cada etapa do
  compilador, como parse, check, transform, cgen e o compilador C, e o total, o que mostra onde
  olhar.
- Funções em que as threads de trabalho esperam quando não têm o que fazer, como
  `sync__Semaphore__wait` e `sync__Semaphore__timed_wait`, podem aparecer no topo quando você
  ordena pela terceira coluna. Isso é tempo ocioso, não trabalho.
- Cada chamada medida lê o relógio duas vezes; por isso, em funções muito curtas, os números
  são quase só o custo do próprio profiling.
- Compare profiles com a mesma entrada, as mesmas opções de compilação e o mesmo compilador C.
  Leia juntos o tempo total, o número de chamadas e o tempo médio por chamada: reduzir o número
  de chamadas pode ser, por si só, uma otimização que a média sozinha não mostraria. Os
  contadores sem sincronização limitam as comparações de código com várias threads; use um
  benchmark equivalente para confirmar mudanças de desempenho.
