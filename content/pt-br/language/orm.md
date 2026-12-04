+++
title = "ORM"
source = "docs.md#orm"
translation_of_hash = "b819b293f57660cd"
+++

# ORM {#orm}

(Ainda está em fase alfa)

> **Aviso de descontinuação:** a API de chamadas de função (`orm_fn`;
> `orm.new_query[T]` / `QueryBuilder`) está descontinuada e será removida
> da biblioteca padrão depois de **17/08/2027**, passando a ser mantida num
> repositório separado. Em código novo, prefira a sintaxe `sql` embutida
> mostrada abaixo. Os avisos de descontinuação do compilador começam em
> **18/02/2027**; até lá, o compilador mostra um aviso de migração. Detalhes em
> https://github.com/vlang/v/issues/27001.

O V tem um ORM (mapeamento objeto-relacional) embutido que suporta SQLite, MySQL e Postgres, e
logo vai suportar MS SQL e Oracle.

O ORM do V traz várias vantagens:

- Uma sintaxe só para todos os dialetos SQL. (Migrar de um banco para outro fica muito mais
  fácil.)
- As consultas são montadas com a sintaxe do V. (Não é preciso aprender outra sintaxe.)
- Segurança. (Todas as consultas são tratadas automaticamente para evitar SQL injection.)
- Verificação em tempo de compilação. (Evita erros de digitação que só apareceriam em tempo
  de
  execução.)
- Legibilidade e simplicidade. (Você não precisa interpretar à mão o resultado de uma consulta
  e
  depois montar à mão os objetos a partir dele.)

```v
import db.sqlite

// define um nome de tabela próprio. O padrão é o nome da struct (diferencia maiúsculas)
@[table: 'customers']
struct Customer {
	id        int @[primary; serial] // um campo `id` do tipo inteiro precisa ser o primeiro campo
	name      string
	nr_orders int
	country   ?string
}

db := sqlite.connect('customers.db')!

// Dá para criar tabelas a partir das structs. Por exemplo, a consulta abaixo gera um SQL assim:
// CREATE TABLE IF NOT EXISTS `Customer` (
//      `id` INTEGER PRIMARY KEY,
//      `name` TEXT NOT NULL,
//      `nr_orders` INTEGER NOT NULL,
//      `country` TEXT
// )
sql db {
	create table Customer
}!

// insere um novo cliente:
new_customer := Customer{
	name:      'Bob'
	country:   'uk'
	nr_orders: 10
}
sql db {
	insert new_customer into Customer
}!

us_customer := Customer{
	name:      'Martin'
	country:   'us'
	nr_orders: 5
}
sql db {
	insert us_customer into Customer
}!

none_country_customer := Customer{
	name:      'Dennis'
	country:   none
	nr_orders: 2
}
sql db {
	insert none_country_customer into Customer
}!

// atualiza um cliente:
sql db {
	update Customer set nr_orders = nr_orders + 1 where name == 'Bob'
}!

// select count(*) from customers
nr_customers := sql db {
	select count from Customer
}!
println('number of all customers: ${nr_customers}')

// A sintaxe do V pode ser usada para montar consultas:
uk_customers := sql db {
	select from Customer where country == 'uk' && nr_orders > 0 order by id desc limit 10
}!
println('We found a total of ${uk_customers.len} customers matching the query.')
for c in uk_customers {
	println('customer: ${c.id}, ${c.name}, ${c.country}, ${c.nr_orders}')
}

// Dá para selecionar só os campos que você precisa. O resultado continua sendo `[]Customer`,
// e os campos não selecionados ficam com o valor zero.
partial_customers := sql db {
	select id, name from Customer where nr_orders > 0
}!
println(partial_customers)

none_country_customers := sql db {
	select from Customer where country is none
}!
println('We found a total of ${none_country_customers.len} customers, with no country set.')
for c in none_country_customers {
	println('customer: ${c.id}, ${c.name}, ${c.country}, ${c.nr_orders}')
}

// apaga um cliente
sql db {
	delete from Customer where name == 'Bob'
}!
```

Mais exemplos e a documentação estão em
[vlib/orm](https://github.com/vlang/v/tree/master/vlib/orm).

## Erros ao compilar com o SQLite {#troubleshooting-compilation-problems-with-sqlite}

Em **qualquer plataforma** (Windows, Linux, macOS), você pode rodar:

`v vlib/db/sqlite/install_thirdparty_sqlite.vsh`

Isso baixa o código-fonte amalgamado do SQLite e o coloca em `v/thirdparty/sqlite`. Depois o V
o compila automaticamente durante o seu build.

No **Linux**, você também pode instalar o pacote de desenvolvimento do sistema:

- Debian/Ubuntu: `sudo apt install -y libsqlite3-dev`
- Fedora/RHEL: `sudo dnf -y install sqlite-devel`
- Arch: `sudo pacman -S sqlite`

## CLI interativo do SQLite {#interactive-sqlite-cli}

O V traz um CLI do SQLite embutido (`v sqlite`), escrito em V, que substitui o `sqlite3`:

```sh
v sqlite mydb.db
```

Ele oferece um REPL completo, com histórico e completar com Tab, 9 modos de saída, `.dump`,
`.import`/`.export`, `.backup`, controle de sessão e ferramentas de esquema. Rode `.help` dentro
do REPL para ver a lista completa de comandos.

## Métodos de conveniência {#convenience-methods}

O módulo `db.sqlite` traz métodos auxiliares para consultas comuns:

```v ignore
db.tables()!         // lista os nomes de todas as tabelas do usuário
db.columns('users')! // nomes das colunas de uma tabela
db.schema('users')!  // instrução(ões) CREATE
db.db_size()!        // tamanho do arquivo em bytes
```

## Usando o pacote `sqlite` do VPM {#using-the-sqlite-vpm-package}
O V também mantém o pacote [`sqlite`](https://vpm.vlang.io/packages/sqlite) no VPM.
Ele embute o código amalgamado do SQLite, mas fora isso tem a mesma API do `db.sqlite`.

A vantagem é que você não precisa instalar um pacote ou biblioteca SQLite separado no sistema, o
que pode ser mais difícil no Windows ou em sistemas baseados em musl. A desvantagem é que a
compilação pode ficar um pouco mais lenta, já que ele compila o SQLite em C junto com o seu
código.

Para instalar, rode:
```sh
v install sqlite
```
Depois, no seu código, use:
```v ignore
import sqlite
```
em vez de:
```v ignore
import db.sqlite
```
