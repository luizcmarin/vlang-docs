+++
title = "Primeiros passos: V em 15 minutos"
translation_of_hash = "463d0082fb546618"
+++

# Primeiros passos: V em 15 minutos {#quick-start-v-in-15-minutes}

Esta página leva você do zero a um pequeno programa em V compilado, testado e
formatado. Você precisa de um terminal e de conexão com a internet. Todos os comandos
foram executados do jeito que aparecem aqui.

## 1. Instale o que o V precisa {#1-install-the-requirements}

O V é compilado a partir do código-fonte, e isso leva poucos segundos. Você precisa do
`git` e, no Linux e no macOS, também do `make` e de um compilador C. O V baixa sozinho o
Tiny C Compiler (TCC), então o compilador C é só uma alternativa de reserva.

| Sistema | O que instalar |
|---|---|
| Windows | [Git for Windows](https://git-scm.com/download/win). Mais nada |
| Ubuntu, Debian | `sudo apt install git build-essential make` |
| Fedora | `sudo dnf install git gcc make` |
| macOS | `xcode-select --install` (traz `git`, `make` e `clang`) |

## 2. Compile o V {#2-build-v}

Escolha uma pasta para o V. Pode ser qualquer uma, e ele fica morando nela.

No Linux e no macOS:

```bash
git clone --depth=1 https://github.com/vlang/v
cd v
make
```

No Windows, no PowerShell:

```powershell
git clone --depth=1 https://github.com/vlang/v
cd v
.\makev.bat
```

No fim, a pasta tem um executável `v` (`v.exe` no Windows).

## 3. Coloque o V no PATH {#3-put-v-on-your-path}

Para o `v` funcionar em qualquer pasta, rode `v symlink` uma vez.

No Linux e no macOS, de dentro da pasta `v`:

```bash
sudo ./v symlink
```

No Windows, abra o PowerShell como administrador, vá até a pasta `v` e rode:

```powershell
.\v symlink
```

Depois feche o terminal e abra outro, para ele enxergar o PATH novo.
Confira se deu certo:

```bash
v version
```

Ele mostra a versão e o commit, por exemplo `V 0.5.2 8ef6ef3`.
Se algo falhar, `v doctor` mostra o que o V encontrou no seu sistema.

## 4. Crie um projeto {#4-create-a-project}

```bash
v new hello
cd hello
```

O `v new` pergunta uma descrição, uma versão e uma licença; Enter aceita o padrão.
Ele cria a pasta `hello` com um `v.mod` (o manifesto do projeto), um `main.v` e um
repositório git. Rode:

```bash
v run .
```

O `.` quer dizer "o projeto desta pasta". Deve aparecer `Hello World!`.

## 5. Escreva um pouco de código {#5-write-some-code}

Troque o conteúdo do `main.v` por:

```v
module main

import os

// greet devolve uma saudação para `name`.
fn greet(name string) string {
	return 'Hello, ${name}!'
}

fn main() {
	name := if os.args.len > 1 { os.args[1] } else { 'World' }
	println(greet(name))
}
```

O que tem de novo aqui:

- `import os` traz o módulo `os`; `os.args` guarda o nome do programa e os
  argumentos que ele recebeu.
- `fn greet(name string) string` recebe uma `string` e retorna uma `string`. O tipo de
  retorno vem depois dos parâmetros.
- `:=` declara uma variável. O tipo vem do valor, e ela não pode ser alterada, a não
  ser que seja declarada com `mut`.
- `if` é uma expressão: ele produz um valor, por isso o V não tem o operador `?:`.
- `${name}` coloca um valor dentro de uma string.

Os argumentos depois do `.` vão para o programa:

```bash
v run . Ana
```

Isso mostra `Hello, Ana!`.

## 6. Gere um executável {#6-build-an-executable}

```bash
v .
```

Isso cria o `hello` (`hello.exe` no Windows), que roda sozinho, sem o V.
Para um executável menor e mais rápido, compile com otimizações:

```bash
v -prod .
```

O `-prod` usa um compilador C que otimiza, em vez do TCC, por isso demora mais.

## 7. Teste {#7-test}

Crie o `main_test.v` ao lado do `main.v`:

```v oksyntax
module main

fn test_greet() {
	assert greet('V') == 'Hello, V!'
}
```

Toda função cujo nome começa com `test_`, num arquivo que termina em `_test.v`, é um teste.
Rode todos os testes do projeto:

```bash
v test .
```

Troque `'Hello, V!'` por outra coisa e rode de novo para ver como uma falha aparece.
Mais em [Testes](../tools/testing.md).

## 8. Formate {#8-format}

O V tem um único estilo oficial de código, e o `v fmt` o aplica:

```bash
v fmt -w .
```

O `-w` grava as mudanças nos arquivos. Sem ele, o `v fmt` só mostra o código formatado.
A maioria dos editores roda o `v fmt` ao salvar; veja os
[plugins de editor](https://github.com/vlang/v/blob/master/README.md#editoride-plugins).

## 9. Mantenha o V em dia {#9-keep-v-up-to-date}

O V muda todo dia. Para atualizá-lo para a versão mais nova:

```bash
v up
```

## Próximos passos {#next-steps}

- [Olá, Mundo](hello-world.md) e as páginas seguintes explicam o básico, em ordem.
- [Variáveis](../language/variables.md), [Structs](../language/structs.md) e
  [Funções](../language/functions.md) são o centro da linguagem.
- [Gerenciamento de pacotes](../tools/package-management.md) mostra como usar
  módulos feitos por outras pessoas.
