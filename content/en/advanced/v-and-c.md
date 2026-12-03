+++
title = "V and C"
source = "docs.md#v-and-c"
source_hash = "d7f53712cc0ed945"
+++

# V and C

The basic mapping between C and V types is described in
[C and V Type Interoperability](https://github.com/vlang/v/blob/master/doc/c_and_v_type_interoperability.md).

## Calling C from V

V currently does not have a parser for C code. That means that even
though it allows you to `#include` existing C header and source files,
it will not know anything about the declarations in them. The `#include`
statement will only appear in the generated C code, to be used by the
C compiler backend itself.

**Example of #include**
```v oksyntax
#include <stdio.h>
```
After this statement, V will *not* know anything about the functions and
structs declared in `stdio.h`, but if you try to compile the .v file,
it will add the include in the generated C code, so that if that header file
is missing, you will get a C error (you will not in this specific case, if you
have a proper C compiler setup, since `<stdio.h>` is part of the
standard C library).

To overcome that limitation (that V does not have a C parser), V needs you to
redeclare the C functions and structs, on the V side, in your `.c.v` files.
V functions can share names such as `mktemp` and `truncate` with C library functions.
Use the `C.` prefix to refer to the C function.
Note that such redeclarations only need to have enough details about the
functions/structs that you want to use.
Note also that they *do not have* to be complete, unlike the ones in the .h files.

Compatible `fn C.` redeclarations in different modules retain each module's own return type.
For example, declaring a C pointer return as `&u8` in one module and `voidptr` in another
keeps pointer arithmetic in the first module independent of import order. Calls without a local
or imported declaration use the builtin declaration when one is available.

A C function receiving the address of a local can change its value. Subsequent expressions
read that value even when the V binding was declared without `mut`.

Parameter names in `C.` function declarations may start with uppercase letters, as in C headers.
The lowercase naming rule still applies to parameters of ordinary V functions.

Fields of a C struct returned by value can be accessed directly on the call, for example
`C.get_point(5).row`, without first assigning the result to a variable.


An escaped C field name such as `@type` also matches a binding declared with the plain name `type`.
An exact escaped V field takes precedence, including fields promoted from embedded structs.
The C keyword fallback follows the C field's owning embed for both its type and its storage.

**C. struct redeclarations**
For example, if a struct has 3 fields on the C side, but you want to only
refer to 1 of them, you can declare it like this:

**Example of C struct redeclaration**

On macOS, an `#include` or `#import` of `<Cocoa/Cocoa.h>`, `<AppKit/AppKit.h>` or
`<AppKit/NSFont.h>` makes an opaque `C.NSFont` declaration refer to Cocoa's Objective-C class.

```v oksyntax
struct C.NameOfTheStruct {
	a_field int
}
```
Another feature, that is very frequently needed for C interoperability,
is the `@[typedef]` attribute. It is used for marking `C.` structs,
that are defined with `typedef struct SomeName { ..... } TypeName;` in the C headers.

For that case, you will have to write something like this in your .c.v file:
```v oksyntax
@[typedef]
pub struct C.TypeName {
}
```
Note that the name of the `C.` struct in V, is the one *after* the `struct SomeName {...}`.
This attribute is also required for anonymous C typedefs such as
`typedef struct { int x; } Foo;`. V does not infer typedef declarations by scanning
headers included with `#include` or `#insert`. Native header dependency tracking
and declaration ownership belong to the C compiler. A build whose own code
includes or inserts a C header or source that is not shipped with V, uses
`#pkgconfig`, or whose C flags name native files or include directories outside
the V installation, bypasses the V module-object and whole-program caches, and
`v crun` or a `.vsh` script rebuilds it on every run. System headers
(`#include <...>`) and declaration-only headers shipped with V keep the caches
enabled. A module shipped with V that compiles a C source, or the implementation
of a single-header library, into the program (as `gg`, `sokol`, `compress.szip`
and `compress.zstd` do) makes the build bypass the caches too, but `v crun` still
reuses its executable while none of its inputs change.
If a header needs Objective-C syntax, select the language with `#flag -x objective-c`;
V does not infer the language from header contents.

**Passing C structs by value**

A V `struct Foo` and a C `struct Foo` are distinct types, even when their fields match.
For a C function that takes or returns a struct by value, redeclare the native type with
`struct C.Foo`. If the header defines a typedef, also use `@[typedef]`.
A public type alias can expose it under a V module name:

```v oksyntax
module native

#include "native.h"

@[typedef]
pub struct C.CallbackInfo {
pub:
	callback fn (voidptr) = unsafe { nil }
	userdata voidptr
}

pub type CallbackInfo = C.CallbackInfo

fn C.request(info C.CallbackInfo)

// request passes the native callback-info value to C.
pub fn request(info CallbackInfo) {
	C.request(info)
}
```

Callers can then use `native.CallbackInfo{callback: on_ready, userdata: data}`.
The alias preserves the native type's identity; casting a separately declared V struct
to its own V type does not convert it to the native C type.
Use the exact C field names in the redeclaration and initializer, including camel case.
Apply the same rule to nested structs, structs passed to callbacks, and returned structs.
For example, a WebGPU binding needs native declarations for `WGPURequestAdapterCallbackInfo`,
`WGPUStringView`, and `WGPUFuture`, rather than separate V structs with those names.
Keep the field types consistent with the header too: C `size_t` corresponds to V `uint`,
while C `int` corresponds to V `i32`.

**C. function redeclarations**
The situation is similar for `C.` functions. If you are going to call just 1 function in a
library, but its .h header declares dozens of them, you will only need to declare that single
function, for example:

**Example of C function redeclaration**
```v oksyntax
fn C.name_of_the_C_function(param1 int, const_param2 &char, param3 f32) f64
```
... and then later, you will be able to call the same way you would V function:
```v oksyntax
f := C.name_of_the_C_function(123, c'here is some C style string', 1.23)
dump(f)
```

A fixed-array parameter in a `C.` declaration follows C's pointer adjustment:
`fn C.load_matrix(values [16]f32)` accepts a matching `&f32` or `voidptr`, including
a dynamic array's `.data`. Ordinary V fixed-array parameters still require array values.
Typed pointers must use the C element representation. For a C `int` array declared as
`fn C.sum(values [2]int) int`, use `i32` storage such as `values := [i32(10), 20]` and
pass `&values[0]`; V's platform-width `int` storage is incompatible on 64-bit targets.
Pointer constants such as `C.NULL` and `C.INVALID_HANDLE_VALUE` retain their pointer type
in assignments and comparisons.

Ordinary V identifiers such as `near`, `far`, `pascal`, `cdecl`, `min`, and `max` can also be
used when compiling for Windows. The C backend escapes these names to avoid Windows header
macros, including in functions, local variables, and struct fields. Explicit `C.` references
retain their original C names.
TinyCC also supports explicitly aligned local structs on Windows through its `alloca` intrinsic.
V identifiers named `alloca` are escaped so they cannot shadow this intrinsic.

C globals can be exposed on the V side too. Use `@[c_extern] __global name C.Type`
when you want to redeclare an external symbol explicitly, or
`@[c_extern] __global const name C.Type` for an external `extern const` symbol.
Externally owned globals, including fixed arrays, retain the initial values supplied by native code.
V does not allocate their storage or apply V default initializers to them.
When the type already comes from the V context, direct references like
`buffer = C.buffer` and `[4]u8(C.buffer)` can be used as well.

**Example of using a C function from stdio, by redeclaring it on the V side**
```v
#include <stdio.h>

// int dprintf(int fd, const char *format, ...)
fn C.dprintf(fd int, const_format &char, ...voidptr) int

value := 12345
x := C.dprintf(0, c'Hello world, value: %d\n', value)
dump(x)
```

If your C backend compiler is properly setup, you should see something like this, when you try
to run it:
```console
#0 10:42:32 /v/examples> v run a.v
Hello world, value: 12345
[a.v:8] x: 26
#0 10:42:33 /v/examples>
```

Note, that the C function redeclarations look very similar to the V ones, with some differences:
1) They lack a body (they are defined on the C side) .
2) Their names start with `C.` .
3) Their names can have capital letters (unlike V ones, that are required to use snake_case) .

