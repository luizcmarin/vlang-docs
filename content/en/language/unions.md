+++
title = "Unions"
source = "docs.md#unions"
source_hash = "30fa1c5f9bcf6886"
+++

# Unions

A union is a special type of struct that allows storing different data types in the same memory
location. You can define a union with many members, but only one member may contain a valid value
at any time, depending on the data types of the members. Unions provide an efficient way of using
the same memory location for multiple purposes.

All the members of a union share the same memory location. This means that modifying one member
automatically modifies all the rest. The largest union member defines the size of the union.
When constructing a union that contains interface storage, V clears the entire storage before
initializing the selected member. This also applies to interfaces inside nested union members.
An inactive interface member with no valid type tag formats as `unknown interface value`.
Accessing an inactive member still requires `unsafe` and does not create a valid interface value.

Anonymous unions can be declared as fields and initialized with `union { ... }`,
using the field's declared union type. Initialize at most one member, just as with named unions:

```v
struct Packet {
	data union {
		number u64
		text   string
	}
}

packet := Packet{
	data: union { text: 'hello' }
}
assert unsafe { packet.data.text } == 'hello'
```

Anonymous union values format as `union { ... }`, without an internal generated type name.

An anonymous literal cannot yet initialize a C anonymous aggregate declared in a header.
Anonymous C structs have the same limitation.

## Why use unions?

One reason, as stated above, is to use less memory for storing things.  Since the size of a union
is the size of the largest field in it, and the size of a struct is the size of all the fields in
the struct added together, a union is definitely better for lower memory usage.  As long as you
only need one of the fields to be valid at any time, the union wins.

Another reason is to allow easier access to parts of a field.  For example, without using a union,
if you want to look at each of the bytes of a 32-bit integer separately, you'll need bitwise
`RIGHT-SHIFT`s and `AND` operations.  With a union, you can access the individual bytes directly.
```v
union ThirtyTwo {
	a u32
	b [4]u8
}
```
Since `ThirtyTwo.a` and `ThirtyTwo.b` share the same memory locations, you can directly access
each byte of `a` by referencing `b[byte_offset]`.

## Embedding

Unions also support embedding, the same as structs.

```v
struct Rgba32_Component {
	r u8
	g u8
	b u8
	a u8
}

union Rgba32 {
	Rgba32_Component
	value u32
}

clr1 := Rgba32{
	value: 0x008811FF
}

clr2 := Rgba32{
	Rgba32_Component: Rgba32_Component{
		a: 128
	}
}

sz := sizeof(Rgba32)
unsafe {
	println('Size: ${sz}B,clr1.b: ${clr1.b},clr2.b: ${clr2.b}')
}
```

Output: `Size: 4B, clr1.b: 136, clr2.b: 0`

Union member access must be performed in an `unsafe` block.

> [!NOTE]
> Embedded struct arguments are not necessarily stored in the order listed.
