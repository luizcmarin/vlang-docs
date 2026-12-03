+++
title = "Versão do compilador por projeto com `.vvmrc`"
source = "docs.md#project-local-compiler-versions-with-vvmrc"
translation_of_hash = "c3e2df4f68f62449"
+++

# Versão do compilador por projeto com `.vvmrc` {#project-local-compiler-versions-with-vvmrc}

Se um projeto tem um arquivo `.vvmrc`, comandos como `v run .`, `v run file.v`
ou `v file.v` tentam encontrar a versão do compilador V pedida e repassar o trabalho para ela.
Assim fica mais fácil manter um projeto preso a uma versão conhecida do compilador.

O arquivo deve conter uma versão por projeto, por exemplo:

```text
0.4.12
```

Tanto `0.4.12` quanto `v0.4.12` são aceitos. Os apelidos especiais `latest` e
`current` continuam usando o compilador que está rodando.

O V procura o `.vvmrc` a partir do caminho de destino, subindo pelas pastas, e para nos limites
de repositório e de projeto, como `.git`, `.hg`, `.svn` e `.v.mod.stop`.
