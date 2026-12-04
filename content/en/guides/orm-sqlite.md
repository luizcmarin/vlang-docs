+++
title = "ORM and SQLite"
+++

# ORM and SQLite

V has an ORM built into the language: you describe a table with a struct and write queries
with `sql db { ... }`, checked by the compiler. This guide uses SQLite, which keeps the whole
database in one file and needs no server.

## Install SQLite

The `db.sqlite` module needs the SQLite C library. The simplest way, on any system, is to let
V download it into its own folder. In the folder where V is installed, run:

```bash
v vlib/db/sqlite/install_thirdparty_sqlite.vsh
```

This is needed once per V installation. On Linux you can install the system package instead
(`sudo apt install libsqlite3-dev` or `sudo dnf install sqlite-devel`); macOS already has it.

## A table of books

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

	// Raw SQL is still there when you need it
	rows := db.exec('SELECT title, year FROM books')!
	for row in rows {
		println(row.vals)
	}
}
```

The first run prints:

```text
1: The C Programming Language (1978)
2 books from 1980 on
Structure and Interpretation of Computer Programs: SICP
The C Programming Language: -
total: 2
['The C Programming Language', '1988']
```

## The struct is the table

- `@[table: 'books']` names the table; without it, the table takes the struct's name in
  lower case (`book`).
- `@[primary; sql: serial]` makes `id` the primary key, numbered by the database.
  Leave it out when inserting.
- `@[unique]` forbids two rows with the same value.
- A normal field becomes a `NOT NULL` column. An option field (`?string`) can be `NULL`, and
  is read back as `none`.
- `create table Book` creates the table only if it does not exist yet, so it is safe to run
  at every start.

## Queries

- `select from Book where ... order by ... limit ...` returns a `[]Book`.
- `select count from Book` returns an `int`.
- `insert book into Book` takes a variable, not a struct literal.
- `update Book set field = value where ...` and `delete from Book where ...` change rows.
- In `where`, V variables are used directly (`year >= min_year`). They are sent as
  parameters, never pasted into the SQL text, so there is no SQL injection.

Each `sql db { }` block returns a result: end it with `!`, or handle the error with `or { }`.
Run the program twice and you will see why: the second time, `@[unique]` refuses the book that
is already there, and the `or` block reports it instead of stopping the program.

## Other databases

The same `sql db { }` code works with PostgreSQL (`db.pg`) and MySQL (`db.mysql`): only the
`connect` call changes. The ORM attributes are listed in the README of the
[`orm`](../api/orm.html) module, and [ORM](../language/orm.md) has more examples.
