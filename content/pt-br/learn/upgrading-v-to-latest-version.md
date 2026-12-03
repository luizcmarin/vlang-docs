+++
title = "Atualizar o V para a versão mais recente"
source = "docs.md#upgrading-v-to-latest-version"
translation_of_hash = "3217ba422546f2fe"
+++

# Atualizar o V para a versão mais recente {#upgrading-v-to-latest-version}

Se o V já está instalado na máquina, ele pode ser atualizado para a versão mais recente com o
atualizador embutido do próprio V. Para isso, rode o comando `v up`. Ele também atualiza os
binários do TCC que vêm junto com o V, usados para compilar C rapidamente. O `v up` pergunta ao
repositório do TCC em qual revisão está o branch do pacote; se ela não mudou, o checkout do TCC
não é baixado nem regravado, e o `v up` avisa que o TCC já está atualizado. No Linux, um pacote
do TCC mais antigo e compatível continua no lugar enquanto a revisão no upstream não muda e ele
ainda passa na verificação de compatibilidade com a máquina. Atualizações repetidas preservam
os metadados dos seus arquivos. Quando nenhum commit de um branch que não mudou serve para a
máquina, o V continua usando o compilador do sistema sem verificar o branch de novo; rode
`make fresh_tcc` para verificar outra vez, por exemplo depois de atualizar o sistema. No macOS, os
builds com TCC usam diretamente a barreira de threads em tempo de execução do TCC, inclusive
quando o C pré-processado identifica ARM64 só com `__arm64__`.

Depois de uma atualização bem-sucedida que muda o checkout do V ou o TCC, ou que recompila o
compilador, o `v up` roda `v wipe-cache` para limpar os caches de módulos, objetos, arquivos
temporários e ferramentas compiladas. Quando nada muda, os caches são preservados. Se não for
possível descobrir a revisão do TCC, os caches são limpos por precaução. Os builds seguintes
recriam os caches de que precisam. Configurações de build e seletores de teste registrados antes
não são reaplicados. Uma falha na limpeza do cache faz o `v up` falhar. No Windows, o atualizador
em cache termina antes que o seu inicializador limpe os caches, para que o executável em uso não
bloqueie a limpeza. Falhas na limpeza são informadas pelo inicializador.

O `make` também prepara de antemão o pacote do módulo `builtin` da configuração de teste
padrão, incluindo `strings`, `strconv`, `hash` e `bits`. Builds de teste compatíveis reaproveitam
esses objetos quando o programa introduz novos tipos de erro, mantendo as dependências de IDs de
despacho de erros do `builtin`. Colisões de hash no despacho mantêm a dependência completa do
tipo de erro. Sem um coletor de lixo empacotado, essa preparação usa `-gc none`; uma opção
`-gc` explícita tem prioridade. Se faltar o objeto de outro módulo, esse módulo é recompilado e
os módulos em cache compatíveis são mantidos. Nomes locais ignorados continuam estáveis quando
cabeçalhos em cache substituem arquivos-fonte, de modo que módulos analisados de novo podem
reaproveitar objetos C idênticos. Opções do compilador, mudanças no código-fonte e mudanças
nas dependências continuam invalidando os objetos afetados.

O auxiliar nativo sem estado que o `os` usa para monitorar descritores de arquivo aceita cache de
módulos e compilação C em paralelo. Suas dependências são acompanhadas pelos manifestos do
compilador C; o V não inspeciona cabeçalhos C para deduzir a quem eles pertencem.

Caminhos de cache relativos são resolvidos a partir do diretório em que o `v up` foi chamado.
Quando `VCACHE` não está definida, isso inclui o diretório `.cache` dentro da primeira entrada
de `VMODULES`, ou `~/.vmodules/.cache` por padrão. A limpeza para e retorna um status diferente de
zero se não conseguir remover ou recriar uma pasta de cache. O
[utilitário de atualização do cache de módulos](../vlib/v/util/cache_refresh/README.md), que é
separado, documenta suas APIs de inventário e de reaplicação.

O `v up` informa quais skills de agente ficaram para trás com a nova revisão, já que uma nova
revisão pode trazer cópias atualizadas delas. Ele não grava nada: as skills pertencem ao
usuário, e atualizar o compilador não é permissão para sobrescrevê-las. Use
`-skills` para atualizar as que não foram editadas localmente, ou rode
`v skills update --global` para escolher quais.

O aviso se refere às skills instaladas para a máquina inteira, por isso o
`v skills update` precisa de `--global` para agir sobre elas; sozinho, ele usa por padrão o
diretório do projeto, que é outra instalação. Skills com mudanças locais
e skills instaladas antes de o V registrar o que instalou são informadas nos dois casos
e deixadas como estão; veja `v skills update` mais adiante.
