+++
title = "Unions"
source = "docs.md#unions"
translation_of_hash = "30fa1c5f9bcf6886"
+++

# Unions {#unions}

Uma union é um tipo especial de struct que guarda tipos de dados diferentes no mesmo lugar da
memória. Você pode definir uma union com vários membros, mas só um deles pode ter um valor
válido de cada vez, conforme os tipos dos membros. As unions são um jeito eficiente de usar o
mesmo espaço de memória para mais de uma finalidade.

Todos os membros de uma union ocupam o mesmo lugar na memória. Por isso, alterar um membro altera
automaticamente todos os outros. O tamanho da union é o do seu maior membro.
Ao construir uma union que contém espaço para uma interface, o V zera todo esse espaço antes de
inicializar o membro escolhido. Isso vale também para interfaces dentro de membros que são unions
aninhadas. Um membro interface inativo, sem marca de tipo válida, é formatado como
`unknown interface value`. Acessar um membro inativo continua exigindo `unsafe` e não cria um
valor de interface válido.

Unions anônimas podem ser declaradas como campos e inicializadas com `union { ... }`, usando o
tipo union declarado do campo. Inicialize no máximo um membro, como nas unions com nome:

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

Valores de unions anônimas são formatados como `union { ... }`, sem o nome de tipo gerado
internamente.

Um literal anônimo ainda não consegue inicializar um agregado anônimo de C declarado num header.
Structs anônimas de C têm a mesma limitação.

## Por que usar unions? {#why-use-unions}

Um motivo, como dito acima, é gastar menos memória. O tamanho de uma union é o do seu maior
campo, enquanto o tamanho de uma struct é a soma de todos os campos. Então a union gasta bem
menos memória. Sempre que você só precisa de um dos campos válido de cada vez, a union ganha.

Outro motivo é facilitar o acesso a partes de um campo. Por exemplo, sem union, para ler cada byte
de um inteiro de 32 bits separadamente, você precisa de deslocamentos `RIGHT-SHIFT` e operações
`AND` bit a bit. Com uma union, você acessa os bytes diretamente.
```v
union ThirtyTwo {
	a u32
	b [4]u8
}
```
Como `ThirtyTwo.a` e `ThirtyTwo.b` ocupam o mesmo lugar na memória, você acessa cada byte de `a`
diretamente com `b[byte_offset]`.

## Incorporação {#embedding}

As unions também aceitam incorporação (embedding), igual às structs.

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

Saída: `Size: 4B, clr1.b: 136, clr2.b: 0`

O acesso a membros de uma union precisa estar num bloco `unsafe`.

> [!NOTE]
> Os argumentos de structs incorporadas não ficam necessariamente guardados na ordem
> listada.
