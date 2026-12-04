+++
title = "Variáveis globais"
source = "docs.md#global-variables"
translation_of_hash = "14f1b144a19744f2"
+++

# Variáveis globais {#global-variables}

Por padrão, o V não permite variáveis globais. Mas em aplicações de baixo nível elas têm seu
lugar, então o uso delas pode ser habilitado com a flag do compilador `-enable-globals`.
As declarações de variáveis globais precisam ficar dentro de um `__global ( ... )`, como no
exemplo [anterior](atomics.md).

O inicializador de uma variável global precisa ser convertido explicitamente para o tipo
desejado. Se não houver inicializador, a variável recebe o valor padrão.
Globais option e result também podem ser declaradas só pelo tipo, como `__global current ?int` e
`__global status !int`, e receber valor depois.
Referências globais para map podem ser inicializadas com literais de map vazios ou preenchidos,
como `&map[string]bool{}` ou `&{'enabled': true}`. O map referenciado é alocado e inicializado
antes de rodar a função `init()` do módulo que o declara.
Use `const` depois de `__global` (ou dentro do bloco `__global ( ... )`) quando o símbolo precisa
ser uma constante de verdade no nível do C. Hoje, globais const que não são extern exigem um
inicializador explícito que possa ser emitido direto no escopo global do C.
Alguns objetos, como semáforos e mutexes, exigem inicialização *no lugar*, ou seja, não com um
valor retornado por uma chamada de função, mas com uma chamada de método por referência.
Para isso pode-se usar uma função `init()` separada; ela é chamada antes de `main()`:

```v globals
import sync

__global (
	sem   sync.Semaphore // precisa ser inicializado em `init()`
	mtx   sync.RwMutex // precisa ser inicializado em `init()`
	f1    = f64(34.0625) // inicializado explicitamente
	shmap shared map[string]f64 // inicializado como map `shared` vazio
	f2    f64 // inicializado com `0.0`
)

fn init() {
	sem.init(0)
	mtx.init()
}
```

Atenção: em aplicações com várias threads, o acesso a variáveis globais está sujeito a
condições de corrida. Há algumas formas de lidar com isso:

- usar tipos `shared` na declaração das variáveis e blocos `lock` para acessá-las.
  É o mais indicado para objetos maiores, como structs, arrays ou maps.
- tratar tipos primitivos como "atomics", com funções C especiais (veja [antes](atomics.md)).
- usar primitivas de sincronização explícitas, como mutexes, para controlar o acesso. Aqui o
  compilador não tem muito como ajudar, então você precisa saber o que está fazendo.
- não se preocupar: é possível, mas só faz sentido se o valor exato das variáveis globais não
  importa de verdade. Há um exemplo no módulo `rand`, onde variáveis globais são usadas para
gerar números pseudoaleatórios (não criptográficos). Nesse caso, as condições de corrida
fazem
  os números aleatórios de threads diferentes ficarem um pouco correlacionados, o que é
  aceitável diante da perda de desempenho que as primitivas de sincronização trariam.

Uma global declarada no módulo atual mantém o próprio tipo quando outro módulo declara uma
constante com o mesmo nome.

## Escondendo uma global com uma variável local {#shadowing-a-global}

Uma variável local não pode reaproveitar o nome de uma global. O nome simples de uma global é
visível em todo lugar, inclusive em módulos que nunca importam o módulo que a declara, então os
dois nomes não estão tão separados quanto parece.

Quando a global pertence a outro módulo, a local não apenas a esconde: ela perde. A declaração
é ignorada e todo uso desse nome, inclusive os que parecem ler a local, significa a global. O
código então faz outra coisa do que parece fazer, sem nada que aponte o problema.

O V recusa isso:

```
error: variable `devices` shadows a global variable
```

A solução é renomear a local, dando a ela um nome que diga o que ela guarda:

```v ignore
__global (
	devices []&Device
)

fn mount_dev(root &Node) bool {
	// Antes era `devices`, que em silêncio significava a global acima.
	dev_dir := get_node(root, '/dev') or { return false }
	dev_dir.parent = root
	return true
}
```

A verificação cobre toda ligação local escrita no código: destinos de declaração,
parâmetros de funções e lambdas, variáveis de `for`, guardas de `if`, declarações de
recebimento em `select` e variáveis de `\$for` em tempo de compilação. Cada nome é verificado,
então os dois destinos de `value, devices := make_pair()` são cobertos. Um nome que não esconde
nada, e o `_`, ficam de fora.

Só o código do próprio projeto é verificado; num build de diretório, isso quer dizer o projeto
inteiro, não só o arquivo passado na linha de comando. Uma dependência instalada fica de fora: o
autor dela não vê as globais que o seu programa declara, então uma local dele que por acaso
tenha o mesmo nome não vai parar o seu build.
