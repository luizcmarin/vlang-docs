+++
title = "Symbol visibility"
source = "docs.md#symbol-visibility"
source_hash = "1976f7b5deb2bedb"
+++

# Symbol visibility

```v
pub fn public_function() {
}

fn private_function() {
}
```

Functions are private (not exported) by default.
To allow other [modules](module-imports.md) to use them, prepend `pub`. The same applies
to [structs](structs.md), [constants](constants.md) and [types](type-declarations.md).

> [!NOTE]
> `pub` can only be used from a named module.
> For information about creating a module, see [Modules](modules.md).
