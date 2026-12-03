+++
title = "O compilador padrão"
source = "docs.md#the-default-compiler"
translation_of_hash = "9bc64a100ea8938c"
+++

# O compilador padrão {#the-default-compiler}

Em todas as plataformas nativas, o executável `v` principal contém o compilador padrão, cujo
código-fonte fica em `vlib/v`. Todo build C direto, inclusive quando o compilador compila a si
mesmo, é feito dentro do mesmo processo. A interface de linha de comando continua em `cmd/v`; o
`test` é tratado pelo compilador padrão, e as ferramentas externas são compiladas primeiro com
ele.

As ferramentas externas ficam em cache no diretório de cache do V do usuário. Recompilar uma
ferramenta remove builds antigos e mantém os builds atuais feitos com outras opções e outros
checkouts. A limpeza só aceita arquivos de metadados comuns, abertos sem seguir links simbólicos.
No Unix, ela também confere o dono do arquivo antes de ler outra entrada do cache.

Builds C em cache preservam as dependências dos módulos reaproveitados e regeneram as
declarações e os literais de que o código alterado do programa precisa, inclusive chaves de map
que são arrays de tamanho fixo. Builds `v run` com cache já aquecido mantêm literais de string
compartilhados e novos sem definições C duplicadas. Programas que usam `v.reflection` em tempo de
execução analisam de novo as declarações originais para preservar os metadados dos
arquivos-fonte enquanto reaproveitam os objetos em cache que podem ser reaproveitados. Novas
tentativas que analisam de novo o código-fonte de módulos em cache preservam os valores de
`V3_CACHE_FORCE_SOURCE` definidos por quem chamou, tanto na compilação quanto na execução do
programa.

O cache experimental de recibos de builds sem mudança vem desativado. Defina
`V3_ENABLE_UNCHANGED_BUILD_CACHE=1` para ativá-lo; `-nocache` e
`V3_DISABLE_UNCHANGED_BUILD_CACHE=1` o desativam. A restauração antecipada do executável feita
por ele ainda não acompanha todo o ambiente de compilação, a busca de módulos nem as entradas
do linker nativo. Deixe-o desativado quando essas entradas puderem mudar entre um build e outro. A
monomorfização em paralelo também continua opcional, com `V3_PARALLEL_MONOMORPHIZE=1`, enquanto
o despacho de interfaces genéricas aninhadas é validado.

O `oldv --command` roda um comando de shell no repositório que foi baixado, usando `sh -c`
no Unix e `cmd /c` no Windows. Os comandos podem usar operadores de shell como `&&`,
pipes e redirecionamento; o `oldv` retorna o código de saída do comando.
