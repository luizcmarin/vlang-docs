+++
title = "Módulos"
source = "docs.md#modules"
translation_of_hash = "05ea52e839cded47"
+++

# Módulos {#modules}

Todo arquivo na raiz de uma pasta faz parte do mesmo módulo.
Programas simples não precisam informar o nome do módulo; nesse caso, ele é 'main' por padrão.
Isso também vale para scripts com instruções de nível superior que importam outros módulos.

Veja [visibilidade de símbolos](symbol-visibility.md) e
[modificadores de acesso](structs.md#access-modifiers).

## Criar módulos {#create-modules}

O V é uma linguagem muito modular. Criar módulos reutilizáveis é incentivado e bem fácil de
fazer. Para criar um módulo novo, crie uma pasta com o nome do módulo contendo arquivos .v com o
código:

```shell
cd ~/code/modules
mkdir mymodule
vim mymodule/myfile.v
```

```v failcompile
// myfile.v
module mymodule

// Para exportar uma função, é preciso usar `pub`
pub fn say_hi() {
	println('hello from mymodule!')
}
```
Todos os itens de um módulo podem ser usados entre os arquivos do módulo, tenham ou
não a palavra-chave `pub` na frente.
```v failcompile
// myfile2.v
module mymodule

pub fn say_hi_and_bye() {
	say_hi() // de myfile.v
	println('goodbye from mymodule')
}
```

Agora você pode usar `mymodule` no seu código:

```v failcompile
import mymodule

fn main() {
	mymodule.say_hi()
	mymodule.say_hi_and_bye()
}
```

* Nomes de módulos devem ser curtos, com menos de 10 caracteres.
* Nomes de módulos precisam usar `snake_case`.
* Imports circulares não são permitidos.
* Um módulo pode ter quantos arquivos .v você quiser.
* Você pode criar módulos em qualquer lugar dentro de uma raiz válida de busca de módulos do V.
* Todos os módulos são compilados estaticamente num único executável.

Palavras reservadas podem ser nomes de módulos sem escape. Por exemplo, `type/type.v` pode
declarar `module type`; outro arquivo pode usar `import type` e chamar `type.value()`.
Palavras-chave também funcionam em caminhos de import mais longos, como `import type.bar`. Se uma
palavra-chave não puder ser usada como qualificador de expressão, dê um apelido ao import com
`as`. Os segmentos do caminho de um módulo não podem começar com `@`.

Em projetos normais, o arquivo `v.mod` mais próximo é essa raiz de busca.
Além dos metadados do pacote, o `v.mod` também serve de âncora relativa de módulos:
o V coloca a pasta que contém o `v.mod` no início do caminho de busca de módulos, então
arquivos ao lado dele ou abaixo dele podem importar módulos vizinhos da mesma árvore.

Para manter a busca de módulos dentro de um projeto, coloque um arquivo vazio `.v.mod.stop` na
raiz dele. Quando o V sobe a partir de um arquivo-fonte, ele procura nessa pasta,
mas não nas pastas acima. O marcador também impede que o V escolha um `v.mod` acima
dele como raiz do projeto. Um `-path` explícito ainda pode apontar para módulos fora
desse limite. O `v doc` segue o mesmo limite ao resolver o nome de um módulo.

Uma entrada `.git`, `.hg` ou `.svn` também impede que o V escolha o `v.mod` de uma
pasta acima. Esses marcadores de repositório não interrompem a busca de módulos para cima,
então os projetos ainda podem importar um módulo baixado ao lado deles.

Por exemplo, esta estrutura funciona:

```text
myapp/
├── v.mod
├── main.v
└── myapp/common/structs.v
```

`main.v` pode usar `import myapp.common`, e `structs.v` continua
declarando `module common`.

O caminho de import de um módulo é o caminho dele dentro dessa raiz de busca, então a pasta que
contém um módulo precisa ficar na própria raiz. Não existe mais uma pasta virtual `modules/`:
`modules/mymod` não é procurada, assim como a raiz virtual de código-fonte `src/` também não
é mais procurada. Mova essa pasta para cima, ao lado do `v.mod` a que ela pertence; assim todos os
`import` continuam iguais:

```text
myapp/
├── v.mod
├── main.v
└── mymod/            # antes: myapp/modules/mymod
```

O V avisa da mudança quando um import seria resolvido nesse lugar.

## Apelidos de módulos {#module-aliases}

Quando um módulo muda de lugar, um arquivo `alias.v` pode manter o caminho de import antigo
funcionando sem copiar a implementação. O módulo apelido contém só uma declaração de módulo
com o atributo `alias`:

```v ignore
@[alias: '@VMODROOT/new_name']
module old_name
```

O valor do atributo é o caminho do módulo canônico. Caminhos relativos são resolvidos a partir
da pasta do apelido. `@VMODROOT` é resolvido a partir do `v.mod` que contém o `alias.v`. Um
apelido também vale para os submódulos: se `old_name` é apelido de `new_name`, importar
`old_name.sub` resolve para `new_name.sub`. O caminho de import antigo e o novo se referem ao mesmo
módulo e usam os mesmos tipos.

## Cuidados especiais com pastas de projeto {#special-considerations-for-project-folders}

Na pasta principal do projeto (a que é compilada com `v .`), e *só*
nela, você pode ter vários arquivos .v que citam módulos diferentes,
com `module main`, `module abc` etc.

Isso facilita a prototipagem nessa pasta:
- você pode começar um projeto novo com um único arquivo .v
- dividir as funcionalidades em arquivos .v diferentes na mesma pasta, conforme precisar
- quando fizer sentido organizar mais, colocá-los num módulo com pasta própria.

Repare que, em módulos comuns, todos os arquivos .v precisam começar com `module nome_da_pasta`.

## Funções `init` {#init-functions}

Se quiser que um módulo execute automaticamente algum código de preparação/inicialização ao
ser importado, defina uma função `init` no módulo:

```v
fn init() {
	// seu código de preparação aqui ...
}
```

A função `init` não pode ser pública: ela é chamada automaticamente pelo V, *uma só vez*,
não importa quantas vezes o módulo foi importado no seu programa. Esse recurso é especialmente
útil para inicializar uma biblioteca C.

## Funções `cleanup` {#cleanup-functions}

Se quiser que um módulo execute automaticamente algum código de limpeza/finalização quando o
programa terminar, defina uma função `cleanup` no módulo:

```v
fn cleanup() {
	// seu código de finalização aqui ...
}
```

Assim como a função `init`, a função `cleanup` de um módulo não pode ser pública: ela é
chamada automaticamente quando o programa termina, uma vez por módulo, mesmo que o módulo tenha
sido importado indiretamente várias vezes por outros módulos, na ordem inversa das chamadas de
init.
