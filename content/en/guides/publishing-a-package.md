+++
title = "Publishing a package"
+++

# Publishing a package

A V package is a git repository with a `v.mod` file. Once it is registered on
[VPM](https://vpm.vlang.io/), anyone can install it with `v install`. This guide creates a small
library, `slugify`, and gets it ready to publish. The reference is in
[Package management](../tools/package-management.md).

## 1. Create the library

```bash
v new --lib slugify
cd slugify
```

`--lib` creates a library instead of a program: `slugify.v` with `module slugify`, an example
test in `tests/`, the `v.mod` and a git repository. Replace `slugify.v` with:

```v oksyntax
module slugify

// slug turns a title into a URL-friendly slug:
// lower case ASCII letters and digits, separated by single `-`.
// Example: slug('Hello, World!') == 'hello-world'
pub fn slug(title string) string {
	mut out := []u8{cap: title.len}
	mut dash := false
	for c in title.to_lower().bytes() {
		if c.is_letter() || c.is_digit() {
			if dash && out.len > 0 {
				out << `-`
			}
			out << c
			dash = false
		} else {
			dash = true
		}
	}
	return out.bytestr()
}
```

Only what is `pub` can be used by others. Everything else is private to the module.

## 2. Test it as a user would

Replace the example test with `tests/slug_test.v`:

```v oksyntax
import slugify

fn test_slug() {
	assert slugify.slug('Hello, World!') == 'hello-world'
	assert slugify.slug('  V  is   fun ') == 'v-is-fun'
	assert slugify.slug('') == ''
}
```

This test uses `import slugify`, so it sees only the public API.

```bash
v test .
```

## 3. Check style and documentation

```bash
v fmt -w .
v vet .
v doc -comments .
```

`v vet` warns about a `pub fn` without a comment, and `v doc` shows what users will read:

```text
module slugify

fn slug(title string) string
    slug turns a title into a URL-friendly slug: lower case ASCII letters and digits, ...
```

Add a `README.md` with what the package does and one example. It is the first thing people
see on GitHub, on VPM and in `v doc`.

## 4. Fill in `v.mod`

```v ignore
Module {
	name: 'slugify'
	description: 'Turns titles into URL-friendly slugs.'
	version: '0.1.0'
	license: 'MIT'
	dependencies: []
}
```

- `name` is the module name, the one used in `import`.
- `version` follows semantic versioning: change the first number when you break the API.
- `dependencies` lists the VPM packages yours needs, such as `['nedpals.args']`.

## 5. Push to GitHub

Create a **public** repository on GitHub, then:

```bash
git add .
git commit -m "First version"
git remote add origin https://github.com/YOUR_USER/slugify
git push -u origin main
git tag v0.1.0
git push origin v0.1.0
```

The tag marks the version. Users can ask for it with `v install YOUR_USER.slugify@v0.1.0`,
and version ranges such as `@^0.1.0` pick from the tags.

## 6. Register it on VPM

Open <https://vpm.vlang.io/new>, log in with your GitHub account and give the package name and
the repository URL. Check both carefully: the entry **cannot be edited** after it is sent.

The package is then installed as `YOUR_USER.slugify`:

```bash
v install YOUR_USER.slugify
```

```v ignore
import your_user.slugify

fn main() {
	println(slugify.slug('My First Post'))
}
```

On GitHub, add the topics `vlang` and `vlang-package` to the repository, so people find it.

## Before installing from VPM

Someone can use the package before it is registered, straight from git:

```bash
v install --git https://github.com/YOUR_USER/slugify
```
