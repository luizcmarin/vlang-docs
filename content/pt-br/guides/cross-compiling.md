+++
title = "Compilação cruzada e código por plataforma"
translation_of_hash = "36de162e4f6374b6"
+++

# Compilação cruzada e código por plataforma {#cross-compiling-and-platform-code}

Um mesmo programa em V pode rodar no Windows, no Linux e no macOS. Este guia mostra como escrever
as partes que mudam de um sistema para outro e como compilar para um sistema diferente daquele
em que você está. Os detalhes de cada conjunto de ferramentas estão em
[Compilação cruzada](../advanced/cross-compilation.md).

## Código para cada sistema {#code-for-each-system}

Há dois jeitos, e muitas vezes eles são usados juntos.

**Dentro de uma função,** o `$if` escolhe o código durante a compilação. Os ramos dos outros
sistemas nem são compilados:

```v
fn main() {
	$if windows {
		println('built for Windows')
	} $else $if linux {
		println('built for Linux')
	} $else {
		println('built for another system')
	}
	$if amd64 {
		println('64-bit x86')
	} $else $if arm64 {
		println('64-bit ARM')
	}
}
```

**Um arquivo inteiro** pode pertencer a um sistema, pelo fim do nome. O compilador usa só os
arquivos do alvo:

| O nome do arquivo termina em | Compilado para |
|---|---|
| `_windows.c.v` | Windows |
| `_linux.c.v` | Linux |
| `_macos.c.v` | macOS |
| `_nix.c.v` | todo sistema que não é Windows (Linux, macOS, BSD...) |
| `_default.c.v` | os sistemas que não têm arquivo próprio |

Por exemplo, o comando que limpa o terminal é `cls` no Windows e `clear` nos outros.
Um arquivo para cada:

```v
// term_windows.c.v
module main

// clear_command é o comando que limpa o terminal no Windows.
fn clear_command() string {
	return 'cls'
}
```

```v
// term_nix.c.v
module main

// clear_command é o comando que limpa o terminal no Linux, no macOS e no BSD.
fn clear_command() string {
	return 'clear'
}
```

O `main.v` só chama `clear_command()`. As duas versões precisam ter a mesma assinatura.

Antes de escrever código por plataforma, olhe o módulo `os`: `os.home_dir()`, `os.join_path`,
`os.config_dir()` e a maioria das outras funções já fazem a coisa certa em todo sistema.

## Escolhendo o alvo: `-os` e `-arch` {#choosing-the-target--os-and--arch}

```bash
v -os linux .
v -os windows .
v -os linux -arch arm64 .
```

O `-os` escolhe o sistema e o `-arch` o processador. Eles decidem quais ramos de `$if` e quais
arquivos entram. Gerar o executável para outro sistema exige um conjunto de ferramentas C
(compilador, linker e bibliotecas) para aquele alvo:

- **Do Linux ou do macOS para o Windows:** instale o MinGW-w64
  (`sudo apt install gcc-mingw-w64-x86-64`, `brew install mingw-w64`) e rode `v -os windows .`.
- **Do Windows para o Linux:** o compilador C padrão do V não consegue gerar o executável para
  Linux. O V para com
  `linking target linux/amd64 from host windows/amd64 is not supported by the default C compiler`.
  Compile no Linux: no WSL, numa máquina virtual ou no CI.

## Ver o resultado sem as ferramentas do alvo {#see-the-result-without-a-toolchain}

O `-o arquivo.c` para depois da etapa do C, então funciona para qualquer alvo. É um jeito rápido
de conferir se o seu código compila para outro sistema:

```bash
v -os linux -o app_linux.c .
```

Se um arquivo ou um ramo de `$if` daquele sistema tem erro, o V acusa aqui, mesmo no Windows.

## Compilar para todos os sistemas no CI {#build-for-every-system-in-ci}

O jeito mais confiável de entregar para vários sistemas é compilar em cada um. No GitHub
Actions, uma matriz com `ubuntu-latest`, `windows-latest` e `macos-latest` que instala o V e roda
`v -prod .` gera três executáveis nativos, cada um testado no próprio sistema com `v test .`.
