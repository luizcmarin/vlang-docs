+++
title = "Requisições HTTP"
translation_of_hash = "e901843cb3550240"
+++

# Requisições HTTP {#http-requests}

O módulo `net.http` envia requisições HTTP, e o `json2` transforma a resposta JSON em structs do
V. Este guia conversa com a API de tarefas de [Uma API JSON com veb](web-api-with-veb.md): suba
esse servidor primeiro, ou troque `base` pelo endereço de uma API sua.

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
	// POST com um corpo JSON
	created := http.post_json('${base}/todos', '{"text": "buy milk"}')!
	println('${created.status_code} ${created.body}')

	// GET e conversão da resposta JSON em structs do V
	resp := http.get('${base}/todos')!
	if resp.status_code != 200 {
		eprintln('unexpected status: ${resp.status()}')
		exit(1)
	}
	todos := json2.decode[[]Todo](resp.body)!
	for t in todos {
		println('#${t.id} ${t.text} done=${t.done}')
	}

	// Qualquer método, com cabeçalhos: http.fetch
	del := http.fetch(
		method: .delete
		url:    '${base}/todos/1'
		header: http.new_header(key: .accept, value: 'application/json')
	)!
	println('delete: ${del.status_code}')

	missing := http.get('${base}/todos/1')!
	println('after delete: ${missing.status_code} ${missing.status()}')

	// Um erro de conexão é um valor de erro, não uma queda do programa
	http.get('http://localhost:1/') or { println('failed: ${err.msg()}') }
}
```

Saída:

```text
201 {"id":1,"text":"buy milk","done":false}
#1 buy milk done=false
delete: 204
after delete: 404 Not Found
failed: dial_tcp failed for address localhost:1
...
```

## As funções {#the-functions}

| Tarefa | Função |
|---|---|
| GET | `http.get(url)!` |
| POST de um texto JSON | `http.post_json(url, json_text)!` |
| POST de um formulário | `http.post_form(url, {'name': 'Ana'})!` |
| Qualquer método, cabeçalhos, cookies | `http.fetch(method: .put, url: url, data: body, header: h)!` |
| Baixar para um arquivo | `http.download_file(url, path)!` |

Todas retornam um `http.Response`. Os campos principais:

- `status_code`: o número, como `200` ou `404`; o `status()` dá também o nome.
- `body`: a resposta numa string.
- `header`: os cabeçalhos; `resp.header.get(.content_type)` lê um deles.

## Código de status não é erro {#status-codes-are-not-errors}

O `!` depois do `http.get` só pega falhas ao *conversar* com o servidor: sem rede, endereço
errado, tempo esgotado. Uma resposta como `404 Not Found` ou `500` é uma resposta normal, então
confira o `status_code` você mesmo, como o exemplo faz.

## JSON {#json}

- `json2.decode[T](text)!` transforma JSON num valor do tipo `T`: uma struct, um array
  (`[]Todo`) ou um map. Os campos que faltam no JSON ficam com o valor padrão.
- `json2.encode(value)` transforma um valor do V em texto JSON, pronto para o `http.post_json`.
- Um campo com nome diferente no JSON usa um atributo: `user_id int @[json: 'userId']`.

Veja [JSON](../language/json.md) para mais.

## HTTPS {#https}

Endereços `https://` funcionam do mesmo jeito; o V traz o que precisa para falar TLS.
