# Base, marca, compilação e release

Detalhe técnico para quem mantém o repositório. O resumo está no [README](../README.md).

## Base e marca

Cliente Windows do [RustDesk](https://github.com/rustdesk/rustdesk) 1.5.5 com a marca Globalpac. O rodapé diz **Desenvolvido por Globalpac**. A licença do cliente é a [AGPL-3.0](https://github.com/rustdesk/rustdesk/blob/1.5.4/LICENCE).

Este repositório não copia o código do RustDesk. O GitHub Actions baixa a tag `1.5.5`, aplica `brand/apply.ps1` e compila o `.exe`.

O que a marca muda:

- nome na janela e no instalador: RustDesk-Globalpac (o instalador do Windows não aceita espaço no nome). No Conecta, a janela mostra Globalpac Conecta
- ícone e logo do site
- servidor gravado: `rustdesk.globalpac.com.br`
- chave pública do nosso hbbs

O pacote interno continua a chamar-se `rustdesk.exe`. Na instalação ele é renomeado para `RustDesk-Globalpac.exe`, que é o arquivo do atalho. O Suporte tem nome próprio, `RustDesk-Globalpac-Suporte`, com configuração, IPC e serviço separados, por isso convive com o cliente completo no mesmo PC. Ele instala em `C:\Program Files\RustDesk-Globalpac-Suporte` e permanece só com ID e senha. O cliente completo instala em `C:\Program Files\RustDesk-Globalpac`. O Conecta instala em `C:\Program Files\RustDesk-Globalpac-Acesso`. Não há certificado de assinatura, por isso o Windows SmartScreen avisa na primeira execução.

## Compilar e publicar

O fluxo [Cliente Windows Globalpac](https://github.com/Globalpac/Globalpac-Remote/actions/workflows/windows.yml) corre em cada push na `main` e também pode ser disparado à mão. O fluxo [Cliente Linux Globalpac](https://github.com/Globalpac/Globalpac-Remote/actions/workflows/linux.yml) gera o AppImage x86_64 do Globalpac-Suporte (`.deb` intermediário + AppImage). Quando os artefatos ficam prontos, o fluxo [Publicar release](https://github.com/Globalpac/Globalpac-Remote/actions/workflows/release.yml) publica a versão. O texto da release sai de [`.github/release-notes.md`](../.github/release-notes.md): o job Windows troca `{{VERSION}}` pela versão e publica. O job Linux anexa o AppImage à mesma tag, sem reescrever o texto da release do Windows.

Não existe arquivo `VERSION` neste repositório. A versão (hoje `1.5.14`) está na variável de ambiente `VERSION`, **duplicada** em `.github/workflows/windows.yml`, `.github/workflows/linux.yml` e `.github/workflows/release.yml`. Para lançar uma versão nova, suba o valor **nos três arquivos** (eles precisam ficar iguais), faça push na `main`, espere o `windows.yml` (e, no Linux, o `linux.yml`) terminar e o `release.yml` publica sozinho via `workflow_run` (somente quando a corrida da `main` conclui com sucesso). Também é possível disparar o `release.yml` à mão, passando o `run_id` da corrida e o `platform` (`windows` ou `linux`).

O histórico de versões está no [`CHANGELOG.md`](CHANGELOG.md). A 1.5.7 sobe a base para o RustDesk 1.5.4, e a base hoje é a 1.5.5. A licença do binário e o código correspondente do RustDesk 1.5.5 estão no [`NOTICE.md`](NOTICE.md) (AGPL-3.0).

Para atualizar a base do RustDesk: altere `RUSTDESK_REF` em `windows.yml`, `linux.yml` e `upstream.yml`, e confira se `brand/apply.ps1` ainda aplica todos os patches (cada substituição exige exatamente uma ocorrência). O README, o `NOTICE.md` e o [`.github/release-notes.md`](../.github/release-notes.md) citam a tag da base; atualize esses textos junto. O fluxo [Aviso RustDesk oficial](https://github.com/Globalpac/Globalpac-Remote/actions/workflows/upstream.yml) compara a release de `rustdesk/rustdesk` com `RUSTDESK_REF`. Se a oficial for maior, abre uma issue. Não altera a base nem compila.

O que `brand/apply.ps1` altera no código baixado do RustDesk:

- nome na janela e no instalador: RustDesk-Globalpac (o instalador do Windows não aceita espaço no nome). No Conecta, a janela, o atalho e a notificação dizem Globalpac Conecta; a pasta e o serviço continuam RustDesk-Globalpac-Acesso
- ícone e logo do site
- servidor gravado: `rustdesk.globalpac.com.br` (em `libs/hbb_common/src/config.rs`)
- chave pública do nosso hbbs (no mesmo ficheiro; se o hbbs mudar, troque o valor nesse patch)
- rodapé **Desenvolvido por Globalpac**
- conta e agenda desligadas no Suporte e no Conecta; ligadas só no cliente completo (Programa de TI), com `api-server` do Console em `https://rustdesk.globalpac.com.br` ([#19](https://github.com/Globalpac/Globalpac-Remote/issues/19)). O Conecta grava o mesmo `api-server`, sem login de conta, só para entrar na agenda da TI
- modo Suporte / Acesso conforme o nome do ficheiro, o marcador ou a variável de ambiente
- prévia da tela (POC da #20): copia `brand/rust/src/globalpac_preview.rs`, acrescenta a captura GDI e o envio em `src/common.rs` e lê o campo `globalpac_preview` da resposta do heartbeat em `src/hbbs_http/sync.rs`. Só o Conecta responde. No cliente completo (Flutter), copia `brand/flutter/globalpac_preview.dart` e `globalpac_preview_ui.dart` para `flutter/lib/common/widgets/` e liga a miniatura, a chave e o item **Prévia** na agenda com quatro âncoras de uma linha em `peer_card.dart`, `address_book.dart` e `ab_model.dart`. O Suporte e o Conecta não mostram a tela. Detalhes em [previa-tela.md](previa-tela.md)
- tela de carregamento na partida da janela principal, no padrão `PageLoading` do `@globalpac-ti/ui` 0.12.0: copia `brand/flutter/globalpac_loading.dart` e acrescenta duas âncoras em `flutter/lib/main.dart`. Detalhes em [carregamento.md](carregamento.md)

O pacote interno continua a chamar-se `rustdesk.exe`. Na instalação ele é renomeado para `RustDesk-Globalpac.exe`, que é o arquivo do atalho. O Suporte tem nome próprio, `RustDesk-Globalpac-Suporte`, com configuração, IPC e serviço separados, por isso convive com o cliente completo no mesmo PC. Ele instala em `C:\Program Files\RustDesk-Globalpac-Suporte` e permanece só com ID e senha. O cliente completo (Programa de TI) instala em `C:\Program Files\RustDesk-Globalpac`. O Conecta instala em `C:\Program Files\RustDesk-Globalpac-Acesso`. Não há certificado de assinatura, por isso o Windows SmartScreen avisa na primeira execução.

O Suporte e o Conecta não têm login de conta. O cliente completo entra com a conta do Globalpac Console (usuário, senha e 2FA), não com o SSO do Hermes, que não se aplica.

Artefatos:


- `Globalpac-Suporte-{versão}-x86_64.exe` é o do cliente externo, instalável. Abre o ID e a senha de uso único, no estilo QuickSupport. Não deixa ligar a outros computadores.
- `Globalpac-Suporte-Portatil-{versão}-x86_64.exe` é o mesmo Suporte sem instalação: só roda.
- `Globalpac-Acesso-{versão}-x86_64.exe` (e o nome fixo `Globalpac-Acesso-Setup.exe`) é o Globalpac Conecta, o programa do funcionário. Instala o serviço só com a senha de administrador Globalpac, gera uma senha de conexão aleatória por máquina e também conecta num Suporte com ID e senha temporária. O nome visível é Globalpac Conecta; o arquivo não muda.
- `Globalpac-{versão}-x86_64.exe` é o Programa de TI, o cliente completo da equipe.

A compilação corre no runner do GitHub Actions. Não é preciso ter Rust, Flutter nem Visual Studio localmente.

## README e assets

O README segue o padrão de README da Globalpac (variante app com downloads), mantido no repositório interno `GLOBALPAC-DEVELOPMENT`, em `docs/padroes/readme/`. O banner e os botões são SVGs versionados em `assets/readme/`, gerados por `assets/readme/gerar-assets.mjs` a partir de `assets/readme/readme-assets.json`. Nada depende de host externo, só dos badges do shields.io.

Ao lançar uma versão nova:

1. Suba `VERSION` nos três workflows (`windows.yml`, `linux.yml`, `release.yml`), como descrito acima.
2. Troque `versao` em `assets/readme/readme-assets.json` e rode `node assets/readme/gerar-assets.mjs assets/readme/readme-assets.json` para regenerar o banner.
3. No README, atualize o `alt` do banner, a linha de tamanhos e os cards de **Novidades** com o texto do `CHANGELOG.md`. Os tamanhos saem da API da release: `gh api repos/Globalpac/Globalpac-Remote/releases/latest --jq '.assets[] | "\(.name) \(.size)"'`.

Os workflows `windows.yml` e `linux.yml` ignoram mudanças só em `*.md`, `docs/**` e `assets/readme/**` (`paths-ignore`). Assim, ajustar README, docs ou os assets não gera build nem republica a release. Mexer em qualquer outro arquivo, inclusive nos próprios workflows, continua disparando o build.
