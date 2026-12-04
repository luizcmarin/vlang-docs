+++
title = "Cross-compiling and platform code"
+++

# Cross-compiling and platform code

One V program can run on Windows, Linux and macOS. This guide shows how to write the parts
that differ between systems, and how to build for a system other than the one you are on.
The details for each toolchain are in [Cross compilation](../advanced/cross-compilation.md).

## Code for each system

There are two ways, and they are often used together.

**Inside a function,** `$if` chooses code while compiling. The branches for other systems are
not even built:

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

**A whole file** can belong to one system, by the end of its name. The compiler takes only
the files for the target:

| File name ends in | Built for |
|---|---|
| `_windows.c.v` | Windows |
| `_linux.c.v` | Linux |
| `_macos.c.v` | macOS |
| `_nix.c.v` | every system that is not Windows (Linux, macOS, BSD...) |
| `_default.c.v` | the systems that have no file of their own |

For example, the command that clears the terminal is `cls` on Windows and `clear` elsewhere.
One file for each:

```v
// term_windows.c.v
module main

// clear_command is the command that clears the terminal on Windows.
fn clear_command() string {
	return 'cls'
}
```

```v
// term_nix.c.v
module main

// clear_command is the command that clears the terminal on Linux, macOS and BSD.
fn clear_command() string {
	return 'clear'
}
```

`main.v` just calls `clear_command()`. Each version must have the same signature.

Before writing platform code, look at the `os` module: `os.home_dir()`, `os.join_path`,
`os.config_dir()` and most other functions already do the right thing on every system.

## Choosing the target: `-os` and `-arch`

```bash
v -os linux .
v -os windows .
v -os linux -arch arm64 .
```

`-os` picks the system and `-arch` the processor. They decide which `$if` branches and which
files are used. Building the executable for another system needs a C toolchain (compiler,
linker and libraries) for that target:

- **From Linux or macOS to Windows:** install MinGW-w64 (`sudo apt install gcc-mingw-w64-x86-64`,
  `brew install mingw-w64`) and run `v -os windows .`.
- **From Windows to Linux:** V's default C compiler cannot link for Linux. V stops with
  `linking target linux/amd64 from host windows/amd64 is not supported by the default C compiler`.
  Build on Linux instead: in WSL, in a virtual machine, or in CI.

## See the result without a toolchain

`-o file.c` stops after the C step, so it works for any target. It is a quick way to check that
your code compiles for another system:

```bash
v -os linux -o app_linux.c .
```

If a file or `$if` branch for that system has an error, V reports it here, even on Windows.

## Build for every system in CI

The most reliable way to ship for several systems is to build on each one. In GitHub Actions,
a matrix with `ubuntu-latest`, `windows-latest` and `macos-latest` that installs V and runs
`v -prod .` gives three native executables, each tested on its own system with `v test .`.
