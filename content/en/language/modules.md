+++
title = "Modules"
source = "docs.md#modules"
source_hash = "05ea52e839cded47"
+++

# Modules

Every file in the root of a folder is part of the same module.
Simple programs don't need to specify module name, in which case it defaults to 'main'.
This also applies to scripts with top-level statements that import other modules.

See [symbol visibility](symbol-visibility.md), [Access modifiers](structs.md#access-modifiers).

## Create modules

V is a very modular language. Creating reusable modules is encouraged and is
quite easy to do.
To create a new module, create a directory with your module's name containing
.v files with code:

```shell
cd ~/code/modules
mkdir mymodule
vim mymodule/myfile.v
```

```v failcompile
// myfile.v
module mymodule

// To export a function we have to use `pub`
pub fn say_hi() {
	println('hello from mymodule!')
}
```
All items inside a module can be used between the files of a module regardless of whether or
not they are prefaced with the `pub` keyword.
```v failcompile
// myfile2.v
module mymodule

pub fn say_hi_and_bye() {
	say_hi() // from myfile.v
	println('goodbye from mymodule')
}
```

You can now use `mymodule` in your code:

```v failcompile
import mymodule

fn main() {
	mymodule.say_hi()
	mymodule.say_hi_and_bye()
}
```

* Module names should be short, under 10 characters.
* Module names must use `snake_case`.
* Circular imports are not allowed.
* You can have as many .v files in a module as you want.
* You can create modules anywhere under a valid V module lookup root.
* All modules are compiled statically into a single executable.

Reserved keywords can be module names without escaping. For example, `type/type.v` can declare
`module type`; another file can use `import type` and call `type.value()`. Keywords also work in
longer import paths, such as `import type.bar`. If a keyword cannot be used as an expression
qualifier, give the import an alias with `as`.
Module path segments must not start with `@`.

In normal projects, the nearest `v.mod` file is that lookup root.
Besides package metadata, `v.mod` also acts as a relative module anchor:
V prepends the folder containing `v.mod` to the module lookup path, so
files beside or below it can import sibling modules under the same tree.

To keep module lookup inside a project, place an empty `.v.mod.stop` file in
its root. When V walks upward from a source file, it searches that directory
but not its parents. The marker also prevents V from selecting a `v.mod` above
it as the project's root. An explicit `-path` can still name modules outside
the boundary. `v doc` follows the same boundary when resolving a module name.

A `.git`, `.hg`, or `.svn` entry also prevents V from selecting a parent
directory's `v.mod`. These repository markers do not stop the upward module
search, so projects can still import a module checked out beside them.

For example, this layout works:

```text
myapp/
├── v.mod
├── main.v
└── myapp/common/structs.v
```

`main.v` can use `import myapp.common`, and `structs.v` should still
declare `module common`.

A module's import path is its path under that lookup root, so the directory
holding a module has to sit at the root itself. There is no virtual `modules/`
directory anymore: `modules/mymod` is not searched, the same way the virtual
`src/` source root is no longer searched. Move such a directory up beside the
`v.mod` it belongs to, which leaves every `import` unchanged:

```text
myapp/
├── v.mod
├── main.v
└── mymod/            # was myapp/modules/mymod
```

V reports the move for you when an import would otherwise have resolved there.

## Module aliases

When a module moves, an `alias.v` file can keep its old import path working without copying its
implementation. The alias module contains only a module declaration with an `alias` attribute:

```v ignore
@[alias: '@VMODROOT/new_name']
module old_name
```

The attribute value is the path to the canonical module. Relative paths are resolved from the
alias directory. `@VMODROOT` is resolved from the `v.mod` that contains `alias.v`. An alias also
applies to submodules: if `old_name` aliases `new_name`, importing `old_name.sub` resolves to
`new_name.sub`. The old and new import paths refer to the same module and use the same types.

## Special considerations for project folders

For the top level project folder (the one, compiled with `v .`), and *only*
that folder, you can have several .v files, that may be mentioning different modules
with `module main`, `module abc` etc

This is to ease the prototyping workflow in that folder:
- you can start developing some new project with a single .v file
- split functionality as necessary to different .v files in the same folder
- when that makes logical sense to be further organised, put them into their own directory module.

Note that in ordinary modules, all .v files must start with `module name_of_folder`.

## `init` functions

If you want a module to automatically call some setup/initialization code when it is imported,
you can define a module `init` function:

```v
fn init() {
	// your setup code here ...
}
```

The `init` function cannot be public - it will be called automatically by V, *just once*, no matter
how many times the module was imported in your program. This feature is particularly useful for
initializing a C library.

## `cleanup` functions

If you want a module to automatically call some cleanup/deinitialization code, when your program
ends, you can define a module `cleanup` function:

```v
fn cleanup() {
	// your deinitialisation code here ...
}
```

Just like the `init` function, the `cleanup` function for a module cannot be public - it will be
called automatically, when your program ends, once per module, even if the module was imported
transitively by other modules several times, in the reverse order of the init calls.
