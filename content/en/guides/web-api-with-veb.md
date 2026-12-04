+++
title = "A JSON API with veb"
+++

# A JSON API with veb

`veb` is V's web framework. This guide builds a small to-do API that answers in JSON:
list, read, create and delete. The data stays in memory, so it is lost when the server
stops; [ORM and SQLite](orm-sqlite.md) shows how to keep it in a database.

## The server

```bash
v new todo_api
cd todo_api
```

Replace `main.v` with:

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

// GET /todos lists every todo.
@['/todos'; get]
pub fn (mut app App) list(mut ctx Context) veb.Result {
	app.mu.lock()
	defer {
		app.mu.unlock()
	}
	return ctx.json(app.todos.values())
}

// GET /todos/:id returns one todo, or 404.
@['/todos/:id'; get]
pub fn (mut app App) get(mut ctx Context, id int) veb.Result {
	app.mu.lock()
	defer {
		app.mu.unlock()
	}
	todo := app.todos[id] or { return ctx.not_found() }
	return ctx.json(todo)
}

// POST /todos creates a todo from a JSON body like {"text": "buy milk"}.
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

// DELETE /todos/:id removes a todo.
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

Start it:

```bash
v run .
```

```text
[veb] Running multi-threaded app on http://localhost:8080/
```

## The pieces

- **`App`** lives as long as the server and holds what every request shares: here, the list
  of to-dos. Put configuration and the database connection here too.
- **`Context`** is created for each request. It must embed `veb.Context`, which gives the
  request (`ctx.req`), the response (`ctx.res`) and the answer helpers.
- **Routes** are methods of `App` that return `veb.Result`. The attribute gives the path and
  the HTTP method: `@['/todos/:id'; get]`. A `:id` in the path becomes the `id` parameter,
  already converted to `int`.
- **Answers:** `ctx.json(value)` writes JSON, `ctx.text(s)` plain text,
  `ctx.not_found()` a 404, `ctx.request_error(msg)` a 400 and `ctx.no_content()` a 204.
  `ctx.res.set_status(.created)` chooses another status before answering.
- **The request body** is in `ctx.req.data`; `json2.decode[NewTodo]` turns it into a struct.

## Shared data needs a lock

veb answers several requests at the same time, on different threads. Two requests changing
`todos` at once could corrupt it, so every route takes the mutex with `app.mu.lock()` before
touching the data, and `defer { app.mu.unlock() }` gives it back when the route returns.

## Try it

With the server running, in another terminal (on Windows, use `curl.exe` in PowerShell):

```bash
curl -i -X POST localhost:8080/todos -H 'Content-Type: application/json' -d '{"text": "buy milk"}'
curl localhost:8080/todos
curl -i localhost:8080/todos/1
curl -i -X DELETE localhost:8080/todos/1
curl -i -X POST localhost:8080/todos -d '{"text": ""}'
```

The answers are `201 Created` with the new to-do, the list, `200 OK`, `204 No Content` and
`400 Bad Request` with `"text" is required`. [HTTP requests](http-client.md) calls the same
API from V.

## For production

- Build with `v -prod .`: one executable, with nothing else to install.
- During development, `v watch run .` rebuilds and restarts the server when a file changes.
- Templates, static files, middleware, sessions and HTTPS are in the README of the
  [`veb`](../api/veb.html) module.
