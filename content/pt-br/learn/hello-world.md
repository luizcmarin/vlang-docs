+++
title = "Olá, Mundo"
source = "docs.md#hello-world"
translation_of_hash = "dd730d787a660013"
+++

# Olá, Mundo {#hello-world}

```v
fn main() {
	println('hello world')
}
```

Salve esse trecho em um arquivo chamado `hello.v`. Agora execute: `v run hello.v`.

Os arquivos-fonte do V usam UTF-8. Uma marca de ordem de bytes (BOM) UTF-8 no início do arquivo é ignorada;
uma marca de ordem de bytes fora de uma string ou de um comentário, em qualquer outro ponto do arquivo, é rejeitada.

> Isso supõe que você criou um link simbólico para o V com `v symlink`, como descrito
[aqui](https://github.com/vlang/v/blob/master/README.md#symlinking).
> Se ainda não fez isso, você precisa digitar o caminho do V manualmente.

Parabéns: você acabou de escrever e executar o seu primeiro programa em V!

Você pode compilar um programa sem executá-lo com `v hello.v`.
Veja `v help` para todos os comandos disponíveis.

No exemplo acima, você pode ver que as funções são declaradas com a palavra-chave `fn`.
O tipo de retorno é especificado depois do nome da função.
Neste caso `main` não retorna nada, então não há tipo de retorno.

Como em muitas outras linguagens (como C, Go e Rust), `main` é o ponto de entrada do seu programa.

[`println`](../language/builtin-functions.md#println) é uma das poucas [funções embutidas](../language/builtin-functions.md).
Ela imprime na saída padrão o valor que recebe.

A declaração `fn main()` pode ser omitida em programas de um único arquivo.
Isso é útil ao escrever programas pequenos, "scripts", ou ao simplesmente aprender a linguagem.
Imports e instruções de script podem ficar na mesma linha quando separados por ponto e vírgula.
Para ser breve, `fn main()` será omitida neste tutorial.

Scripts podem imprimir valores retornados por funções importadas, inclusive valores de ponto flutuante,
e interpolá-los com a mesma formatação disponível dentro de uma função `main` explícita.

Isso significa que um programa "hello world" em V é tão simples quanto

```v
println('hello world')
```

> [!NOTE]
> Se você não usar `fn main() {}` explicitamente, precisa garantir que todas as suas
> declarações venham antes de qualquer instrução de atribuição de variável ou chamada de função
> no nível superior, pois o V considera tudo o que vem depois da primeira atribuição/chamada de função
> como parte da sua função `main` implícita.
