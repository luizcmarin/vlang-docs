+++
title = "Gerenciamento de pacotes"
source = "docs.md#package-management"
translation_of_hash = "0ef888769c95964b"
+++

# Gerenciamento de pacotes {#package-management}

Um *módulo* V é uma única pasta com arquivos .v dentro. Um *pacote* V pode conter um ou mais
módulos V. Um *pacote* V deve ter um arquivo `v.mod` na sua pasta de cima, descrevendo o
conteúdo do pacote.

Esse arquivo `v.mod` também é a âncora relativa de módulos do pacote. Quando o V compila um
arquivo ao lado dele ou abaixo dele, os imports são resolvidos em relação à pasta que contém o
`v.mod`.

Normalmente os pacotes V são instalados na sua pasta `~/.vmodules`. Esse local pode ser trocado
definindo a variável de ambiente `VMODULES`.

`v install --local` instala na raiz de busca do próprio projeto, ou seja, na pasta que contém
o `v.mod` dele, para que o pacote fique ao lado dos módulos do projeto e seja importado pelo
nome, igual a eles. Essa raiz é compartilhada com os módulos que o próprio projeto escreve; por
isso o VPM guarda um registro do que instalou ali e só atualiza ou remove esses. Um pacote que
uma versão mais antiga do V instalou no diretório `modules/` do projeto não tem esse registro;
depois de movê-lo para cima, ao lado do `v.mod`, `v install --local --adopt <módulo>` avisa o
VPM de que ele é um dos seus.

## Nomes de pacotes e caminhos de import {#package-names-and-import-paths}

Um nome de pacote pode ter caracteres que não valem num caminho de import do V, por exemplo
`-` ou letras maiúsculas. Esses nomes são normalizados quando o pacote é instalado: `-` vira
`_` e o nome passa para minúsculas. Por isso, um pacote chamado `my-mod` é instalado como
`~/.vmodules/my_mod` e importado com `import my_mod`. O mesmo vale para a parte do autor no
nome de um pacote do VPM: `Some-Publisher.repo` é instalado como
`~/.vmodules/some_publisher/repo` e importado com `import some_publisher.repo`.

`v install` imprime um aviso com o prefixo de import resultante sempre que precisa normalizar
um nome. Um pacote pode conter só módulos aninhados; então, quando for o caso, acrescente o
caminho do módulo aninhado (por exemplo, `import my_mod.json`). Se você publicar um pacote,
prefira no `v.mod` um `name` que já seja um caminho de import válido.

## v mod why {#v-mod-why}

Um projeto V declara as suas dependências à mão, no campo `dependencies` do seu `v.mod`, e o
compilador resolve os imports no caminho de busca de módulos: a pasta do projeto, a `vlib` e
as pastas globais de módulos. Nada registra quais deles um build de fato alcança, então um
`v.mod` vai acumulando, sem ninguém perceber, módulos que não têm mais nada a ver com o
código.

O `v mod why` responde a essa pergunta. Ele imprime a menor cadeia de imports que traz um
módulo para o build, um módulo por linha, começando pelo próprio projeto:

```shell
$ v mod why lib.http
app
app.net
lib
lib.http
```

Lida de baixo para cima, essa cadeia diz: o projeto importa `app.net`, que importa `lib`, que
importa `lib.http`. Assim, se você quer saber o que quebra quando `lib.http` muda, vê
exatamente o que o puxa.

O caso que pede ação é um módulo instalado que ninguém importa, que o `v mod why` descreve de
outro jeito, como faz o `go mod why`:

```shell
$ v mod why oldlib
(main module does not need module `oldlib`)
```

Um módulo que nem é encontrado no caminho de busca de módulos é um erro, e a mensagem aponta
para o `v install`.

O `v mod why` tem de rodar dentro da pasta de um projeto, porque precisa de um `v.mod` no
diretório atual ou num dos seus pais. Para o ambiente inteiro do compilador, e não só para os
módulos deste projeto, use `v doctor`. Para instalar ou remover um módulo, use `v install` e
`v remove`.

Uma limitação que vale citar: o `v mod why` lê os imports dos arquivos de código do projeto e
de cada módulo que ele alcança, e não da lista de build já resolvida pelo compilador. É isso
que o deixa funcionar sem um build, mas também significa que um arquivo excluído por uma
restrição de build ainda pode contribuir com uma ligação de import. Na prática, isso só pode
acrescentar um caminho a uma cadeia, nunca remover um caminho real.

## Comandos de pacotes {#package-commands}

Você pode usar o próprio comando `v` para operações com pacotes, assim como o usa para
compilar, formatar, verificar (vet) código etc.

```powershell
v [package_command] [param]
```

onde o comando de pacote pode ser um destes:

