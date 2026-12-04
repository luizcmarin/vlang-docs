+++
title = "JSON"
source = "docs.md#json"
translation_of_hash = "069e5fd31034073b"
+++

# JSON {#json}

Como o JSON está em todo lugar, o V traz o módulo `json2`, escrito em V puro, para codificar e
decodificar. Ele usa reflexão em tempo de compilação, e não em tempo de execução.

## Decodificando JSON {#decoding-json}

```v
import json2

struct Foo {
	x int
}

struct User {
	// Com o atributo [required], a decodificação falha se o campo
	// não estiver presente na entrada.
	// Se um campo não é [required] e está faltando, ele fica com o
	// valor padrão, como 0 para números ou '' para strings,
	// e a decodificação não falha.
	name string @[required]
	age  int
	// Use o atributo `@[skip]` para pular certos campos.
	// Também dá para usar `@[json: '-']` e `@[sql: '-']`: assim só o
	// codificador JSON pula o campo, ou só o ORM SQL pula.
	foo Foo @[skip]
	// Se o nome do campo for diferente no JSON, ele pode ser informado
	last_name string @[json: lastName]
}

data := '{ "name": "Frodo", "lastName": "Baggins", "age": 25, "nullable": null }'
user := json2.decode[User](data) or {
	eprintln('Failed to decode json, error: ${err}')
	return
}
println(user.name)
println(user.last_name)
println(user.age)
// Também dá para decodificar arrays JSON:
sfoos := '[{"x":123},{"x":456}]'
foos := json2.decode[[]Foo](sfoos)!
println(foos[0].x)
println(foos[1].x)
```

A função `json2.decode` recebe o tipo de destino como argumento de tipo genérico e os dados JSON
como argumento string.

## Codificando JSON {#encoding-json}

```v
import json2

struct User {
	name  string
	score i64
}

mut data := map[string]int{}
user := &User{
	name:  'Pierre'
	score: 1024
}

data['x'] = 42
data['y'] = 360

println(json2.encode(data, escape_unicode: true)) // {"x":42,"y":360}
println(json2.encode(user, escape_unicode: true)) // {"name":"Pierre","score":1024}
```

O módulo `json2` também aceita campos de struct anônima, o que ajuda com APIs JSON complexas, de
muitos níveis.
