+++
title = "Other V Features"
source = "docs.md#other-v-features"
source_hash = "5bf1ca0bafbee5a8"
+++

# Other V Features

## Inline assembly

<!-- ignore because it doesn't pass fmt test (why?) -->

```v ignore
a := 100
b := 20
mut c := 0
asm amd64 {
    mov rax, a
    add rax, b
    mov c, rax
    ; =r (c) as c // output
    ; r (a) as a // input
      r (b) as b
}
println('a: ${a}') // 100
println('b: ${b}') // 20
println('c: ${c}') // 120
```

Structured `amd64` and `x86` blocks validate the `lock` prefix. The prefix and its instruction
must be on the same source line. It may precede `add`, `adc`, `and`, `btc`, `btr`, `bts`,
`cmpxchg`, `cmpxchg8b`, `cmpxchg16b`, `dec`, `inc`, `neg`, `not`, `or`, `sbb`, `sub`, `xor`,
`xadd`, or `xchg`. The `b`, `w`, `l`, and `q` size suffixes are also recognized, for example
`addq` and `cmpxchgq`. Without a permitted same-line instruction, the parser reports
`The lock prefix cannot be used on this instruction`. A same-line `lock:` remains valid as a
label; a newline inside a comment also separates the prefix, instruction, or label colon.

The C backend lowers `rv64` and `riscv64` blocks when building for `-arch riscv64`.
Structured RISC-V assembly keeps destination-first operand order and lowers `[base]` and
`[base + displacement]` to GNU memory operands. Floating-point registers such as `f1` retain
their register names; quote a forward numeric label as `'1f'` to distinguish it from a register.

The C backend also supports raw GNU assembly templates. In a `raw` block, V passes each
double-quoted template string through unchanged and still checks the output, input, and clobber
lists. Operands can use GNU's named form or V's `constraint (expression) as alias` form:

```v ignore
mut value := i32(40)
increment := i32(2)
asm amd64 raw {
    "addl %[increment], %[value]\n\t"
    ; [value] "+r" (value)
    ; [increment] "r" (increment)
    ; cc
}
assert value == 42
```

The operands are `i32` because `addl` is a 32-bit instruction: a plain `int` is 64 bits wide on a
64-bit target, so the C compiler would substitute a 64-bit register, which the GNU assembler
rejects for an `l`-suffixed instruction.

Raw templates are the right level for hand-written kernels that need GNU assembler features such
as local labels or explicit operand modifiers. A label made with `%=` gets a unique numeric suffix
for each inline-assembly statement, so prefer names such as `.Lloop%=` for loops in reusable
functions. Numeric local labels such as `1:` with `1b` (backward) and `1f` (forward) references are
also useful for short branches. Do not use an ordinary global-looking label in a raw block unless
it is deliberately exported: two instantiations of a function can otherwise define the same
assembler symbol. In x86 and arm64 raw blocks, the compiler warns about such a label inside a
function unless it is an unquoted numeric label, uses `%=`, or is exported with `.globl`,
`.global`, or `.weak`. Quoted symbol definitions are checked too: `"1":` is an ordinary symbol,
not a numeric local label.

The 32-bit PowerPC C target (`-arch ppc`) supports `asm ppc raw`, including named
operands, clobbers and assembly at module scope. Use GNU PowerPC assembler syntax
inside the templates; the C compiler must support the target. Structured PowerPC
assembly without `raw` is not supported. With the C backend, empty blocks and empty
templates with only a `memory` clobber are allowed without `raw`, even when building
for another target. Other backends reject these PowerPC blocks during parsing.
For example:

```v ignore
mut ticks := u32(0)
asm volatile ppc raw {
    "mftb %[ticks]"
    ; [ticks] "=r" (ticks)
}
```

In x86 raw blocks, the compiler also checks that a size suffix such as `movl` or `incq` matches the
width of the register or named operand it acts on, and reports an error for a mismatch, as the
GNU assembler does. Use an operand modifier such as `%k[name]` to select a narrower view of a
named operand, or change the suffix.

For a loop over a V buffer, bind a pointer and a block count as read-write register operands, bump
the pointer inside the template, and decrement the count until it reaches zero:

```v ignore
mut ptr := data.data
mut len := u64(data.len)
asm amd64 raw {
    "testq %[len], %[len]\n\t"
    "jz .Ldone%=\n\t"
    ".Lloop%=:\n\t"
    "... load and process one block ...\n\t"
    "addq $16, %[ptr]\n\t"
    "subq $1, %[len]\n\t"
    "jnz .Lloop%=\n\t"
    ".Ldone%=:"
    ; [ptr] "+r" (ptr)
      [len] "+r" (len)
    ;
    ; memory
    ; cc
}
```

