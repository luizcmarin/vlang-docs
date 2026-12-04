+++
title = "Compilando para iOS"
source = "docs.md#compiling-for-ios"
translation_of_hash = "c1b6075dee5e4aa5"
+++

# Compilando para iOS {#compiling-for-ios}

O V pode gerar para iOS quando roda no macOS. As ferramentas de linha de comando do Xcode
precisam estar instaladas (`xcode-select --install`); o V usa o `xcrun` para encontrar o SDK do
iOS e configura o compilador C automaticamente.

Para compilar para um aparelho de verdade (arm64):

```shell
v -os ios hello.v
```

Para compilar para o simulador do iOS (x86_64 / arm64):

```shell
v -os ios -simulator hello.v
```

Por baixo dos panos, o V chama `xcrun --sdk iphoneos --show-sdk-path` (ou `iphonesimulator`,
com `-simulator`), passa ao clang `-isysroot` e as opções `-arch` adequadas e acrescenta
`-miphoneos-version-min` / `-miphonesimulator-version-min` e `-fobjc-arc`, para que o C gerado
seja compilado como Objective-C.

A saída é um executável Mach-O, o que basta para rodá-lo num aparelho com jailbreak ou por um
depurador. Mas, para instalá-lo num iPhone comum, você também precisa empacotar o executável
num `.app`, assiná-lo e instalá-lo com as ferramentas da Apple.
Um fluxo típico:

```shell
# 1. Gere a partir do V o C voltado para iOS. A opção `-os ios` é necessária para
#    incluir os ramos `$if ios { ... }` e os arquivos específicos do iOS.
v -os ios -gc none -o build/main.c .

# 2. Compile para o aparelho com o clang do Xcode e ligue os frameworks
#    que o seu app usa (UIKit, Foundation, AVFoundation, ...)
sdk="$(xcrun --sdk iphoneos --show-sdk-path)"
xcrun --sdk iphoneos clang \
    -x objective-c \
    -fobjc-arc \
    -arch arm64 \
    -isysroot "$sdk" \
    -miphoneos-version-min=15.0 \
    -framework Foundation \
    -framework UIKit \
    -lobjc \
    build/main.c \
    -o build/MyApp.app/MyApp

# 3. Coloque um Info.plist ao lado do executável e assine com a sua
#    identidade de desenvolvimento (veja `security find-identity -v -p codesigning`)
codesign --force --sign "Apple Development: you@example.com (TEAMID)" \
    --entitlements entitlements.plist \
    build/MyApp.app

# 4. Instale e inicie num aparelho conectado
udid="$(xcrun devicectl list devices | awk '/connected/ {print $NF; exit}')"
xcrun devicectl device install app    --device "$udid" build/MyApp.app
xcrun devicectl device process launch --device "$udid" com.example.myapp
```

O aparelho deve estar desbloqueado, autorizado (confiável) e com o Modo de Desenvolvedor
ligado (`Ajustes → Privacidade e Segurança → Modo de Desenvolvedor`, no iOS 16 ou mais novo).
Um Apple ID gratuito adicionado em Xcode → Settings → Accounts basta para assinar builds de
desenvolvimento.

No código V, você pode proteger os trechos específicos do iOS com `$if ios { ... }` e
acrescentar dependências de frameworks do mesmo jeito que faria com qualquer biblioteca
Objective-C, por exemplo:

```v ignore
#flag -framework UIKit
#flag -framework Foundation
```
