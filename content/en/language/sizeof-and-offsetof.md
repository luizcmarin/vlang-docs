+++
title = "sizeof and __offsetof"
source = "docs.md#sizeof-and-__offsetof"
source_hash = "9412d91a2897b1e5"
+++

# sizeof and __offsetof

* `sizeof(Type)` gives the size of a type in bytes.
* `sizeof(value)` gives the size of the value's V type, including when its storage moves to
  the heap.
  Value expressions such as `sizeof(values[0])` and `sizeof(record.field)` use the visible
  local or parameter, including when it shadows a module constant.
* `__offsetof(Struct, field_name)` gives the offset in bytes of a struct field.

```v
struct Foo {
	a int
	b int
}

assert sizeof(Foo) == 8
assert __offsetof(Foo, a) == 0
assert __offsetof(Foo, b) == 4
```
