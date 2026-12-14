# Changelog

Versão do cliente Globalpac (a base do RustDesk continua na tag indicada no `NOTICE.md` e em `RUSTDESK_REF`). A versão publicada está em `env.VERSION` nos workflows `windows.yml` e `release.yml`, não num arquivo `VERSION`.

## 1.5.14

Primeira versão com o que entrou na `main` depois da 1.5.13. Quem já tem a 1.5.13 instalada recebe tudo pelo updater.

- Segurança ([#1](https://github.com/Globalpac/Globalpac-Remote/issues/1), PR [#50](https://github.com/Globalpac/Globalpac-Remote/pull/50)): Suporte e Conecta deixam de responder à descoberta na rede local (`enable-lan-discovery` desligado), que expunha ID, hostname, MAC e usuário logado sem autenticação. As máquinas somem da aba de descobertos do Programa de TI; a TI continua achando o Conecta pela agenda. Os workflows de build passam a ter `permissions: contents: read`.
- Marca ([#46](https://github.com/Globalpac/Globalpac-Remote/issues/46)): o nome "RustDesk" sai das telas. O aviso de UAC e a janela de senha passam a dizer Globalpac, Globalpac Suporte ou Globalpac Conecta, conforme o app. O alerta do Firewall do Windows passa a mostrar "Globalpac". O `APP_NAME` técnico, as pastas, o serviço e os arquivos não mudam, então o updater continua atualizando no lugar.
- Marca: o `.exe` baixado (instalador e portátil) deixa de mostrar "RustDesk Remote Desktop" e a Purslane nas propriedades do arquivo. Nome, produto e empresa passam a Globalpac, e o copyright fica "Globalpac. Baseado no RustDesk (AGPL-3.0), © Purslane Tech Pte. Ltd.", mantendo o crédito do RustDesk.
- Base do RustDesk sobe de 1.5.3 para 1.5.4 ([#34](https://github.com/Globalpac/Globalpac-Remote/issues/34)). O `brand/apply.ps1` ganha três ajustes: a âncora do nome do app no `core_main.rs` (a 1.5.4 chama `load_custom_client` duas vezes), o heartbeat volta a passar `url.clone()` para a prévia da tela compilar, e o `sysinfo` volta a enviar `preset-address-book-password`, que a 1.5.4 tirou (rustdesk#17130), para o Conecta continuar entrando na agenda da TI com a senha.
- Base do RustDesk sobe de 1.5.4 para 1.5.5 ([#51](https://github.com/Globalpac/Globalpac-Remote/issues/51)). O `brand/apply.ps1` aplica sem mudanças; o `Cargo.lock` da 1.5.5 só muda a versão do próprio RustDesk.

## 1.5.13

Primeira versão com o que entrou na `main` depois da 1.5.12. Quem já tem a 1.5.12 instalada recebe tudo pelo updater.

- Conecta e agenda compartilhada ([#19](https://github.com/Globalpac/Globalpac-Remote/issues/19)): a máquina com o Conecta entra sozinha na agenda **Globalpac Conecta** do Console, e a TI conecta pelo cliente completo, com login e 2FA, sem digitar senha. Quem já tinha o Conecta troca a senha de conexão uma vez com `--password` e reinicia o PC (`docs/acesso.md`).
- Cliente completo da TI ([#38](https://github.com/Globalpac/Globalpac-Remote/issues/38)): instalar (silencioso e pela tela) e desinstalar passam a exigir a senha de administrador, conferida contra o mesmo hash `GLOBALPAC_INSTALL_PASSWORD_HASH` do Conecta. Na instalação silenciosa, senha ausente ou errada sai com código `3`. A atualização automática (`--update`) não pede a senha; depois dela, desinstalar o cliente completo passa a pedir. O Suporte (instalador e portátil) continua sem senha.
- Prévia da tela no app da TI, em teste ([#20](https://github.com/Globalpac/Globalpac-Remote/issues/20)): situação e miniatura da máquina com o Conecta, por clique ou automática (desligada por padrão). Só o grupo TI com 2FA vê; a imagem não é salva.
- Build: correção da tela de instalação, que não compilava no Dart (#41).

## 1.5.12

Globalpac Conecta: troca da senha de administrador. O build passa a usar o hash novo do secret `GLOBALPAC_INSTALL_PASSWORD_HASH`. Nos PCs que já têm o Conecta, a senha nova passa a valer depois que o updater instala a 1.5.12. Até lá, vale a senha antiga. O update não pede senha. A senha de conexão de cada máquina não muda. O código não muda. `docs/acesso.md` ganha o passo a passo pra gerar o hash no Windows, sem WSL.

## 1.5.11

Globalpac Conecta ([#24](https://github.com/Globalpac/Globalpac-Remote/issues/24)): o Acesso passa a ser o programa do funcionário. O nome visível (janela, atalho, menu Iniciar, Aplicativos e notificação do updater) é **Globalpac Conecta**. A janela do instalador, que nascia como "RustDesk-Globalpac-Acesso - Install", passa a "Globalpac Conecta - Instalar". Em Aplicativos, o nome e o Publisher também ficam "Globalpac Conecta"; a chave de desinstalação continua a técnica. A pasta `C:\Program Files\RustDesk-Globalpac-Acesso`, o serviço, o marcador `globalpac-acesso.txt`, o `APP_NAME` e os arquivos `Globalpac-Acesso-{versão}-x86_64.exe` e `Globalpac-Acesso-Setup.exe` não mudam, então quem já tem o Acesso atualiza no lugar. A saída para um Suporte (ID e senha temporária) já funcionava e continua; a senha permanente segue oculta. Quem também tem o cliente completo no PC do funcionário remove esse cliente na mão. O Suporte e o Programa de TI não mudam de papel.

## 1.5.10

Atualizador ([#30](https://github.com/Globalpac/Globalpac-Remote/issues/30)): quando o check diário acha uma versão nova, o app avisa em uma notificação do Windows (pt-BR) e espera 1 a 2 minutos antes de instalar. Se houver sessão remota ativa, o update é adiado até ela terminar. Depois, reinicia só o serviço e a bandeja, sem abrir a janela principal, e avisa que atualizou. Vale para o cliente completo e o Acesso.

## 1.5.9

Globalpac-Acesso ([#18](https://github.com/Globalpac/Globalpac-Remote/issues/18)): desinstalar exige a senha de administrador (console sem eco quando a senha não vem por variável ou argumento; código de saída 3 quando errada). "Parar serviço" escondido e bloqueado, tela de configurações desligada e DACL do serviço reaplicada na subida. O Suporte e o cliente completo não mudam.

## 1.5.8

Globalpac-Acesso ([#17](https://github.com/Globalpac/Globalpac-Remote/issues/17)): a instalação (silenciosa e pela tela) exige a senha de administrador, conferida contra um hash Argon2id que vem do secret `GLOBALPAC_INSTALL_PASSWORD_HASH`. Cada máquina gera uma senha de conexão aleatória e única. A senha de conexão só muda com a senha de admin (`disable-change-permanent-password=Y`). O Suporte e o cliente completo não mudam.

## 1.5.6

Acrescenta o artefato **Globalpac-Acesso** (acesso não assistido, senha permanente definida na instalação). Convive com o Suporte e com o cliente completo no mesmo PC.

## 1.5.5

O Suporte passa a ter nome próprio (`RustDesk-Globalpac-Suporte`) para conviver com o cliente completo, e ganha a versão portátil. Também publica cópias com nome fixo (`Globalpac-Suporte-Setup.exe`, `Globalpac-Suporte-Portatil.exe`) para o site.

## 1.5.4

Desliga conta, agenda e dispositivos no cliente instalado. Inclui a correção do retorno `null` em `Future<bool?>` no `login.dart`.

## 1.5.3

Troca o ícone e a logo pelo quadrado azul com as duas setas brancas.

## 1.5.2

Troca o rodapé para Desenvolvido por Globalpac. Atualiza o `Cargo.lock` junto com a versão da marca para o `cargo --locked` aceitar o build.

## 1.5.1

Primeira versão em que o programa instalado busca a release deste repositório e se substitui.

## 1.5.0

Primeira release publicada do cliente Windows da Globalpac, baseada no RustDesk 1.5.0.
