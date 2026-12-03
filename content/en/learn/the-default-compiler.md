+++
title = "The default compiler"
source = "docs.md#the-default-compiler"
source_hash = "9bc64a100ea8938c"
+++

# The default compiler

On every native platform, the top-level `v` executable contains the default
compiler whose source lives in `vlib/v`. Every direct C build, including compiler
self-builds, is compiled in-process. The CLI remains in `cmd/v`; `test` is
handled by the default compiler, and external tools are compiled with it first.

External tools are cached under the user's V cache directory. Rebuilding a tool
prunes stale builds while retaining fresh builds for other flags and checkouts.
Pruning accepts only regular metadata files opened without following symbolic
links. On Unix, it also checks ownership before reading another cache entry.

Cached C builds preserve dependencies of reused modules and regenerate declarations
and literals needed by changed program code, including fixed-array map keys.
Warm `v run` builds retain shared and newly introduced string literals without
duplicate C definitions.
Programs using runtime `v.reflection` reparse original declarations to preserve
source-file metadata while reusing eligible cached objects.
Retries that reparse cached module sources preserve caller values for `V3_CACHE_FORCE_SOURCE`
at compile time and when running the program.

The experimental unchanged-build receipt cache is disabled by default. Set
`V3_ENABLE_UNCHANGED_BUILD_CACHE=1` to opt in; `-nocache` and
`V3_DISABLE_UNCHANGED_BUILD_CACHE=1` disable it. Its early executable restore does
not yet track all compile-time environment, module-search, or native linker inputs.
Keep it disabled when those inputs can change between builds.
Parallel monomorphization also remains opt-in through `V3_PARALLEL_MONOMORPHIZE=1`
while nested generic-interface dispatch is being validated.

`oldv --command` runs a shell command in the checked-out repository, using `sh -c`
on Unix and `cmd /c` on Windows. Commands can use shell operators such as `&&`,
pipes, and redirection; `oldv` returns the command's exit status.
