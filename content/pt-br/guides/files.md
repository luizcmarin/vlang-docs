+++
title = "Arquivos e pastas"
translation_of_hash = "cd732639a3303791"
+++

# Arquivos e pastas {#files-and-folders}

Tudo o que é de arquivos e pastas fica no módulo `os`. Este guia mostra as operações que você
mais vai usar, num programa que dá para rodar.

```v
import os

fn main() {
	dir := os.join_path(os.temp_dir(), 'v_files_guide')
	os.mkdir_all(dir)!
	path := os.join_path(dir, 'notes.txt')

	os.write_file(path, 'first line\nsecond line\n')!

	mut f := os.open_append(path)!
	f.writeln('third line')!
	f.close()

	text := os.read_file(path)!
	println('${text.len} bytes')

	lines := os.read_lines(path)!
	for i, line in lines {
		println('${i + 1}: ${line}')
	}

	if os.exists(path) {
		println('size: ${os.file_size(path)}')
	}

	for name in os.ls(dir)! {
		println('in dir: ${name}')
	}

	os.walk(dir, fn (p string) {
		println('walk: ${os.file_name(p)}')
	})

	missing := os.read_file(os.join_path(dir, 'nope.txt')) or {
		println('could not read: ${err.msg()}')
		''
	}
	println('missing.len = ${missing.len}')

	os.rmdir_all(dir)!
}
```

Saída (no Windows, a pasta da mensagem de erro fica na sua pasta temporária):

```text
34 bytes
1: first line
2: second line
3: third line
size: 34
in dir: notes.txt
walk: notes.txt
could not read: failed to open file "/tmp/v_files_guide/nope.txt"
missing.len = 0
```

## Caminhos {#paths}

| Tarefa | Função |
|---|---|
| Juntar partes com o separador certo (`/` ou `\`) | `os.join_path(dir, 'a', 'b.txt')` |
| Nome do arquivo, sem a pasta | `os.file_name(path)` |
| Pasta de um caminho | `os.dir(path)` |
| Extensão (`.txt`) | `os.file_ext(path)` |
| Caminho absoluto | `os.real_path(path)` |
| Pasta pessoal, temporária e atual | `os.home_dir()`, `os.temp_dir()`, `os.getwd()` |
| Pasta do programa em execução | `os.dir(os.executable())` |

Monte os caminhos sempre com `os.join_path`, nunca juntando strings com `/`: é isso que faz o
mesmo programa funcionar no Windows, no Linux e no macOS.

## Leitura {#reading}

| Tarefa | Função |
|---|---|
| O arquivo inteiro numa string | `os.read_file(path)!` |
| As linhas, sem as quebras de linha | `os.read_lines(path)!` |
| Os bytes crus | `os.read_bytes(path)!` |

Para um arquivo grande demais para carregar de uma vez, abra com `os.open(path)!` e leia em
pedaços.

## Escrita {#writing}

| Tarefa | Função |
|---|---|
| Criar ou substituir um arquivo | `os.write_file(path, text)!` |
| Acrescentar no fim de um arquivo | `mut f := os.open_append(path)!` e `f.writeln(text)!` |
| Gravar bytes | `os.write_file_array(path, bytes)!` |

Um arquivo aberto com `os.open_append` ou `os.create` precisa ser fechado com `f.close()`.
Use `defer { f.close() }` logo depois de abrir, para ele ser fechado em todos os caminhos.

## Pastas {#folders}

| Tarefa | Função |
|---|---|
| Criar uma pasta e as de cima | `os.mkdir_all(path)!` |
| Listar os nomes de uma pasta | `os.ls(path)!` |
| Visitar todos os arquivos abaixo de uma pasta | `os.walk(path, fn (p string) { ... })` |
| Achar arquivos por padrão | `os.glob('*.v')!` |
| É pasta? Existe? | `os.is_dir(path)`, `os.exists(path)` |
| Copiar, mover, apagar | `os.cp(a, b)!`, `os.mv(a, b)!`, `os.rm(path)!` |
| Apagar uma pasta e tudo o que há nela | `os.rmdir_all(path)!` |

## Erros {#errors}

Toda operação que pode falhar retorna um result (`!`). No `main` e em scripts pequenos, o `!`
para o programa com a mensagem. No resto, decida o que fazer com `or { }`: use um valor padrão,
como no `missing` acima, retorne o seu próprio erro ou pule o arquivo.

```v
import os

fn count_lines(path string) !int {
	lines := os.read_lines(path) or { return error('cannot count ${path}: ${err}') }
	return lines.len
}
```

A lista completa de funções está no módulo [`os`](../api/os.html).
