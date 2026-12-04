+++
title = "Writing tests"
+++

# Writing tests

V has a test runner built in: no library or configuration is needed. This guide tests a
small module and shows the patterns you will use most. The reference is in
[Testing](../tools/testing.md).

## The code to test

A project with a module `mathx`, in the folder `mathx/`:

```v oksyntax
module mathx

// parse_percent turns '42%' into 42.
pub fn parse_percent(s string) !int {
	if !s.ends_with('%') {
		return error('missing %: ${s}')
	}
	n := s.trim_right('%').int()
	return clamp(n, 0, 100)
}

fn clamp(n int, lo int, hi int) int {
	return if n < lo {
		lo
	} else if n > hi {
		hi
	} else {
		n
	}
}
```

## The tests

Tests go in a file whose name ends in `_test.v`, next to the code: `mathx/mathx_test.v`.

```v oksyntax
module mathx

fn testsuite_begin() {
	println('starting the mathx tests')
}

fn testsuite_end() {
	println('done')
}

// A private function can be tested, because this file is in the same module.
fn test_clamp() {
	assert clamp(5, 0, 10) == 5
	assert clamp(-1, 0, 10) == 0
	assert clamp(99, 0, 10) == 10
}

fn test_parse_percent_table() {
	cases := {
		'0%':   0
		'42%':  42
		'150%': 100
	}
	for input, want in cases {
		got := parse_percent(input)!
		assert got == want, 'input: ${input}'
	}
}

fn test_parse_percent_error() {
	parse_percent('42') or {
		assert err.msg() == 'missing %: 42'
		return
	}
	assert false, 'expected an error'
}

// A test can return an error with `!`: if it does, the test fails.
fn test_with_result() ! {
	assert parse_percent('7%')! == 7
}
```

What each part does:

- Every function named `test_...` is a test. It takes no arguments.
- `assert condition` fails the test when the condition is false. After a comma, a message
  explains which case failed: useful in loops.
- The **table** in `test_parse_percent_table` checks many inputs with one loop. Adding a case
  is adding a line.
- To test an **error**, call the function with `or { }`, check `err.msg()` inside and `return`;
  if no error came, `assert false` fails the test.
- `testsuite_begin` and `testsuite_end`, if present, run once before and after all the tests
  of the file: open a temporary database there, for example.
- A test file with `module mathx` can see the private functions of `mathx`. A test file with
  `import mathx` instead sees only what is `pub`, as a user of the module would.

## Run them

```bash
v test .
```

```text
---- Testing... ----------------------------------------------------------------
OK     556.157 ms .../mathx/mathx_test.v
--------------------------------------------------------------------------------
Summary for all V _test.v files: 1 passed, 1 total.
```

| Task | Command |
|---|---|
| All the tests below a folder | `v test .` |
| One file | `v test mathx/mathx_test.v` |
| Only some tests | `v test . -run-only test_clamp` (accepts `*` and `,`) |
| Each test and its asserts | `v -stats test mathx/` |

## When a test fails

If the table said `'42%': 41`, the output would be:

```text
FAIL   644.181 ms .../mathx/mathx_test.v
mathx/mathx_test.v:26: fn test_parse_percent_table
   > assert got == want, 'input: ${input}'
     Left value (len: 2): `42`
    Right value (len: 2): `41`
        Message: input: 42%
```

V shows the line, the `assert`, the value on each side and the message. That is why plain
`assert a == b` is enough: there is no need for `assert_equal` functions.

## Tips

- Keep each test independent: it should pass alone and in any order.
- Write temporary files under `os.temp_dir()` and remove them at the end.
- In CI, `v test .` exits with a non-zero code when any test fails.
