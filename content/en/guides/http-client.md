+++
title = "HTTP requests"
+++

# HTTP requests

The `net.http` module sends HTTP requests, and `json2` turns the JSON answer into V structs.
This guide talks to the to-do API from [A JSON API with veb](web-api-with-veb.md): start that
server first, or change `base` to an API of your own.

```v
import json2
import net.http

struct Todo {
	id   int
	text string
	done bool
}

const base = 'http://localhost:8080'

fn main() {
	// POST with a JSON body
	created := http.post_json('${base}/todos', '{"text": "buy milk"}')!
	println('${created.status_code} ${created.body}')

	// GET and decode the JSON answer into V structs
	resp := http.get('${base}/todos')!
	if resp.status_code != 200 {
		eprintln('unexpected status: ${resp.status()}')
		exit(1)
	}
	todos := json2.decode[[]Todo](resp.body)!
	for t in todos {
		println('#${t.id} ${t.text} done=${t.done}')
	}

	// Any method, with headers: http.fetch
	del := http.fetch(
		method: .delete
		url:    '${base}/todos/1'
		header: http.new_header(key: .accept, value: 'application/json')
	)!
	println('delete: ${del.status_code}')

	missing := http.get('${base}/todos/1')!
	println('after delete: ${missing.status_code} ${missing.status()}')

	// A connection error is an error value, not a crash
	http.get('http://localhost:1/') or { println('failed: ${err.msg()}') }
}
```

Output:

```text
201 {"id":1,"text":"buy milk","done":false}
#1 buy milk done=false
delete: 204
after delete: 404 Not Found
failed: dial_tcp failed for address localhost:1
...
```

## The functions

| Task | Function |
|---|---|
| GET | `http.get(url)!` |
| POST a JSON text | `http.post_json(url, json_text)!` |
| POST a form | `http.post_form(url, {'name': 'Ana'})!` |
| Any method, headers, cookies | `http.fetch(method: .put, url: url, data: body, header: h)!` |
| Download to a file | `http.download_file(url, path)!` |

All of them return a `http.Response`. Its main fields:

- `status_code`: the number, such as `200` or `404`; `status()` gives the name too.
- `body`: the answer as a string.
- `header`: the headers; `resp.header.get(.content_type)` reads one.

## Status codes are not errors

The `!` after `http.get` only catches failures to *talk* to the server: no network, wrong
address, timeout. An answer such as `404 Not Found` or `500` is a normal response, so check
`status_code` yourself, as the example does.

## JSON

- `json2.decode[T](text)!` turns JSON into a value of type `T`: a struct, an array (`[]Todo`)
  or a map. Fields missing from the JSON keep their default value.
- `json2.encode(value)` turns a V value into JSON text, ready for `http.post_json`.
- A field whose JSON name is different uses an attribute: `user_id int @[json: 'userId']`.

See [JSON](../language/json.md) for more.

## HTTPS

`https://` addresses work the same way; V brings what it needs to talk TLS.
