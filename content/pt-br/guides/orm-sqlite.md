+++
title = "ORM e SQLite"
translation_of_hash = "17c0cd1ebb0377bd"
+++

# ORM e SQLite {#orm-and-sqlite}

O V tem um ORM dentro da linguagem: você descreve uma tabela com uma struct e escreve consultas
com `sql db { ... }`, conferidas pelo compilador. Este guia usa o SQLite, que guarda o banco
inteiro num arquivo só e não precisa de servidor.

## Instale o SQLite {#install-sqlite}

O módulo `db.sqlite` precisa da biblioteca C do SQLite. O jeito mais simples, em qualquer
sistema, é deixar o V baixá-la para a pasta dele. Na pasta onde o V está instalado, rode:

```bash
v vlib/db/sqlite/install_thirdparty_sqlite.vsh
```

Isso é preciso uma vez por instalação do V. No Linux, dá para instalar o pacote do sistema no
lugar (`sudo apt install libsqlite3-dev` ou `sudo dnf install sqlite-devel`); o macOS já o tem.

## Uma tabela de livros {#a-table-of-books}

```v
import db.sqlite

@[table: 'books']
struct Book {
	id     int    @[primary; sql: serial]
	title  string @[unique]
	author string
	year   int
	notes  ?string
}

fn main() {
	mut db := sqlite.connect('library.db')!
	defer {
		db.close() or {}
	}

	sql db {
		create table Book
	}!

	books := [
		Book{
			title:  'The C Programming Language'
			author: 'Kernighan, Ritchie'
			year:   1978
		},
		Book{
			title:  'Structure and Interpretation of Computer Programs'
			author: 'Abelson, Sussman'
			year:   1985
			notes:  'SICP'
		},
	]
	for book in books {
		sql db {
			insert book into Book
		} or { println('skipped "${book.title}": ${err.msg()}') }
	}

	old := sql db {
		select from Book where year < 1980 order by year
	}!
	for b in old {
		println('${b.id}: ${b.title} (${b.year})')
	}

	sql db {
		update Book set year = 1988 where title == 'The C Programming Language'
	}!

	min_year := 1980
	recent := sql db {
		select from Book where year >= min_year order by title limit 10
	}!
	println('${recent.len} books from ${min_year} on')
	for b in recent {
		println('${b.title}: ${b.notes or { '-' }}')
	}

	total := sql db {
		select count from Book
	}!
	println('total: ${total}')

	sql db {
		delete from Book where author == 'Abelson, Sussman'
	}!

	// O SQL cru continua disponível quando você precisar
	rows := db.exec('SELECT title, year FROM books')!
	for row in rows {
		println(row.vals)
	}
}
```

A primeira execução mostra:

```text
1: The C Programming Language (1978)
2 books from 1980 on
Structure and Interpretation of Computer Programs: SICP
The C Programming Language: -
total: 2
['The C Programming Language', '1988']
```

## A struct é a tabela {#the-struct-is-the-table}

- `@[table: 'books']` dá o nome da tabela; sem ele, a tabela recebe o nome da struct em
  minúsculas (`book`).
- `@[primary; sql: serial]` faz do `id` a chave primária, numerada pelo banco. Deixe-o de fora
  ao inserir.
- `@[unique]` proíbe duas linhas com o mesmo valor.
- Um campo comum vira uma coluna `NOT NULL`. Um campo option (`?string`) pode ser `NULL`, e
  volta como `none` na leitura.
- `create table Book` só cria a tabela se ela ainda não existe, então pode rodar a cada início.

## Consultas {#queries}

- `select from Book where ... order by ... limit ...` retorna um `[]Book`.
- `select count from Book` retorna um `int`.
- `insert book into Book` recebe uma variável, não uma struct literal.
- `update Book set campo = valor where ...` e `delete from Book where ...` alteram linhas.
- No `where`, as variáveis do V são usadas direto (`year >= min_year`). Elas vão como
  parâmetros, nunca coladas no texto do SQL, então não há SQL injection.

Cada bloco `sql db { }` retorna um result: termine com `!`, ou trate o erro com `or { }`.
Rode o programa duas vezes e você vai ver por quê: na segunda, o `@[unique]` recusa o livro que
já está lá, e o bloco `or` avisa em vez de parar o programa.

## Outros bancos {#other-databases}

O mesmo código `sql db { }` funciona com PostgreSQL (`db.pg`) e MySQL (`db.mysql`): só a chamada
do `connect` muda. Os atributos do ORM estão no README do módulo [`orm`](../api/orm.html), e
[ORM](../language/orm.md) tem mais exemplos.