Use `memory` when the assembly reads or writes memory not described by an operand, and use `cc`
when it changes or observes condition flags. Raw templates leave the compiler-specific details of
`r`, `m`, and explicit memory addressing to the selected C compiler. Use `r` for pointers when the
template performs address arithmetic; use `m` when the template needs the compiler to format a
memory operand. Keep the pointer and length constraints read-write when the template modifies them.

SIMD kernels use the same named operands. A pointer to a fixed array, such as `&[16]u8` or
`&[4]u32`, can use an `r` constraint and an explicit byte offset; an `m` constraint is useful when
the compiler should choose the memory form. Keep alignment requirements in the kernel contract.
List every vector register that the template overwrites, including `xmm6` through `xmm15` on
Win64: GCC and Clang use those registers as nonvolatile and can preserve them when they are listed
as clobbers. MSVC x64 does not support GNU inline assembly, so GNU raw fixtures use `!msvc` guards.
Instructions such as `pclmulqdq` and ARM64 `pmull` are optional CPU features; tests that execute
them must check the host feature before entering the raw block.
`asm goto` emits GNU `asm goto` and is available only with the C backend. Its fifth semicolon
section lists the V labels that the assembly may branch to. Use the label name in a structured
branch instruction; a `raw` template uses GNU's `%l[label]` form. Targets cannot enter or leave a
V `lock` scope.

```v ignore
asm goto amd64 {
    jne done
    ; ; ; ; done
}
done:
```

Use `intel` for destination-first structured x86 assembly. V surrounds the generated template
with `.intel_syntax noprefix` and `.att_syntax prefix`, and does not reorder its operands:

```v ignore
mut value := 40
increment := 2
asm amd64 intel {
    add value, increment
    ; +r (value)
    ; r (increment)
    ; cc
}
```

Structured `intel` blocks support only register-only `r` constraints for input and output
operands. V uses the GNU x86 `%V` operand modifier so GCC and Clang substitute register names
without AT&T's `%` prefix. Memory-capable constraints such as `m` are rejected because compilers
can still format those placeholders with AT&T addressing. In a `raw intel` block, the template is
passed through unchanged, so use the selected C compiler's explicit operand modifiers.

`%V` is the only operand modifier that omits the `%` prefix, and it prints the compilation
target's native register: 64 bits for 64-bit machine code and 32 bits for 32-bit machine code,
including when `-m32` overrides an explicit architecture. This is independent of the architecture
declared on the assembly block. For instructions whose register operands must have the same width,
V rejects a named operand combined with an explicit hard register of a different width. For
example, in a 64-bit build, `mov eax, some_value` would reach the assembler as `mov eax, rcx`, so V
rejects it at compile time. Named operands may still use narrower V types for operations that
preserve their low-width result, such as an alias-only `add` whose flags are not observed later in
the block. V rejects narrower operands where the instruction meaning changes with width, including
shifts, rotates, implicit multiply and divide, bit counts, bit tests, byte swaps, and CRC32 sources.
It also rejects narrower signed operands of `cmp` and `test`, and narrow arithmetic when a later
instruction observes its flags. Named operands cannot be sources of `movsx`, `movsxd`, or `movzx`.
Addressed sources of `movsx` and `movzx` are also rejected because structured assembly cannot
specify their data width. Named shift counts are not supported because the `r` constraint cannot
select `cl`. Effective addresses cannot contain three register operands, and signed address
components must have the target's native width. Use a `raw intel` block to pick operand widths
explicitly with `%k`, `%w` and related modifiers.

The `raw` and `intel` modifiers affect GNU-style inline assembly emitted by the C backend. MSVC
does not support this form of inline assembly on 64-bit targets, and individual instructions or
constraints can still depend on the selected C compiler and target architecture.

When V builds a binary with `-cc msvc`, it stops with an error at the first inline assembly block
that the program uses. Guard such a block with `$if !msvc`.

## Whole-function assembly

Use an external assembly source when a kernel needs its own prologue, epilogue, stack frame, or
`call` instructions. Keep the source and the object path together, then expose the ABI entry point
to V with a C declaration:

```v ignore
#flag @VMODROOT/vlib/v/slow_tests/assembly/util/v_sha256_block.o

@[c_extern]
fn C.v_sha256_block(&u32, &u8)
```

When the object is missing or stale, the C backend can compile a matching `.S` source beside it;
an existing `.o` can be distributed instead. The assembly function must follow the target C ABI,
including argument registers, callee-saved registers, stack alignment, and symbol naming. Keep
separate source files or prebuilt objects for targets with different ABIs. GNU `.S` fixtures need
a GNU-compatible compiler; MSVC users should provide a MASM-compatible `.obj` or guard the V
wrapper for other compilers.

