+++
title = "Quick start: V in 15 minutes"
+++

# Quick start: V in 15 minutes

This page takes you from nothing to a small V program that is built, tested and
formatted. You need a terminal and an internet connection. Every command was run
as shown here.

## 1. Install the requirements

V is built from source, and that takes a few seconds. You need `git`, and on Linux and macOS
also `make` and a C compiler. V downloads the Tiny C Compiler (TCC) for itself, so
the C compiler is only a fallback.

| System | What to install |
|---|---|
| Windows | [Git for Windows](https://git-scm.com/download/win). Nothing else |
| Ubuntu, Debian | `sudo apt install git build-essential make` |
| Fedora | `sudo dnf install git gcc make` |
| macOS | `xcode-select --install` (brings `git`, `make` and `clang`) |

## 2. Build V

Pick a folder for V. It can be anywhere, and V stays there.

On Linux and macOS:

```bash
git clone --depth=1 https://github.com/vlang/v
cd v
make
```

On Windows, in PowerShell:

```powershell
git clone --depth=1 https://github.com/vlang/v
cd v
.\makev.bat
```

When it ends, the folder has a `v` executable (`v.exe` on Windows).

## 3. Put V on your PATH

So that `v` works in any folder, run `v symlink` once.

On Linux and macOS, from the `v` folder:

```bash
sudo ./v symlink
```

On Windows, open PowerShell as administrator, go to the `v` folder and run:

```powershell
.\v symlink
```

Then close the terminal and open a new one, so that it picks up the new PATH.
Check that it worked:

```bash
v version
```

It prints the version and the commit, for example `V 0.5.2 8ef6ef3`.
If something fails, `v doctor` shows what V found on your system.

## 4. Create a project

```bash
v new hello
cd hello
```

`v new` asks for a description, a version and a license; Enter keeps the default.
It creates the `hello` folder with a `v.mod` (the project manifest), a `main.v`
and a git repository. Run it:

```bash
v run .
```

The `.` means "the project in this folder". You should see `Hello World!`.

## 5. Write some code

Replace the contents of `main.v` with:

```v
module main

import os

// greet returns a greeting for `name`.
fn greet(name string) string {
	return 'Hello, ${name}!'
}

fn main() {
	name := if os.args.len > 1 { os.args[1] } else { 'World' }
	println(greet(name))
}
```

What is new here:

- `import os` brings in the `os` module; `os.args` holds the program name and
  the arguments it was given.
- `fn greet(name string) string` takes a `string` and returns a `string`. The return
  type comes after the parameters.
- `:=` declares a variable. Its type comes from the value, and it cannot be changed
  unless it is declared with `mut`.
- `if` is an expression: it gives a value, so there is no `?:` operator in V.
- `${name}` puts a value inside a string.

Arguments after the `.` go to the program:

```bash
v run . Ana
```

This prints `Hello, Ana!`.

## 6. Build an executable

```bash
v .
```

This creates `hello` (`hello.exe` on Windows), which runs on its own, without V.
For a smaller and faster executable, build with optimizations:

```bash
v -prod .
```

`-prod` uses an optimizing C compiler instead of TCC, so it takes longer.

## 7. Test

Create `main_test.v` next to `main.v`:

```v oksyntax
module main

fn test_greet() {
	assert greet('V') == 'Hello, V!'
}
```

Every function whose name starts with `test_`, in a file that ends with `_test.v`, is a test.
Run all the tests of the project:

```bash
v test .
```

Change `'Hello, V!'` to something else and run it again to see how a failure is reported.
More in [Testing](../tools/testing.md).

## 8. Format

V has one official code style, and `v fmt` applies it:

```bash
v fmt -w .
```

`-w` writes the changes to the files. Without it, `v fmt` only prints the formatted code.
Most editors run it on save; see the
[editor plugins](https://github.com/vlang/v/blob/master/README.md#editoride-plugins).

## 9. Keep V up to date

V changes every day. To update it to the latest version:

```bash
v up
```

## Next steps

- [Hello World](hello-world.md) and the pages after it explain the basics in order.
- [Variables](../language/variables.md), [Structs](../language/structs.md) and
  [Functions](../language/functions.md) are the core of the language.
- [Package management](../tools/package-management.md) shows how to use modules
  from other people.
