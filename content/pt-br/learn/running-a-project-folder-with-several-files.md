+++
title = "Rodar uma pasta de projeto com vários arquivos"
source = "docs.md#running-a-project-folder-with-several-files"
translation_of_hash = "78e33a3a824ab375"
+++

# Rodar uma pasta de projeto com vários arquivos {#running-a-project-folder-with-several-files}

Imagine que você tem uma pasta com vários arquivos .v, em que um deles
contém a sua função `main()` e os outros têm funções auxiliares.
Eles podem estar organizados por assunto, mas *ainda não* estão estruturados
o bastante para virar módulos separados e reutilizáveis, e você quer compilar
todos num programa só.

Desde que esses arquivos estejam na mesma pasta e declarem o mesmo módulo
(normalmente `module main`, no caso de uma aplicação), você pode chamar as funções
auxiliares diretamente a partir dos outros arquivos. Não é preciso dar `import`
nos arquivos `.v` vizinhos.

Em outras linguagens, você teria que usar includes ou um sistema de build
para listar todos os arquivos, compilá-los separadamente em arquivos objeto
e depois ligá-los num executável final.

No V, porém, você compila e roda a pasta inteira de arquivos .v de uma vez,
usando só `v run .`. Passar parâmetros também funciona, então você pode
fazer: `v run . --yourparam some_other_stuff`

O comando acima primeiro compila os seus arquivos num único programa (com o nome
da sua pasta/projeto) e depois executa o programa, passando
`--yourparam some_other_stuff` para ele como parâmetros de linha de comando.

O seu programa pode então usar os parâmetros de linha de comando assim:

```v
import os

println(os.args)
```

> [!NOTE]
> Depois de uma execução bem-sucedida, o V apaga o executável gerado. Se quiser
> mantê-lo, use `v -keepc run .`, ou simplesmente compile manualmente com `v .` .

> [!NOTE]
> As opções do compilador V devem vir *antes* do comando `run`. Tudo o que vem depois do
> arquivo/pasta de código-fonte é passado ao programa como está: o V não processa esses
> argumentos.