Note also the second parameter `const char *format`, which was redeclared as `const_format &char` .
The `const_` prefix in that redeclaration may seem arbitrary, but it is important, if you want
to compile your code with `-cstrict` or thirdparty C static analysis tools. V currently does not
have another way to express that this parameter is a const (this will probably change in V 1.0).

The `const_` convention also applies to C callback function types and aliases. For example,
`type NativeCallback = fn (const_buf &u8, len int) int` retains the const buffer qualifier.
When you pass a V function by name to a `fn C.` callback parameter, V adapts its parameter
and return types to the C ABI.

For some C functions, that use variadics (`...`) as parameters, V supports a special syntax for
the parameters - `...voidptr`, that is not available for ordinary V functions (V's variadics are
*required* to have the same exact type). Usually those are functions of the printf/scanf family
i.e for `printf`, `fprintf`, `scanf`, `sscanf`, etc, and other formatting/parsing/logging
functions.

**Example**

```v
#flag freebsd -I/usr/local/include -L/usr/local/lib

// Use the system SQLite when there is one; otherwise build the amalgamation that
// `v vlib/db/sqlite/install_thirdparty_sqlite.vsh` downloads, like `db.sqlite` does.
$if $pkgconfig('sqlite3') {
	#pkgconfig sqlite3
} $else $if darwin {
	#flag -lsqlite3
} $else {
	#flag -I @VEXEROOT/thirdparty/sqlite
	$if tinyc {
		#flag -DSQLITE_DISABLE_INTRINSIC
	}
	$if windows {
		#flag @VEXEROOT/thirdparty/sqlite/sqlite3.o
	} $else {
		#flag @VEXEROOT/thirdparty/sqlite/sqlite3.c
		#flag -lm
	}
}

#include "sqlite3.h" # Run: v vlib/db/sqlite/install_thirdparty_sqlite.vsh
// See also the example from https://www.sqlite.org/quickstart.html
pub struct C.sqlite3 {
}

pub struct C.sqlite3_stmt {
}

type FnSqlite3Callback = fn (voidptr, int, &&char, &&char) int

fn C.sqlite3_open(&char, &&C.sqlite3) int

fn C.sqlite3_close(&C.sqlite3) int

fn C.sqlite3_column_int(stmt &C.sqlite3_stmt, n int) int

// ... you can also just define the type of parameter and leave out the C. prefix

fn C.sqlite3_prepare_v2(&C.sqlite3, &char, int, &&C.sqlite3_stmt, &&char) int

fn C.sqlite3_step(&C.sqlite3_stmt)

fn C.sqlite3_finalize(&C.sqlite3_stmt)

fn C.sqlite3_exec(db &C.sqlite3, query &char, cb FnSqlite3Callback, cb_arg voidptr, emsg &&char) int

fn C.sqlite3_free(voidptr)

fn my_callback(arg voidptr, howmany int, cvalues &&char, cnames &&char) int {
	unsafe {
		for i in 0 .. howmany {
			print('| ${cstring_to_vstring(cnames[i])}: ${cstring_to_vstring(cvalues[i]):20} ')
		}
	}
	println('|')
	return 0
}

fn main() {
	db := &C.sqlite3(unsafe { nil }) // this means `sqlite3* db = 0`
	// passing a string literal to a C function call results in a C string, not a V string
	C.sqlite3_open(c'users.db', &db)
	// C.sqlite3_open(db_path.str, &db)
	query := 'select count(*) from users'
	stmt := &C.sqlite3_stmt(unsafe { nil })
	// Note: You can also use the `.str` field of a V string,
	// to get its C style zero terminated representation
	C.sqlite3_prepare_v2(db, &char(query.str), -1, &stmt, 0)
	C.sqlite3_step(stmt)
	nr_users := C.sqlite3_column_int(stmt, 0)
	C.sqlite3_finalize(stmt)
	println('There are ${nr_users} users in the database.')

	error_msg := &char(unsafe { nil })
	query_all_users := 'select * from users'
	rc := C.sqlite3_exec(db, &char(query_all_users.str), my_callback, voidptr(7), &error_msg)
	if rc != C.SQLITE_OK {
		eprintln(unsafe { cstring_to_vstring(error_msg) })
		C.sqlite3_free(error_msg)
	}
	C.sqlite3_close(db)
}
```

