+++
title = "Structs with reference fields"
source = "docs.md#structs-with-reference-fields"
source_hash = "0bbcf97f01ffa8ba"
+++

# Structs with reference fields

Structs with references require explicitly setting the initial value to a
reference value unless the struct already defines its own initial value.

Zero-value references, or nil pointers, will **NOT** be supported in the future,
for now data structures such as Linked Lists or Binary Trees that rely on reference
fields that can use the value `0`, understanding that it is unsafe, and that it can
cause a panic.

A null reference has to be written as `unsafe { nil }`: outside `unsafe`, the compiler
rejects direct `nil`, `0` and `voidptr(0)` constants where a non-option reference is expected.
The same rule applies to explicitly typed global initializers when globals are enabled.
Raw `voidptr` targets, C declarations, `.c.v` files and translated code retain their
C interop rules. Comparisons with null values and optional references remain accepted.

```v
struct Node {
	a &Node
	b &Node = unsafe { nil } // Auto-initialized to nil, use with caution!
}

// Reference fields must be initialized unless an initial value is declared.
// Nil is OK but use with caution, it's a nil pointer.
foo := Node{
	a: unsafe { nil }
}
bar := Node{
	a: &foo
}
baz := Node{
	a: unsafe { nil }
	b: unsafe { nil }
}
qux := Node{
	a: &foo
	b: &bar
}
println(baz)
println(qux)
```
