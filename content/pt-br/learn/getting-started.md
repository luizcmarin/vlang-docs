+++
title = "Primeiros passos"
source = "docs.md#getting-started"
translation_of_hash = "9a3b55eee948d8e3"
+++

# Primeiros passos {#getting-started}

O V pode criar automaticamente a estrutura básica de um projeto para você.
Basta usar um destes comandos no terminal:

* `v init` → adiciona à pasta atual os arquivos necessários para ela virar um projeto V
* `v new abc` → cria um projeto novo na pasta nova `abc`; por padrão, um projeto "hello world".
* `v new --web abcd` → cria um projeto novo na pasta nova `abcd`, usando o modelo veb.

O modelo `v new --web` usa o `veb`, o framework web do V.

Quando rodados num terminal, `v new` e `v init` perguntam a descrição, a versão e a licença do
projeto. Quando a entrada padrão *não* é um terminal (por exemplo, quando ela vem de um pipe ou
de um redirecionamento, como na CI), as perguntas são puladas e os valores padrão são usados, em
vez de ficar esperando uma resposta; nesse caso, o nome do projeto precisa ser passado como
argumento, por exemplo `v new abc`.
