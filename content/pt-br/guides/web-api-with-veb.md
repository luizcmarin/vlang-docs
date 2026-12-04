+++
title = "Uma API JSON com veb"
translation_of_hash = "a30260c06c51ea64"
+++

# Uma API JSON com veb {#a-json-api-with-veb}

O `veb` é o framework web do V. Este guia monta uma pequena API de tarefas que responde em JSON:
listar, ler, criar e apagar. Os dados ficam na memória e se perdem quando o servidor para;
[ORM e SQLite](orm-sqlite.md) mostra como guardá-los num banco de dados.

## O servidor {#the-server}

```bash
v new todo_api
cd todo_api
```

Troque o `main.v` por:

```v
module main

import json2
import sync
import veb

struct Todo {
	id   int
	text string
	done bool
}

struct NewTodo {
	text string
}

pub struct Context {
	veb.Context
}

pub struct App {
mut:
	mu      sync.Mutex
	todos   map[int]Todo
	next_id int = 1
}

// GET /todos lista todas as tarefas.
@['/todos'; get]
pub fn (mut app App) list(mut ctx Context) veb.Result {
	app.mu.lock()
	defer {
		app.mu.unlock()
	}
	return ctx.json(app.todos.values())
}

// GET /todos/:id devolve uma tarefa, ou 404.
@['/todos/:id'; get]
pub fn (mut app App) get(mut ctx Context, id int) veb.Result {
	app.mu.lock()
	defer {
		app.mu.unlock()
	}
	todo := app.todos[id] or { return ctx.not_found() }
	return ctx.json(todo)
}

// POST /todos cria uma tarefa a partir de um corpo JSON como {"text": "buy milk"}.
@['/todos'; post]
pub fn (mut app App) create(mut ctx Context) veb.Result {
	input := json2.decode[NewTodo](ctx.req.data) or { return ctx.request_error('invalid JSON') }
	if input.text == '' {
		return ctx.request_error('"text" is required')
	}
	app.mu.lock()
	defer {
		app.mu.unlock()
	}
	todo := Todo{
		id:   app.next_id
		text: input.text
	}
	app.todos[todo.id] = todo
	app.next_id++
	ctx.res.set_status(.created)
	return ctx.json(todo)
}

// DELETE /todos/:id apaga uma tarefa.
@['/todos/:id'; delete]
pub fn (mut app App) remove(mut ctx Context, id int) veb.Result {
	app.mu.lock()
	defer {
		app.mu.unlock()
	}
	if id !in app.todos {
		return ctx.not_found()
	}
	app.todos.delete(id)
	return ctx.no_content()
}

fn main() {
	mut app := &App{}
	veb.run[App, Context](mut app, 8080)
}
```

Suba o servidor:

```bash
v run .
```

```text
[veb] Running multi-threaded app on http://localhost:8080/
```

## As peças {#the-pieces}

- **`App`** vive enquanto o servidor estiver de pé e guarda o que todas as requisições
  compartilham: aqui, a lista de tarefas. Coloque nela também a configuração e a conexão com o
  banco.
- **`Context`** é criado a cada requisição. Ele precisa embutir o `veb.Context`, que dá a
  requisição (`ctx.req`), a resposta (`ctx.res`) e as funções de resposta.
- **Rotas** são métodos de `App` que retornam `veb.Result`. O atributo dá o caminho e o método
  HTTP: `@['/todos/:id'; get]`. Um `:id` no caminho vira o parâmetro `id`, já convertido para
  `int`.
- **Respostas:** `ctx.json(value)` escreve JSON, `ctx.text(s)` texto simples,
  `ctx.not_found()` um 404, `ctx.request_error(msg)` um 400 e `ctx.no_content()` um 204.
  `ctx.res.set_status(.created)` escolhe outro status antes de responder.
- **O corpo da requisição** está em `ctx.req.data`; o `json2.decode[NewTodo]` o transforma numa
  struct.

## Dado compartilhado precisa de trava {#shared-data-needs-a-lock}

O veb atende várias requisições ao mesmo tempo, em threads diferentes. Duas requisições
alterando `todos` ao mesmo tempo poderiam corromper o map, então toda rota pega o mutex com
`app.mu.lock()` antes de mexer nos dados, e o `defer { app.mu.unlock() }` o devolve quando a rota
retorna.

## Experimente {#try-it}

Com o servidor rodando, em outro terminal (no Windows, use `curl.exe` no PowerShell):

```bash
curl -i -X POST localhost:8080/todos -H 'Content-Type: application/json' -d '{"text": "buy milk"}'
curl localhost:8080/todos
curl -i localhost:8080/todos/1
curl -i -X DELETE localhost:8080/todos/1
curl -i -X POST localhost:8080/todos -d '{"text": ""}'
```

As respostas são `201 Created` com a tarefa nova, a lista, `200 OK`, `204 No Content` e
`400 Bad Request` com `"text" is required`. [Requisições HTTP](http-client.md) chama a mesma
API a partir do V.

## Para produção {#for-production}

- Compile com `v -prod .`: um executável só, sem mais nada para instalar.
- Durante o desenvolvimento, `v watch run .` recompila e reinicia o servidor quando um arquivo
  muda.
- Templates, arquivos estáticos, middleware, sessões e HTTPS estão no README do módulo
  [`veb`](../api/veb.html).