```
   install           Install a package from VPM.
   remove            Remove a package that was installed from VPM.
   search            Search for a package from VPM.
   update            Update an installed package from VPM.
   upgrade           Upgrade all the outdated packages.
   list              List all installed packages.
   outdated          Show installed packages that need updates.
```

Você pode instalar pacotes já criados por outras pessoas com o [VPM](https://vpm.vlang.io/):

```powershell
v install [package]
```

**Exemplo:**

```powershell
v install ui
```

Pacotes também podem ser instalados direto de repositórios git ou mercurial.

```powershell
v install [--once] [--git|--hg] [url]
```

**Exemplo:**

```powershell
v install --git https://github.com/vlang/markdown
```

Às vezes você quer instalar as dependências **SÓ** se elas ainda não estiverem instaladas:

```
v install --once [package]
```

Removendo um pacote com o v:

```powershell
v remove [package]
```

**Exemplo:**

```powershell
v remove ui
```

Atualizando um pacote instalado do [VPM](https://vpm.vlang.io/):

```powershell
v update [package]
```

**Exemplo:**

```powershell
v update ui
```

Ou você pode atualizar todos os seus pacotes:

```powershell
v update
```

Para ver todos os pacotes que você instalou, use:

```powershell
v list
```

**Exemplo:**

```powershell
> v list
Installed packages:
  markdown
  ui
```

Para ver todos os pacotes que precisam de atualização:

```powershell
v outdated
```

**Exemplo:**

```powershell
> v outdated
Package are up to date.
```

## Resolvendo versões de pacotes {#resolving-package-versions}

As dependências podem usar intervalos de versão semântica, por exemplo `vsl@^0.1.47` ou
`nedpals.args@>=0.4.0 <0.6.0`. O VPM escolhe releases com tag que satisfaçam todos os
requisitos de um repositório e volta atrás (backtracking) para releases mais antigas se as
dependências delas conflitarem. Projetos que não mudaram preferem os commits travados no lock.
`v install --frozen` usa o lock sem reescrevê-lo. Uma resolução que falha mostra as cadeias de
requisitos antes de instalar qualquer coisa.

Em projetos que usam intervalos, `v update` resolve dentro das restrições existentes.
`v update -p PACOTE --precise REF` escolhe uma ref exata, conferindo todas as restrições.
`v update --latest` amplia os requisitos diretos para restrições com circunflexo (`^`) nas
releases estáveis mais novas que se resolvem e reescreve o `v.mod`. Nas atualizações de um
pacote específico, os outros pacotes travados são preferidos.
Projetos só com nomes simples (sem versão) mantêm as instalações do branch padrão e as
atualizações por branch.

`v why PACOTE` anota a restrição de versão de cada pai; `v mod graph` imprime as ligações de
dependência do manifesto, com versões. Os dois funcionam offline. Em projetos com restrições,
`v outdated` informa Current, Upgradable, Resolvable e Latest: respectivamente a versão instalada,
a tag mais nova permitida pelo grafo instalado, uma resolução completa nova e a tag estável mais
nova. Veja [o guia do VPM](../cmd/tools/vpm/README.md) (em inglês) para os detalhes.

## Travando as revisões das dependências {#locking-dependency-revisions}

Quando o `v install` resolve as dependências de um projeto, isto é, quando roda sem pacotes numa
pasta que tem um `v.mod`, ou com `--local`, ele registra o que instalou num arquivo `v.mod.lock` ao
lado desse `v.mod`. Faça commit desse arquivo, para que todos que trabalham no projeto, e o CI
dele, compilem com o mesmo código. Um `v install [pacote]` simples instala globalmente e não
registra nada. Para cada dependência, o lockfile registra:

- `requested`: a dependência como está escrita no `v.mod`, por exemplo `vsl@v0.1.50`
- `resolved`: a tag pedida ou, se não houver, uma pseudoversão feita da hora do commit e do
  SHA curto, como `v0.0.0-20240102150405-0123456789ab`
- `revision`: o SHA completo do commit instalado
- `url`: a origem de onde o pacote foi clonado

Sem uma entrada no lock, o `v install` atualiza uma dependência já instalada para a sua revisão
mais recente. Com uma entrada, ele instala a revisão travada e devolve ao lock um checkout
instalado que tenha se afastado dela, buscando antes a revisão, se for preciso. Uma dependência
cujo texto no `v.mod`, ou cuja origem, não bate mais com a sua entrada é resolvida de novo, e a
entrada é substituída. `v install --locked` falha em vez de resolver qualquer coisa de novo;
serve, por exemplo, para conferir no CI se o lockfile está completo e atualizado.

Para avançar uma dependência travada, rode `v update [pacote]` ou `v upgrade` dentro do
projeto: o checkout instalado vai para a revisão mais recente do branch padrão da sua origem, e
a sua entrada no lock é reescrita. Dependências pedidas numa tag ficam nessa tag.
`v remove [pacote]` tira a entrada do pacote do lockfile.

Repare que a pasta global `VMODULES` guarda um único checkout de cada pacote, compartilhado por
todos os projetos. O `v install` num projeto troca os checkouts das suas dependências para as
revisões do seu lockfile, e o `v install` em outro projeto, que trave outras revisões dos mesmos
pacotes, troca de volta. Use `v install --local` para dar ao projeto checkouts só dele.

## Publicar um pacote {#publish-package}

1. Coloque um arquivo `v.mod` na pasta de cima do seu pacote (se você criou o pacote com o
   comando `v new meupacote` ou `v init`, você já tem um `v.mod`).

   ```sh
   v new mypackage
   Input your project description: My nice package.
   Input your project version: (0.0.0) 0.0.1
   Input your project license: (MIT)
   Initialising ...
   Complete!
   ```

   As perguntas acima só aparecem quando ele roda num terminal; com uma stdin que não é
   terminal, os valores padrão são usados (veja [Primeiros passos](../learn/getting-started.md)).

   Exemplo de `v.mod`:
   ```v ignore
   Module {
       name: 'mypackage'
       base_url: 'src'
       description: 'My nice package.'
       version: '0.0.1'
       license: 'MIT'
       dependencies: []
   }
   ```

   `base_url` é opcional. Quando definido, o V resolve o código do pacote em relação a essa
   pasta, ao lado do arquivo `v.mod`.

   Prefira uma lista de strings em `dependencies`, como `['ui', 'nedpals.args']`.
   Entradas no formato antigo, como `[ui: 0.1]`, `['ui': '0.1']` e `[ui]`, também são aceitas
   por compatibilidade. Só os nomes das dependências são aproveitados; os valores de versão do
   formato antigo são ignorados.

   Estrutura mínima de arquivos:
   ```
   v.mod
   mypackage.v
   ```

   Você também pode acrescentar `subdirs: ['internal']` ao `v.mod` para compilar arquivos de
   subdiretórios escolhidos como parte do mesmo módulo. Esses caminhos são relativos à raiz do
   código do módulo, e os arquivos de lá devem declarar o mesmo `module mypackage`. O `v doc`
   também os documenta como parte desse módulo.
   Os testes nesses subdiretórios podem usar o código da raiz do módulo e dos seus outros
   subdiretórios declarados, mesmo que o diretório deles só tenha arquivos de teste.
   Cada arquivo de teste roda de forma independente; os outros arquivos de teste não entram
   como código de apoio.
   `v doc -m` também encontra módulos cujo código está todo em `subdirs` externos.
   Os links para o código no HTML usam a raiz comum do manifesto mais próximo e dos seus
   diretórios de código declarados, incluindo `subdirs` externos e a pasta de código do
   `base_url`. Um checkout Git em volta, sem relação com o pacote, não muda essa raiz. Sem
   manifesto, usa-se a raiz Git encontrada.

   `backend: 'fastc'` faz o projeto compilar por padrão com o [backend FastC](fastc.md).
   Isso vale para todo build, execução e teste cujo arquivo ou pasta de entrada pertença a
   esse `v.mod`, igual a passar `-b fastc`, exceto que só um `-b` na linha de comando guarda o
   C gerado como `<saída>.c`. Um `-b` explícito na linha de comando continua valendo mais,
   então `v -b c .` usa o backend C. Código passado com `-e` ou pela entrada padrão não
   pertence a nenhum projeto, e cada alvo do `v test` usa o backend do seu próprio `v.mod`.
   Os valores aceitos são `c`, `fastc`, `arm64`, `amd64` e `wasm`. Os apelidos `x64`,
   `x86_64` e `x86-64` escolhem `amd64`.

   O nome do seu pacote deve ser usado na diretiva `module`, no começo de todos os arquivos
   do pacote. Para `mypackage.v`:
   ```v
   module mypackage

   pub fn hello_world() {
       println('Hello World!')
   }
   ```

2. Crie um repositório git na pasta do arquivo `v.mod`
   (não é preciso se você usou `v new` ou `v init`):
   ```sh
   git init
   git add .
   git commit -m "INIT"
   ````

3. Crie um repositório público no github.com.
4. Ligue o seu repositório local ao repositório remoto e envie (push) as mudanças.
5. Adicione o seu pacote ao registro público de pacotes do V, o VPM:
   https://vpm.vlang.io/new

   Você vai precisar entrar com a sua conta do GitHub para registrar o pacote.
   **Atenção:** _Hoje não é possível editar o registro depois de enviado.
   Confira duas vezes o nome do pacote e a URL do GitHub, porque você não poderá mudá-los
   depois._
6. O nome final do pacote é a combinação da sua conta do GitHub com o nome de pacote que você
   informou, por exemplo `mygithubname.mypackage`.

**Opcional:** marque o seu pacote V com os tópicos `vlang` e `vlang-package` no github.com,
para facilitar a busca.
