+++
title = "References"
source = "docs.md#references"
source_hash = "166c2336011c410b"
+++

# References

Pointers to concrete values can be passed to optional interface parameters when their types
implement the interface. The option contains an interface value referring to the original object.
Additional pointer layers, such as `&&Record`, must be dereferenced before passing the object.
Pointers to interface values, such as `&Named`, must also be dereferenced first.
Parentheses around a concrete value or pointer also work when assigning or returning an optional
or result interface; the conversion is applied once.

Returning a stored pointer field returns that pointer value. It does not borrow the storage of
the containing struct, unlike taking the address of one of its fields.

```v
struct Foo {}

fn (foo Foo) bar_method() {
	// ...
}

fn bar_function(foo Foo) {
	// ...
}
```

If a function argument is immutable (like `foo` in the examples above)
V can pass it either by value or by reference. The compiler will decide,
and the developer doesn't need to think about it.

You no longer need to remember whether you should pass the struct by value
or by reference.

You can ensure that the struct is always passed by reference by
adding `&`:

```v
struct Foo {
	abc int
}

fn (foo &Foo) bar() {
	println(foo.abc)
}
```

`foo` is still immutable and can't be changed. For that,
`(mut foo Foo)` must be used.

When immutable reference parameters to structs are compared with `==` or `!=`,
V compares their addresses, not their fields. Dereference the parameters explicitly
to compare their values instead:

```v
struct Point {
	x int
}

fn same_reference(a &Point, b &Point) bool {
	return a == b
}

fn same_value(a &Point, b &Point) bool {
	return *a == *b
}

a := Point{
	x: 1
}
b := Point{
	x: 1
}
assert !same_reference(a, b)
assert same_reference(a, a)
assert same_value(a, b)
```

This address-comparison rule also applies when reference parameters are captured by
a closure or their reference types are written through aliases. A user-defined `==`
operator takes precedence over the default address or value comparison.

In general, V's references are similar to Go pointers and C++ references.
For example, a generic tree structure definition would look like this:

```v
struct Node[T] {
	val   T
	left  &Node[T]
	right &Node[T]
}
```

To dereference a reference, use the `*` operator, just like in C.
