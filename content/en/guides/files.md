+++
title = "Files and folders"
+++

# Files and folders

Everything for files and folders is in the `os` module. This guide shows the operations you
will use most, in one program you can run.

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

Output (on Windows, the folder in the error message is in your temporary folder):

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

## Paths

| Task | Function |
|---|---|
| Join parts with the right separator (`/` or `\`) | `os.join_path(dir, 'a', 'b.txt')` |
| File name, without the folder | `os.file_name(path)` |
| Folder of a path | `os.dir(path)` |
| Extension (`.txt`) | `os.file_ext(path)` |
| Absolute path | `os.real_path(path)` |
| Home, temporary and current folder | `os.home_dir()`, `os.temp_dir()`, `os.getwd()` |
| Folder of the running program | `os.dir(os.executable())` |

Always build paths with `os.join_path`, never by joining strings with `/`: that is what makes
the same program work on Windows, Linux and macOS.

## Reading

| Task | Function |
|---|---|
| The whole file as a string | `os.read_file(path)!` |
| The lines, without the line breaks | `os.read_lines(path)!` |
| The raw bytes | `os.read_bytes(path)!` |

For a file too big to load at once, open it with `os.open(path)!` and read it in pieces.

## Writing

| Task | Function |
|---|---|
| Create or replace a file | `os.write_file(path, text)!` |
| Add to the end of a file | `mut f := os.open_append(path)!` and `f.writeln(text)!` |
| Write bytes | `os.write_file_array(path, bytes)!` |

A file opened with `os.open_append` or `os.create` must be closed with `f.close()`.
Use `defer { f.close() }` right after opening it, so it is closed on every path.

## Folders

| Task | Function |
|---|---|
| Create a folder and the ones above it | `os.mkdir_all(path)!` |
| List the names in a folder | `os.ls(path)!` |
| Visit every file below a folder | `os.walk(path, fn (p string) { ... })` |
| Find files by pattern | `os.glob('*.v')!` |
| Is it a folder? Does it exist? | `os.is_dir(path)`, `os.exists(path)` |
| Copy, move, remove | `os.cp(a, b)!`, `os.mv(a, b)!`, `os.rm(path)!` |
| Remove a folder and everything in it | `os.rmdir_all(path)!` |

## Errors

Every operation that can fail returns a result (`!`). In `main` and in small scripts, `!`
stops the program with the message. Elsewhere, decide what to do with `or { }`: use a default
value, as with `missing` above, return your own error, or skip the file.

```v
import os

fn count_lines(path string) !int {
	lines := os.read_lines(path) or { return error('cannot count ${path}: ${err}') }
	return lines.len
}
```

The full list of functions is in the [`os`](../api/os.html) module.