## Calling V from C

Since V can compile to C, calling V code from C is very easy, once you know how.

Use `v -o file.c your_file.v` to generate a C file, corresponding to the V code.

Use `v -o file.o your_file.v` to generate an object file for a later link. Production object
builds keep machine code instead of automatically enabling LTO. On Windows, `-cc msvc` stages
a `.obj` file and moves it to the requested output path, including a `.o` path.

More details in [call_v_from_c example](../examples/call_v_from_c).

## Passing C compilation flags

Use `-dump-c-flags file.txt` to inspect the selected C compiler's flags, one argument per line;
value-taking flags stay on the line of their value, like `-I "/path"`.
Use `-dump-c-flags -` for standard output. Monolithic bundled TCC builds share this flag plan
with their actual command, including `-cstrict` warning options.
On macOS, both the dump and TCC command resolve framework flags to their framework link files.

Add `#flag` directives to the top of your V files to provide C compilation flags like:

- `-I` for adding C include files search paths
- `-l` for adding C library names that you want to get linked
- `-L` for adding C library files search paths
- `-D` for setting compile time variables

You can pass a local source file with `#flag "@VMODROOT/my_test_cshim.c"`.
Lowercase `.c` sources compile as C; uppercase `.C`, `.cc`, and `.cpp` sources compile as C++.
An explicit `#flag -x c` or `#flag -x c++`, including the joined forms `-xc` and `-xc++`,
overrides the filename's language until `#flag -x none` restores inference from the filename.
Both spellings also select the matching native compilation standard and runtime libraries,
including when a `.o` flag compiles an adjacent source into the object cache.

