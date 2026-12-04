+++
title = "Command-line apps with flag"
+++

# Command-line apps with flag

This guide builds a small command-line program, `greet`, that reads options such as
`--name Ana` and `-t 2`, prints its own help and reports wrong input.
It uses the `flag` module, which fills a struct from the command line.

## The program

Create a project and replace `main.v` with:

```bash
v new greet
cd greet
```

```v
module main

import flag
import os

@[name: 'greet']
@[version: '1.0.0']
@[xdoc: 'Prints a greeting.']
struct Config {
	name  string = 'World' @[short: n; xdoc: 'Who to greet']
	times int    = 1       @[short: t; xdoc: 'How many times']
	shout bool             @[short: s; xdoc: 'Print in upper case']
	help  bool             @[short: h; xdoc: 'Show this help']
}

fn main() {
	config, rest := flag.to_struct[Config](os.args, skip: 1) or {
		eprintln(err.msg())
		exit(1)
	}
	if config.help {
		println(flag.to_doc[Config]()!)
		exit(0)
	}
	if rest.len > 0 {
		eprintln('unknown arguments: ${rest}')
		exit(1)
	}
	mut msg := 'Hello, ${config.name}!'
	if config.shout {
		msg = msg.to_upper()
	}
	for _ in 0 .. config.times {
		println(msg)
	}
}
```

## How it works

- Each field of `Config` is an option. The field `name` becomes `--name`; a field such as
  `dry_run` would become `--dry-run`.
- `@[short: n]` adds the short form `-n`. `@[only: n]` would accept *only* `-n`.
- The default value of the field (`= 'World'`) is used when the option is not given.
- A `bool` field is a switch: `--shout` makes it `true`, and it takes no value.
- `flag.to_struct[Config](os.args, skip: 1)` reads the arguments. `skip: 1` skips
  `os.args[0]`, which is the program's own path. It returns the filled struct and the
  arguments that did not match any field.
- When a value has the wrong type (`-t abc`), `to_struct` returns an error, and the `or`
  block prints it and exits with code 1.
- `flag.to_doc[Config]()` writes the help text from the attributes.

## Try it

```bash
v -o greet .
./greet
./greet --name Ana -t 2 --shout
./greet --times=3 -n Caio
./greet -h
./greet -t abc
```

The output of `./greet --name Ana -t 2 --shout`:

```text
HELLO, ANA!
HELLO, ANA!
```

The output of `./greet -h`:

```text
greet 1.0.0
-----------------------------------------------
Prints a greeting.

Options:
  -n, --name <string>       Who to greet

  -t, --times <int>         How many times

  -s, --shout               Print in upper case

  -h, --help                Show this help
```

And `./greet -t abc` prints this and exits with code 1:

```text
can not assign non-integer value `abc` from flag `-t` to `Config.times`
```

## Exit codes

`exit(0)` means success and any other number means failure. Scripts and CI use this code,
so return `1` (or another non-zero code) whenever the program could not do its job.
Write error messages with `eprintln`, which goes to standard error and does not mix with
the normal output.

## Going further

- Positional arguments, such as the file names in `greet a.txt b.txt`, come back in `rest`.
- Repeated options (`-v -v -v`) and arrays (`-w 1 -w 2`) are supported. See the README of
  the [`flag`](../api/flag.html) module.
- For programs with subcommands, like `git commit` or `v test`, use the
  [`cli`](../api/cli.html) module.