The worked example
[asm_external_sha256_test.amd64.v](https://github.com/vlang/v/tree/master/vlib/v/slow_tests/assembly/asm_external_sha256_test.amd64.v)
links a whole-function SHA-256 compression kernel from pure V.

For more examples, see
[vlib/v/slow_tests/assembly/asm_test.amd64.v](https://github.com/vlang/v/tree/master/vlib/v/slow_tests/assembly/asm_test.amd64.v)

## Hot code reloading

The recommended way to iterate on a running program is `v watch`,
which rebuilds and re-runs it whenever one of its `.v` files changes:

```bash
v watch run message.v
```

For veb web apps, `v watch` goes further and refreshes the browser for
you. Run the app with the `veb_livereload` define:

```bash
v watch -d veb_livereload run .
```

Stylesheet changes are applied in place; page or template edits update
the browser while preserving scroll position, focus, and typed form
values. The page shows a notice while the app is rebuilding (hide it
with `-d veb_livereload_no_toast`), and setups without server-sent
events can poll instead (`-d veb_livereload_polling`, with
`-d veb_livereload_poll_ms=500`), with backoff while the app restarts
(`-d veb_livereload_retry_max_ms=1000`). See the
[veb README](https://github.com/vlang/v/tree/master/vlib/veb/README.md#quick-start)
for the full list of options.

### Per-function reloading with `@[live]`

Note: `@[live]` reloading currently has no effect with the default
compiler (see [vlang/v#30198](https://github.com/vlang/v/issues/30198));
use `v watch`, described above, to rebuild and restart the program.
Restarting the program also resets its runtime state.
The following example and commands describe the per-function mechanism.

```v live
module main

import time

@[live]
fn print_message() {
	println('Hello! Modify this message while the program is running.')
}

fn main() {
	for {
		print_message()
		time.sleep(500 * time.millisecond)
	}
}
```

Build this example with `v -live message.v`.

You can also run this example with `v -live run message.v`.
Make sure that in command you use a path to a V's file,
**not** a path to a folder (like `v -live run .`) -
in that case you need to modify content of a folder (add new file, for example),
because changes in *message.v* will have no effect.

Functions that you want to be reloaded must have `@[live]` attribute
before their definition.

Right now it's not possible to modify types while the program is running.

### Native backend reloading (experimental, macOS ARM64)

On macOS ARM64, `@[live]` functions can also be reloaded by patching
the running binary instead of loading a shared library. Build with
`-b arm64`; calls to `@[live]` functions go through a pointer that
the reloader updates with freshly compiled machine code. Reload checks run in
loops in `main`; changes are installed before the next iteration. Published code
pages remain executable so saved function pointers continue to work. Failed
rebuilds keep the old function and are retried on the next check.
Each file containing `@[live]` functions is watched with its own modification time,
so editing another live source file also triggers a reload.

```bash
v -b arm64 run native_counter.v
```

Single functions can be extracted as raw machine code with `-hot-fn`:

```bash
v -b arm64 -hot-fn next_value -o next_value.bin native_counter.v
```

Extraction omits program startup and thread-local initialization.
Only self-contained `@[live]` functions are supported for now: functions
needing address fixups (calls, string literals, globals) are rejected at
extract time instead of emitting silently broken machine code.
`examples/hot_reload/message.v` is therefore not supported by the native
path (its live function calls other functions and prints strings); it
remains an example for the C shared-library workflow.

Linux ARM64 output is experimental and supports executable linking with a Linux ARM64
toolchain, as well as relocatable objects (`v -b arm64 -os linux -o program.o program.v`).
Native live reloading on Linux is not yet supported.

More examples, including a graphical application:
[github.com/vlang/v/tree/master/examples/hot_reload](https://github.com/vlang/v/tree/master/examples/hot_reload).

### About keeping states in hot reloading functions with v -live run
V's hot code reloading relies on marking the functions that you want to reload with `@[live]`,
then compiling a shared library of these `@[live]` functions, and then
your v program loads that shared library at runtime.

V (with the -live option) starts a new thread, that monitors the source files for changes,
and when it detects modifications, it recompiles the shared library, and reloads it at runtime,
so that new calls to those @[live] functions will be made to the newly loaded library.

It keeps all the accumulated state (from locals outside the @[live] functions,
from heap variables and from globals), allowing to tweak the code in the merged functions quickly.

When there are more substantial changes (to data structures, or to functions that were not marked),
you will have to restart the running app manually.

## Cross-platform shell scripts in V

V can be used as an alternative to Bash to write deployment scripts, build scripts, etc.

The advantage of using V for this, is the simplicity and predictability of the language, and
cross-platform support. "V scripts" run on Unix-like systems, as well as on Windows.

To use V's script mode, save your source file with the `.vsh` file extension.
It will make all functions in the `os` module global (so that you can use `mkdir()` instead
of `os.mkdir()`, for example).
Array methods work on unwrapped results of these calls, for example
`ls(path)!.filter(it.ends_with('.v'))`.

V also knows to compile & run `.vsh` files immediately, so you do not need a separate
step to compile them. V will also recompile an executable, produced by a `.vsh` file,
*only when it is older than the .vsh source file*, i.e. runs after the first one, will
be faster, since there is no need for a re-compilation of a script, that has not been changed.

An example `deploy.vsh`:

```v oksyntax
#!/usr/bin/env -S v

// Note: The shebang line above, associates the .vsh file to V on Unix-like systems,
// so it can be run just by specifying the path to the .vsh file, once it's made
// executable, using `chmod +x deploy.vsh`, i.e. after that chmod command, you can
// run the .vsh script, by just typing its name/path like this: `./deploy.vsh`

// print command then execute it
fn sh(cmd string) {
	println('❯ ${cmd}')
	print(execute_or_exit(cmd).output)
}

// Remove if build/ exits, ignore any errors if it doesn't
rmdir_all('build') or {}

// Create build/, never fails as build/ does not exist
mkdir('build')!

// Move *.v files to build/
result := execute('mv *.v build/')
if result.exit_code != 0 {
	println(result.output)
}

sh('ls')

// Similar to:
// files := ls('.')!
// mut count := 0
// if files.len > 0 {
//     for file in files {
//         if file.ends_with('.v') {
//              mv(file, 'build/') or {
//                  println('err: ${err}')
//                  return
//              }
//         }
//         count++
//     }
// }
// if count == 0 {
//     println('No files')
// }
```

Now you can either compile this like a normal V program and get an executable you can deploy and run
anywhere:
`v -skip-running deploy.vsh && ./deploy`

Or run it like a traditional Bash script:
`v run deploy.vsh` (or simply just `v deploy.vsh`)

On Unix-like platforms, the file can be run directly after making it executable using `chmod +x`:
`./deploy.vsh`

## Vsh scripts with no extension

Whilst V does normally not allow vsh scripts without the designated file extension, there is a way
to circumvent this rule and have a file with a fully custom name and shebang. Whilst this feature
exists it is only recommended for specific usecases like scripts that will be put in the path and
should **not** be used for things like build or deploy scripts. To access this feature start the
file with `#!/usr/bin/env -S v -raw-vsh-tmp-prefix tmp` where `tmp` is the prefix for
the built executable. This will run in crun mode so it will only rebuild if changes to the script
were made and keep the binary as `tmp.<scriptfilename>`. **Caution**: if this filename already
exists the file will be overridden. If you want to rebuild each time and not keep this binary
instead use `#!/usr/bin/env -S v -raw-vsh-tmp-prefix tmp run`.

Note: there is a small shell script `cmd/tools/vrun`, that can be useful for systems, that have an
env program (`/usr/bin/env`), that still does not support an `-S` option (like BusyBox and OpenBSD).
See https://github.com/vlang/v/blob/master/cmd/tools/vrun for more details.

## Source locations in generated code

A compiler that translates another language to V can mark the V code that it generates with
`#line` directives, like in C, so that V reports locations in the original source.
The source line after `#line N "file"` is line `N` of `file`, and the lines after it count up
from there, until the next directive. `#line N` keeps the current file. A directive must be on
a line of its own, at the top level of a file or between the statements of a function.

```v
fn main() {
	#line 42 "src/app.zbr"
	x := 6 * 7
	#line 43
	println(x)
}
```

V then uses these locations:
- in compiler errors, warnings and notices. The source excerpt under a message comes from
  the named file, if V can read it; otherwise it is the generated V line, numbered as the
  line in the named file. Columns are always those of the generated V line.
- in the locations that are compiled into the program: failed `assert`s, `dump()`,
  `@FILE`, `@LINE`, `@FILE_LINE`, `@LOCATION`, and panics of `-g` builds.
- in the `#line` directives of the C code that `-g` generates, so debuggers and
  native backtraces show the original source.
- in the line counts of `-coverage`.

Unlike in C, a directive in a `$if` branch that is not compiled still applies to the lines after
it. A relative file name is relative to the directory that V runs in. `@DIR`, `@VMODROOT` and
`$embed_file()` still refer to the generated `.v` file, since they locate files on disk.
