+++
title = "Instalar o V a partir do código-fonte"
source = "docs.md#installing-v-from-source"
translation_of_hash = "bc80068cc78cdb4d"
+++

# Instalar o V a partir do código-fonte {#installing-v-from-source}

A melhor forma de ter o V mais recente é instalá-lo a partir do código-fonte.
É fácil e leva só alguns segundos:
```bash
git clone --depth=1 https://github.com/vlang/v
cd v
make
```

Observação: no Windows, fora do WSL, rode `makev.bat` em vez de `make`, num prompt do CMD.
Observação: no Ubuntu/Debian, talvez seja preciso rodar antes
`sudo apt install git build-essential make`.

Para mais detalhes, veja a seção
[Installing V](https://github.com/vlang/v/blob/master/README.md#installing-v-from-source) no
README.md (em inglês).
