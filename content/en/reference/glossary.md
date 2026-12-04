+++
title = "Glossary"
+++

# Glossary

The words used in V's documentation, in alphabetical order, each with a link to where it is
explained.

**Array.** An ordered list of values of the same type, such as `[]int`. It grows with `<<`.
See [Arrays](../language/v-types.md#arrays).

**Attribute.** A note in `@[...]` above a declaration that changes how V treats it, such as
`@[required]` on a field or `@['/todos'; get]` on a veb route.
See [Attributes](../language/attributes.md).

**Autofree.** An experimental mode (`-autofree`) in which the compiler inserts the code that
frees memory, instead of the garbage collector.
See [Memory management](../advanced/memory-management.md).

**Backend.** The part of the compiler that produces the final code. The main one produces C;
others produce JavaScript, WebAssembly or machine code directly (`-b`).

**C interop.** Calling C functions and using C types from V, with `C.name`.
See [V and C](../advanced/v-and-c.md).

**Channel.** A typed queue (`chan int`) used to pass values between threads safely.
See [Concurrency](../language/concurrency.md).

**Checker.** The step of the compiler that checks types, mutability and names, and produces most
error messages. See [Compiler errors](compiler-errors.md).

**Closure.** An anonymous function that captures variables from where it was created, listed in
`[]`: `fn [x] () { println(x) }`. See [Closures](../language/functions-2.md#closures).

**Comptime.** Code that runs while compiling, written with `$`: `$if`, `$for`, `$embed_file`.
See [Conditional compilation](../language/conditional-compilation.md).

**Embedding.** Putting one struct inside another without a field name, so that its fields and
methods are available directly. See [Embedded structs](../language/structs.md#embedded-structs).

**Enum.** A type with a fixed set of named values, such as `enum Color { red green }`.
See [Enums](../language/type-declarations.md#enums).

**Garbage collector (GC).** The part of the runtime that frees memory that is no longer used.
On by default; `-gc none` turns it off. See [Memory management](../advanced/memory-management.md).

**Generics.** Functions and types that work with any type, written with `[T]`:
`fn first[T](a []T) T`. See [Generics](../language/type-declarations.md#generics).

**Hot code reloading.** Seeing a change in a running program without rebuilding it by hand.
Today `v watch run .` rebuilds and restarts the program when a file changes.
See [Hot code reloading](../language/other-v-features.md#hot-code-reloading).

**Immutable.** That cannot be changed. In V, variables, arguments and fields are immutable
unless they are marked `mut`.

**Interface.** A type defined by the methods (and fields) a value must have. A type implements
an interface just by having them. See [Interfaces](../language/type-declarations.md#interfaces).

**Map.** A collection of key-value pairs, such as `map[string]int`.
See [Maps](../language/v-types.md#maps).

**Module.** A folder of `.v` files that share a `module` name and are imported together.
See [Modules](../language/modules.md).

**`mut`.** The keyword that makes a variable, argument, receiver or field changeable.

**Option (`?T`).** A type that holds either a value of `T` or `none`. Used when a value may be
missing. See
[Options and results](../language/type-declarations.md#optionresult-types-and-error-handling).

**ORM.** The `sql db { ... }` syntax that reads and writes database tables as V structs.
See [ORM and SQLite](../guides/orm-sqlite.md).

**Package.** A module (or a set of them) with a `v.mod` file, shared through VPM or git.
See [Package management](../tools/package-management.md).

**`pub`.** The keyword that makes a function, type, constant or field visible outside its module.
See [Symbol visibility](../language/symbol-visibility.md).

**Receiver.** The value a method is called on, written before the method name:
`fn (u User) name() string`. `mut` in the receiver lets the method change it.

**Reference (`&T`).** A pointer to a value of type `T`, which can never be `nil` in safe code.
See [References](../language/references.md).

**Result (`!T`).** A type that holds either a value of `T` or an error. Used when an operation
can fail. See
[Options and results](../language/type-declarations.md#optionresult-types-and-error-handling).

**Shadowing.** Declaring in an inner block a variable with the same name as an outer one.
V does not allow it.

**`shared`.** A variable shared between threads; reading and writing it need `rlock` and `lock`.
See [Concurrency](../language/concurrency.md).

**Slice.** A part of an array, `a[1..3]`. See [Array slices](../language/v-types.md#array-slices).

**`spawn`.** Starts a function in a new thread. See [Concurrency](../language/concurrency.md).

**Struct.** A type that groups named fields, and to which methods are attached.
See [Structs](../language/structs.md).

**Sum type.** A type whose value is one of several types: `type Shape = Circle | Square`.
`match` and `is` tell which one. See [Sum types](../language/type-declarations.md#sum-types).

**TCC.** The Tiny C Compiler, which V uses by default to build fast during development.
`-prod` uses an optimizing C compiler instead.

**`unsafe`.** A block where V allows what it normally forbids, such as `nil` and pointer
arithmetic. See [Memory-unsafe code](../advanced/memory-unsafe-code.md).

**`v.mod`.** The file that marks the root of a project or package and describes it: name,
version, dependencies.

**vfmt.** The formatter, run as `v fmt`. It gives all V code the same layout.

**VPM.** The V package registry, <https://vpm.vlang.io/>, used by `v install`.

**`vet`.** `v vet`, the tool that reports style and documentation problems.
See [Effective V](../style/effective-v.md).

**`veb`.** V's web framework. See [A JSON API with veb](../guides/web-api-with-veb.md).
