# Glossário EN → PT-BR

Termos fixos para a tradução do portal. Quando um termo não estiver aqui, decidir uma vez,
anotar aqui e usar igual em todas as páginas.

## Regras gerais

- **Código não se traduz:** identificadores, palavras-chave, strings e saída de programa ficam como no
  original. Os **comentários** dos exemplos são traduzidos (`// ignore valores usando _`), exceto
  quando o comentário é a saída esperada (`// 2`) ou faz parte de um teste.
- **Títulos:** todo título traduzido leva o id do original: `## Retorno de múltiplos valores {#returning-multiple-values}`.
  Assim os links entre páginas continuam funcionando.
- **Links:** mantidos iguais ao inglês (mesmo destino); só o texto do link é traduzido.
- **Nomes próprios** de ferramentas, sites e comandos ficam em inglês: Discord, Playground, `v up`, TCC.
- **Tom:** "você", frases diretas, sem formalismo. Preferir a palavra comum em português quando
  ela existe e é usada por programadores brasileiros.
- **Quadros** `> [!NOTE]`, `> [!WARNING]` etc.: a marca fica em inglês (o tema traduz o rótulo); o texto é traduzido.
- **Cabeçalho:** `title` traduzido, `source` igual ao EN e `translation_of_hash` = `source_hash` do EN traduzido.
  Página escrita no portal (sem `source`): `translation_of_hash` = o hash que o build mostra no aviso.

## Termos que ficam em inglês

| Termo | Observação |
|---|---|
| struct | "a struct", plural "structs" |
| sum type | "o sum type" |
| option / result | `?T` é um option, `!T` é um result. Não traduzir para "opcional/resultado" quando for o tipo |
| enum | "o enum" |
| interface | igual nas duas línguas |
| array, map | "o array", "o map" |
| string | "a string" |
| slice | "o slice" |
| closure | "a closure" |
| generics | "genéricos" é aceito no texto corrido; "generics" em títulos que nomeiam o recurso |
| receiver | "receptor" é aceitável, mas preferir "receiver" junto de código |
| playground | "Playground do V" |
| shell, prompt, CLI, CI | |
| build | "o build"; verbo: "compilar" |
| cache | "o cache" |
| hoisting | explicado na primeira vez: "hoisting (usar antes de declarar)" |
| `main` | sempre em código |
| self-hosted, bootstrap | |
| ORM | |
| thread | "a thread" |
| channel | "o channel" (é o nome do tipo `chan`); "canal" no texto explicativo é aceito |
| mutex | |
| attribute | "atributo" no texto; o recurso `@[...]` |
| defer | sempre em código: `defer` |

## Termos traduzidos

| Inglês | Português |
|---|---|
| function | função |
| method | método |
| argument / parameter | argumento / parâmetro |
| return | retornar, retorno |
| variable | variável |
| constant | constante |
| type | tipo |
| field | campo |
| module | módulo |
| import | importar; "o import" para a instrução |
| statement | instrução |
| expression | expressão |
| declaration | declaração |
| assignment | atribuição |
| loop | laço (ou "loop" quando soar mais natural no contexto) |
| immutable / mutable | imutável / mutável |
| public / private | público / privado |
| exported | exportado |
| reference | referência |
| pointer | ponteiro |
| heap / stack | heap / pilha |
| compiler | compilador |
| compile time / runtime | tempo de compilação / tempo de execução |
| standard library | biblioteca padrão |
| built-in | embutido(a) |
| error handling | tratamento de erros |
| panic | `panic` em código; "pânico" evitado: "o programa aborta com `panic`" |
| executable | executável |
| folder / directory | pasta / diretório |
| file | arquivo |
| source code | código-fonte |
| upgrade / update | atualizar |
| feature | recurso |
| overload | sobrecarregar, sobrecarga |
| variadic | variádica |
| concurrency | concorrência |
| memory management | gerenciamento de memória |
| garbage collector (GC) | coletor de lixo (GC) |
| unsafe | `unsafe` em código; "inseguro" no texto |
| cross-compilation | compilação cruzada |
| contributor | colaborador(a) |
| maintainable | fácil de manter |
| embedding / embedded struct | embutir / struct embutida |
| hot code reloading | recarga a quente (hot code reloading) |
| C interop | interop com C |
| request / response (HTTP) | requisição / resposta |
| to-do (exemplo) | tarefa |
| Effective V | V eficaz |
| checker, fmt, vet | ficam em inglês (nomes das etapas e ferramentas) |
| warning / notice (do compilador) | aviso / nota; a mensagem citada fica em inglês |
| toolchain | conjunto de ferramentas (C) |