Native C sources and object files from `#flag` are linked before the libraries from
all modules, including imported modules. Library flags retain their relative order.
Explicit `-x` language settings remain attached to native inputs when they are reordered.
The final language setting also applies to sources passed later through `-ldflags`.

You can also use `#flag` directives, to link to static C libraries, which
will be added last (note the .a suffix):
```v oksyntax
#flag /path/to/ffi.a
```
When a module links a library by a path ending in `.a`, `.so`, `.dylib`, or `.lib`,
V emits prototypes for its `fn C.` declarations if the module includes no C headers.
When the module includes a header, the header supplies those declarations instead.

If you need to reverse the order (prepend the library in the libs section of the
C compilation line, before other libs), use:
```v oksyntax
#flag /path/to/ffi.a@START_LIBS
#flag -lffi@START_LIBS
```

You can (optionally) use different flags for different targets.
Every OS listed in [Compile time code](../language/conditional-compilation.md#compile-time-code) is supported as flags.

> [!NOTE]
> Each flag must go on its own line (for now)

```v oksyntax
#flag linux -lsdl2
#flag linux -Ivig
#flag linux -DCIMGUI_DEFINE_ENUMS_AND_STRUCTS=1
#flag linux -DIMGUI_DISABLE_OBSOLETE_FUNCTIONS=1
#flag linux -DIMGUI_IMPL_API=
```

In the console build command, you can use:

* `-cc` to change the default C backend compiler.
* `-cflags` to pass custom flags to the backend C compiler (passed before other C options).
* `-ldflags` to pass custom flags to the backend C linker (passed after every other C option).
* `-parallel-cc` to compile generated C units concurrently with a compatible C compiler.
* For example: `-cc gcc-9 -cflags -fsanitize=thread`.

Parallel C builds keep the signal-handler runtime and its saved signal actions in one unit.
Module-cache builds keep that runtime in the program prefix; cached objects use its declarations.
Exports in builds without a V `main` also share one guarded runtime initializer across
cached modules, including the backtrace stubs used on musl systems.
Native headers that cannot safely share state across units use a single compilation unit.
The Windows stack overflow reporter supports parallel C compilation.

To select C23 with a compiler that supports it, use
`v -cc gcc -cflags '-std=gnu23' program.v`. Generated C uses the standard boolean keywords
in C23 and supplies compatibility definitions for older C dialects.

You can define a `VFLAGS` environment variable in your terminal to store your `-cc`
and `-cflags` settings, rather than including them in the build command each time.

## #pkgconfig

Add `#pkgconfig` directives to tell the compiler which modules should be used for compiling
and linking using the pkg-config files provided by the respective dependencies.

Resolving the directive runs the `pkg-config` command, so that command has to be installed and has
to succeed. When it fails — it is not installed, the package is unknown, a dependency does not
resolve — the default C generator contributes no flag at all for that directive, and reports
nothing. If the flags it would have supplied are needed and come from nowhere else, the build then
fails further along, on a header the compiler cannot find or on a symbol the linker cannot resolve.

A `#pkgconfig` directive is therefore best guarded, so that the program still names its flags when
resolution fails. This is what the standard library modules that bind an external library do.

If no flags are passed it will add `--cflags` and `--libs` to pkgconfig (not to V).
In other words, both lines below do the same:

```v oksyntax
#pkgconfig r_core
#pkgconfig --cflags --libs r_core
```

The `.pc` files are looked up in pkg-config's own default paths, the user can add extra paths by
using the `PKG_CONFIG_PATH` environment variable. Multiple modules can be passed.

To check the existence of a pkg-config use `$pkgconfig('pkg')` as a compile time "if" condition to
check if a pkg-config exists. If it exists the branch will be created. Use `$else` or `$else $if`
to handle other cases.

```v ignore
$if $pkgconfig('mysqlclient') {
	#pkgconfig mysqlclient
} $else $if $pkgconfig('mariadb') {
	#pkgconfig mariadb
}
```

The condition runs the same command, so it reports every package as absent when `pkg-config` is
missing. That is what makes it a usable guard: when the command cannot run, or the probe for a
package fails, the `$else` branch is taken and can supply fallback flags.

`vlib/db/sqlite/sqlite.c.v` guards its directive that way, naming the flags itself when `sqlite3`
does not resolve (abridged here, it has a `windows` branch too):

```v ignore
$if $pkgconfig('sqlite3') {
	#pkgconfig sqlite3
	#include "sqlite3.h"
} $else $if darwin {
	// macOS ships libsqlite3, so do not require a separately downloaded amalgamation.
	#flag darwin -lsqlite3
} $else {
	#flag -I@VEXEROOT/thirdparty/sqlite
	#include "sqlite3.h"
	#flag @VEXEROOT/thirdparty/sqlite/sqlite3.c
}
```

When a directive names several packages, probe them all. A guard on one of them still enters the
directive when another is the one missing, and loses the flags there.

## Including C code

You can also include C code directly in your V module.
For example, let's say that your C code is located in a folder named 'c' inside your module folder.
Then:

* Put a v.mod file inside the toplevel folder of your module (if you
  created your module with `v new` you already have v.mod file). For example:

```v ignore
Module {
	name: 'mymodule',
	description: 'My nice module wraps a simple C library.',
	version: '0.0.1'
	dependencies: []
}
```

* Add these lines to the top of your module:

```v oksyntax
#flag -I @VMODROOT/c
#flag @VMODROOT/c/implementation.o
#include "header.h"
```

> [!NOTE]
> @VMODROOT will be replaced by V with the *nearest parent folder,
> where there is a v.mod file*.
> Any .v file beside or below the folder where the v.mod file is,
> can use `#flag @VMODROOT/abc` to refer to this folder.
> The @VMODROOT folder is also *prepended* to the module lookup path,
> so you can *import* other modules under your @VMODROOT, by just naming them.

The instructions above will make V look for an compiled .o file in
your module `folder/c/implementation.o`.
If V finds it, the .o file will get linked to the main executable, that used the module.
If it does not find it, V assumes that there is a `@VMODROOT/c/implementation.c` file,
and tries to compile it to a .o file, then will use that.

This allows you to have C code, that is contained in a V module, so that its distribution is easier.
You can see a complete minimal example for using C code in a V wrapper module here:
[project_with_c_code](https://github.com/vlang/v/tree/master/vlib/v/tests/project_with_c_code).
Another example, demonstrating passing structs from C to V and back again:
[interoperate between C to V to C](https://github.com/vlang/v/tree/master/vlib/v/tests/project_with_c_code_2).

V functions in the `main` module named `near`, `far`, `pascal`, or `cdecl` use reserved C names
to avoid macros defined by Windows headers. Direct calls and function values use the same names.
These remain distinct from V functions named `main__near`, `main__far`, `main__pascal`,
or `main__cdecl`.
Declarations in the `C` namespace retain their C names.

## C types

V methods declared on a C struct can be called through imported fields and local copies of that
struct. The method retains the visibility of its declaring V module.
Calls see methods from directly imported modules by their full module path.
If a V alias of that C struct declares the same method, calls on the alias use its own method.

C-backed struct aliases can also initialize constants, including when compiling with MSVC.
A public V alias of a C struct can be initialized from another module without making the
underlying C declaration public. Private alias names retain their usual visibility restrictions.

Ordinary zero terminated C strings can be converted to V strings with
`unsafe { &char(cstring).vstring() }` or if you know their length already with
`unsafe { &char(cstring).vstring_with_len(len) }`.

> [!NOTE]
> The `.vstring()` and `.vstring_with_len()` methods do NOT create a copy of the `cstring`,
> so you should NOT free it after calling the method `.vstring()`.
> If you need to make a copy of the C string (some libc APIs like `getenv` pretty much require that,
> since they return pointers to internal libc memory), you can use `cstring_to_vstring(cstring)`.

On Windows, C APIs often return so called `wide` strings (UTF-16 encoding).
These can be converted to V strings with `string_from_wide(&u16(cwidestring))` .

V has these types for easier interoperability with C:

- `voidptr` for C's `void*`,
- `&u8` for C's `byte*` and
- `&char` for C's `char*`.
- `&&char` for C's `char**`

To cast a `voidptr` to a V reference, use `user := &User(user_void_ptr)`.
The cast uses the stored pointer value even when the `voidptr` local's address escapes
and its storage moves to the heap. Taking `&user_void_ptr` still addresses that pointer slot.

Passing `unsafe { nil }` to a pointer parameter passes a null pointer, including pointers to
handles that alias `voidptr`.
Reference results of generic calls also pass the pointer value to `voidptr` parameters.
For example, `isnil(identity[&User](unsafe { nil }))` tests the returned pointer for null.
A mutable block that yields `&T` can pass that pointer to a `mut T` parameter,
including generic functions and functions from imported modules.
Passing a `voidptr` as a `mut T` argument also forwards its pointer to the original storage.
It does not copy or dereference the pointee before calling the function, so the callee can
check a null raw pointer before accessing it. A `mut voidptr` parameter instead receives
the caller's pointer slot and can replace its stored pointer value.

`voidptr` can also be dereferenced into a V struct through casting: `user := User(user_void_ptr)`.

[an example of a module that calls C code from V](https://github.com/vlang/v/blob/master/vlib/v/tests/project_with_c_code/mod1/wrapper.c.v)

## C Declarations

C identifiers are accessed with the `C` prefix similarly to how module-specific
identifiers are accessed. Functions must be redeclared in V before they can be used.
Any C types may be used behind the `C` prefix, but types must be redeclared in V in
order to access type members.
An unreferenced `struct C.Name` declaration does not emit a C struct definition. Include its owning
C header when using a header-defined struct.
Using a C struct in `sizeof` or `__offsetof` references its layout,
even without a value of that type.
Generated optional wrappers, callback aliases, and fixed-array declarations also keep
the C struct layouts they require.

To redeclare complex types, such as in the following C code:

```c
struct SomeCStruct {
	uint8_t implTraits;
	uint16_t memPoolData;
	union {
		struct {
			void* data;
			size_t size;
		};

		DataView view;
	};
};
```

members of sub-data-structures may be directly declared in the containing struct as below:

```v
pub struct C.DataView {}

pub struct C.SomeCStruct {
	implTraits  u8
	memPoolData u16
	// These members are part of sub data structures that can't currently be represented in V.
	// Declaring them directly like this is sufficient for access.
	// union {
	// struct {
	data voidptr
	size uint
	// }
	view C.DataView
	// }
}
```

The existence of the data members is made known to V, and they may be used without
re-creating the original structure exactly.

Alternatively, you may [embed](../language/structs.md#embedded-structs) the sub-data-structures to maintain
a parallel code structure.

## Export to shared library

By default all V functions have the following naming scheme in C: `[module name]__[fn_name]`.

For example, `fn foo() {}` in module `bar` will result in `bar__foo()`.

To use a custom export name, use the `@[export]` attribute:

```
@[export: 'my_custom_c_name']
fn foo() {
}
```

The same `@[export]` attribute exposes a `__global` variable from a shared library,
including builds that hide other symbols by default.

When compiling a Windows DLL with `-shared`, V generates a default `DllMain`
that calls `_vinit_caller()` on `DLL_PROCESS_ATTACH` and `_vcleanup_caller()`
on `DLL_PROCESS_DETACH`.

If you export your own `DllMain`, V will not generate the default one. Call
`C._vinit_caller()` and `C._vcleanup_caller()` from your entry point to keep
the standard V runtime setup and teardown:

```v oksyntax
pub type C.BOOL = int
pub type C.DWORD = u32
pub type C.HINSTANCE = voidptr
pub type C.LPVOID = voidptr

fn C._vinit_caller()
fn C._vcleanup_caller()

@[export: 'DllMain']
pub fn dll_main(hinst C.HINSTANCE, reason C.DWORD, reserved C.LPVOID) C.BOOL {
	_ = hinst
	_ = reserved
	if reason == C.DWORD(1) {
		C._vinit_caller()
	} else if reason == C.DWORD(0) {
		C._vcleanup_caller()
	}
	return C.BOOL(1)
}
```

In the example above, `C.DWORD(1)` is `DLL_PROCESS_ATTACH` and `C.DWORD(0)`
is `DLL_PROCESS_DETACH`.

## Translating C to V

Files marked `@[translated]` retain C storage rules: global declarations and writes through
pointers do not require additional flags or `unsafe` blocks. These rules apply only to those files.
Pointer-returning calls can also receive field assignments.
Pointers to `char`, `i8`, and `u8` of the same pointer depth are interchangeable in translated
assignments, returns, function arguments, and other typed values. Ordinary V files retain their
pointer type checks; calls to C functions also accept these character pointers.

In translated files, fixed arrays decay to pointers to their elements, including when compared
with pointers. Nested array literals retain their full array type in these comparisons.
Their generated C uses nested brace initializers, supported by GCC, Clang, and TinyCC.

Files marked `@[translated]` retain C scalar conversions between numbers, enums, and booleans.
These scalars can be mixed in arithmetic expressions and compound assignments. Integral scalars
can be used in bitwise expressions. Scalar values and pointers, including function pointers,
can serve as conditions. Ordinary V files retain V's type and condition checks, even when
compiled together with translated files.
Conversions to translated `int` use the target C `int` width at assignments, calls, and returns.
Mixed numeric compound assignments use C arithmetic conversions before storing their result.
This includes `rune` as an unsigned 32-bit integer and enums with their declared backing types.

Files marked `@[translated] module ...` also accept expression conditions generated by C2V,
including nested `if` expressions and subtraction of a negative operand. Postfix pointer
updates followed by a dereference assignment on the next line end the current statement,
including compound assignments.
Other arithmetic continues across the newline. A translated `sizeof` recognizes constant
operands even when their declarations appear later in the module.
Only source files selected for the target and compile-time defines contribute declarations.
Lowercase type aliases declared in the same file remain type operands of `sizeof`.
Translated local C variables can be updated without an explicit `mut` declaration.

Code generated by other compilers often needs only V's naming rules relaxed, without the C
semantics above. Mark such a module with `@[generated]` instead:

```v
@[generated]
module main

struct _zbr_ty_Point {
	xPos int
}

fn _zbr_ty_Point.new(xPos int) _zbr_ty_Point {
	return _zbr_ty_Point{
		xPos: xPos
	}
}

fn camelCase(p _zbr_ty_Point) int {
	_value := p.xPos
	return _value + 1
}

fn main() {
	println(camelCase(_zbr_ty_Point.new(41)))
}
```

The attribute has to be put on an explicit `module` line, `module main` included, and it
applies only to the file it is in, so mark every generated file of a module. In such a file,
names of functions, methods, variables, parameters, constants, fields and globals can use
camelCase and start with `_`, and type names do not have to start with a capital letter. Only
type names can start with an uppercase letter, because V relies on that to tell `Type{}` and
`Type(x)` apart from values.

A few names stay invalid, because the generated C code needs them: no name can contain `__`,
type names cannot end with `_`, and other names cannot start with `_` and an uppercase letter,
or consist of `_`, lowercase letters and digits like `_t1`. A type cannot share its name with a
function or constant of its module or with a builtin function, and interfaces cannot have the
fields `_typ` and `_object`. Keywords stay reserved, module names keep the usual rules, and
everything else, including type checks and mutability, works exactly as in ordinary V files.
Casts like `t(x)` to a type whose name starts in lower case work inside its module.

V can translate your C code to human readable V code, and generating V wrappers
on top of C libraries.

C2V currently uses Clang's AST to generate V, so to translate a C file to V
you need to have Clang installed on your machine.
On first use, `v translate` downloads and compiles C2V automatically.

Let's create a simple program `test.c` first:

```c
#include "stdio.h"

int main() {
	for (int i = 0; i < 10; i++) {
		printf("hello world\n");
	}
        return 0;
}
```

Run `v translate test.c`, and V will generate `test.v`:

```v
fn main() {
	for i := 0; i < 10; i++ {
		println('hello world')
	}
}
```

To generate a wrapper on top of a C library use this command:

```bash
v translate wrapper c_code/libsodium/src/libsodium
```

This will generate a directory `libsodium` with a V module.

Example of a C2V generated libsodium wrapper:

https://github.com/vlang/libsodium

<br>

When should you translate C code and when should you simply call C code from V?

If you have well-written, well-tested C code,
then of course you can always simply call this C code from V.

Translating it to V gives you several advantages:

- If you plan to develop that code base, you now have everything in one language,
  which is much safer and easier to develop in than C.
- Cross-compilation becomes a lot easier. You don't have to worry about it at all.
- No more build flags and include files either.

## Working around C issues

In some cases, C interop can be extremely difficult.
One of these such cases is when headers conflict with each other.
For example, V needs to include the Windows header libraries in order for your V binaries to work
seamlessly across all platforms.

However, since the Windows header libraries use extremely generic names such as `Rectangle`,
this will cause a conflict if you wish to use C code that also has a name defined as `Rectangle`.

V defaults to `WIN32_LEAN_AND_MEAN` for its built-in Windows headers, including those loaded
through the garbage collector. This excludes optional headers such as OLE and multimedia headers.
Include any required optional Windows headers explicitly, or use `#flag windows -DWIN32_FULL`
to request the full Windows header surface. A configuration preinclude can also define `WIN32_FULL`.

For very specific cases like this, V has `#preinclude` and `#postinclude` directives.

These directives allow things to be configured *before* V adds in its built in libraries,
and *after* all of the V code generation has completed (and thus all of the prototypes,
declarations and definitions are already present).

Example usage:
```v ignore
// This will include before built in libraries are used.
#preinclude "pre_include.h"

// This will include after built in libraries are used.
#include "include.h"

// This will include after all of the V code generation is complete,
// including the one for the main function of the project
#postinclude "post_include.h"
```

An example of what might be included in `pre_include.h`
can be [found here](https://github.com/irishgreencitrus/raylib.v/blob/main/include/pre.h)

The `#postinclude` directive on the other hand is useful for allowing the integration
of frameworks like SDL3 or Sokol, that insist on having callbacks in your code, instead
of behaving like ordinary libraries, and allowing you to decide when to call them.

NOTE: these are advanced features, and will not be necessary outside of very specific cases
with C interop. Other than those, using them could cause more issues than it solves.

Consider using them as a last resort!
