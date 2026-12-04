+++
title = "Publicando um pacote"
translation_of_hash = "f512758c9c568968"
+++

# Publicando um pacote {#publishing-a-package}

Um pacote do V é um repositório git com um arquivo `v.mod`. Depois de registrado no
[VPM](https://vpm.vlang.io/), qualquer pessoa o instala com `v install`. Este guia cria uma
pequena biblioteca, a `slugify`, e a deixa pronta para publicar. A referência está em
[Gerenciamento de pacotes](../tools/package-management.md).

## 1. Crie a biblioteca {#1-create-the-library}

```bash
v new --lib slugify
cd slugify
```

O `--lib` cria uma biblioteca em vez de um programa: o `slugify.v` com `module slugify`, um
teste de exemplo em `tests/`, o `v.mod` e um repositório git. Troque o `slugify.v` por:

```v oksyntax
module slugify

// slug transforma um título num slug próprio para URL:
// letras ASCII minúsculas e dígitos, separados por um único `-`.
// Exemplo: slug('Hello, World!') == 'hello-world'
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

Só o que é `pub` pode ser usado pelos outros. Todo o resto é privado do módulo.

## 2. Teste como um usuário testaria {#2-test-it-as-a-user-would}

Troque o teste de exemplo pelo `tests/slug_test.v`:

```v oksyntax
import slugify

fn test_slug() {
	assert slugify.slug('Hello, World!') == 'hello-world'
	assert slugify.slug('  V  is   fun ') == 'v-is-fun'
	assert slugify.slug('') == ''
}
```

Este teste usa `import slugify`, então enxerga só a API pública.

```bash
v test .
```

## 3. Confira o estilo e a documentação {#3-check-style-and-documentation}

```bash
v fmt -w .
v vet .
v doc -comments .
```

O `v vet` avisa sobre uma `pub fn` sem comentário, e o `v doc` mostra o que os usuários vão ler:

```text
module slugify

fn slug(title string) string
    slug transforma um título num slug próprio para URL: letras ASCII minúsculas e dígitos, ...
```

Acrescente um `README.md` dizendo o que o pacote faz, com um exemplo. É a primeira coisa que as
pessoas veem no GitHub, no VPM e no `v doc`.

## 4. Preencha o `v.mod` {#4-fill-in-vmod}

```v ignore
Module {
	name: 'slugify'
	description: 'Turns titles into URL-friendly slugs.'
	version: '0.1.0'
	license: 'MIT'
	dependencies: []
}
```

- `name` é o nome do módulo, o que se usa no `import`.
- `version` segue o versionamento semântico: mude o primeiro número quando quebrar a API.
- `dependencies` lista os pacotes do VPM de que o seu precisa, como `['nedpals.args']`.

## 5. Envie para o GitHub {#5-push-to-github}

Crie um repositório **público** no GitHub e depois:

```bash
git add .
git commit -m "First version"
git remote add origin https://github.com/YOUR_USER/slugify
git push -u origin main
git tag v0.1.0
git push origin v0.1.0
```

A tag marca a versão. Os usuários podem pedi-la com `v install YOUR_USER.slugify@v0.1.0`, e
faixas de versão como `@^0.1.0` escolhem entre as tags.

## 6. Registre no VPM {#6-register-it-on-vpm}

Abra <https://vpm.vlang.io/new>, entre com a sua conta do GitHub e informe o nome do pacote e o
endereço do repositório. Confira os dois com cuidado: o registro **não pode ser editado** depois
de enviado.

O pacote passa a ser instalado como `YOUR_USER.slugify`:

```bash
v install YOUR_USER.slugify
```

```v ignore
import your_user.slugify

fn main() {
	println(slugify.slug('My First Post'))
}
```

No GitHub, acrescente os tópicos `vlang` e `vlang-package` ao repositório, para as pessoas o
encontrarem.

## Antes de instalar pelo VPM {#before-installing-from-vpm}

Dá para usar o pacote antes de registrá-lo, direto do git:

```bash
v install --git https://github.com/YOUR_USER/slugify
```
