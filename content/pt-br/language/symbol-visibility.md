+++
title = "Visibilidade de símbolos"
source = "docs.md#symbol-visibility"
translation_of_hash = "1976f7b5deb2bedb"
+++

# Visibilidade de símbolos {#symbol-visibility}

```v
pub fn public_function() {
}

fn private_function() {
}
```

As funções são privadas (não exportadas) por padrão. Para que outros
[módulos](module-imports.md) possam usá-las, coloque `pub` na frente. O mesmo vale para
[structs](structs.md), [constantes](constants.md) e [tipos](type-declarations.md).

> [!NOTE]
> `pub` só pode ser usado dentro de um módulo com nome. Para saber como criar um módulo,
> veja [Módulos](modules.md).
