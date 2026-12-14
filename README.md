<!-- Padrão de README Globalpac (variante app com downloads). Guia: GLOBALPAC-DEVELOPMENT/docs/padroes/readme -->
<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/readme/banner-dark.svg">
    <source media="(prefers-color-scheme: light)" srcset="assets/readme/banner-light.svg">
    <img src="assets/readme/banner-light.svg" alt="Globalpac Remote v1.5.14" width="900">
  </picture>
</p>

<p align="center">
  <b>Acesso remoto da Globalpac para o atendimento técnico.</b><br>
  O Suporte fica com o cliente, o Conecta fica com o funcionário e o cliente completo fica com a TI.
</p>

<p align="center">
  <a href="https://github.com/Globalpac/Globalpac-Remote/releases/latest"><img alt="Última versão" src="https://img.shields.io/github/v/release/Globalpac/Globalpac-Remote?style=flat-square&label=vers%C3%A3o&color=1f6feb"></a>
  <img alt="Plataformas: Windows e Linux" src="https://img.shields.io/badge/plataformas-Windows%20%C2%B7%20Linux-24292f?style=flat-square">
  <img alt="Base: RustDesk 1.5.5" src="https://img.shields.io/badge/base-RustDesk%201.5.5-24292f?style=flat-square">
  <a href="LICENSE"><img alt="Licença AGPL-3.0" src="https://img.shields.io/badge/licen%C3%A7a-AGPL--3.0-24292f?style=flat-square"></a>
</p>

<p align="center">
  <a href="https://github.com/Globalpac/Globalpac-Remote/releases/latest/download/Globalpac-Suporte-Setup.exe"><img src="assets/readme/btn-suporte-windows.svg" alt="Baixar o Globalpac-Suporte para Windows (instalador .exe)" width="360"></a>
</p>

<p align="center">
  <a href="https://github.com/Globalpac/Globalpac-Remote/releases/latest/download/Globalpac-Suporte-Portatil.exe"><img src="assets/readme/btn-suporte-portatil.svg" alt="Baixar a versão portátil para Windows (.exe, sem instalar)" width="260"></a>
  <a href="https://github.com/Globalpac/Globalpac-Remote/releases/latest/download/Globalpac-Suporte.AppImage"><img src="assets/readme/btn-suporte-linux.svg" alt="Baixar o AppImage para Linux (x86_64)" width="260"></a>
  <a href="https://github.com/Globalpac/Globalpac-Remote/releases/latest/download/Globalpac-Acesso-Setup.exe"><img src="assets/readme/btn-acesso-windows.svg" alt="Baixar o Globalpac Conecta para Windows (programa do funcionário)" width="260"></a>
</p>

<p align="center">
  <sub>Windows 10 ou superior (servidores: Windows Server 2019 ou superior). Linux x86_64.<br>
  O <b>Conecta</b> fica na máquina do funcionário. Instalar e desinstalar exigem a senha de administrador.</sub>
</p>

> **Aviso do Windows:** se aparecer o SmartScreen ("O Windows protegeu o seu computador"), clique em **Mais informações** e depois em **Executar assim mesmo**. Ele aparece porque o programa ainda não tem certificado de assinatura.

## ✨ Novidades

Versão [1.5.14](https://github.com/Globalpac/Globalpac-Remote/releases/tag/v1.5.14) (nome Globalpac em todas as telas e no `.exe`, base RustDesk 1.5.5 e máquinas fora da descoberta na rede local), com a agenda da TI sem senha da [1.5.13](https://github.com/Globalpac/Globalpac-Remote/releases/tag/v1.5.13), a troca de senha da [1.5.12](https://github.com/Globalpac/Globalpac-Remote/releases/tag/v1.5.12), o que a [1.5.11](https://github.com/Globalpac/Globalpac-Remote/releases/tag/v1.5.11) trouxe e o que o Acesso já garantia em [1.5.9](https://github.com/Globalpac/Globalpac-Remote/releases/tag/v1.5.9) e [1.5.8](https://github.com/Globalpac/Globalpac-Remote/releases/tag/v1.5.8). O Suporte e o Programa de TI não mudam de papel. Histórico completo no [CHANGELOG](CHANGELOG.md).

<table>
  <tr>
    <td width="50%" valign="top"><b>👤 Globalpac Conecta</b><br><sub>v1.5.11</sub><br>O programa do funcionário. Janela, atalho e notificação passam a se chamar Globalpac Conecta.</td>
    <td width="50%" valign="top"><b>🔁 Atualiza no lugar</b><br><sub>v1.5.11</sub><br>Pasta, serviço e arquivos do Acesso continuam os mesmos. Quem já tem o Acesso sobe pelo updater.</td>
  </tr>
  <tr>
    <td width="50%" valign="top"><b>🔐 Desinstalar só com senha</b><br><sub>v1.5.9</sub><br>Desinstalar exige a senha de administrador. Senha errada sai com código 3 e não remove nada.</td>
    <td width="50%" valign="top"><b>🛑 Sem "Parar serviço"</b><br><sub>v1.5.9</sub><br>O botão fica escondido e o serviço ignora pedidos de parada vindos da tela.</td>
  </tr>
  <tr>
    <td width="50%" valign="top"><b>🔑 Instalar exige senha</b><br><sub>v1.5.8</sub><br>A instalação confere a senha de administrador contra um hash Argon2id.</td>
    <td width="50%" valign="top"><b>🎲 Senha única e oculta</b><br><sub>v1.5.8</sub><br>Cada computador gera a própria senha de conexão. Ela não aparece na tela.</td>
  </tr>
</table>

## O que é

O **Globalpac Remote** é o cliente [RustDesk](https://github.com/rustdesk/rustdesk) 1.5.5 com a marca Globalpac, apontado para o servidor da empresa (`rustdesk.globalpac.com.br`). Este repositório não copia o código do RustDesk: o GitHub Actions baixa a tag oficial, aplica `brand/apply.ps1` e compila os executáveis.

São quatro programas, cada um para um público:

| Programa | Para quem | O que faz |
|---|---|---|
| **Globalpac-Suporte** (instalador e portátil) | Cliente externo | Mostra um ID e uma senha de uso único. Só recebe atendimento, não conecta a outros computadores. |
| **Globalpac Conecta** | Funcionário | O Acesso na máquina do funcionário. A TI entra sem aceite, com senha permanente oculta. O funcionário conecta num Suporte com ID e senha temporária. O arquivo continua `Globalpac-Acesso-Setup.exe`. |
| **Globalpac** (cliente completo) | Equipe de TI | Programa de TI. Conecta nos computadores. É o arquivo que se chama só `Globalpac-...exe`. |
| **Globalpac-Suporte.AppImage** | Cliente no Linux | Mesmo Suporte, para Linux x86_64, sem instalar. |

## Como usar

### Cliente: instalar o Suporte

Use o **instalador** (fica instalado no computador) ou a **versão portátil** (roda sem instalar, é só abrir). Não use o arquivo que se chama só `Globalpac-...exe`: esse é o cliente da equipe.

**No Windows, com o instalador:**

1. Execute o `Globalpac-Suporte-Setup.exe`.
2. Clique em **Next** e aceite os termos.
3. Mantenha o diretório padrão, `C:\Program Files\RustDesk-Globalpac-Suporte`, e clique em **Next**. Para mudar, clique em **Change…** e escolha outra pasta.
4. Clique em **Install**. Ao terminar, o Globalpac-Suporte está pronto para usar.

**No Linux:** baixe o `Globalpac-Suporte.AppImage` (também publicado como `Globalpac-Suporte-{versão}-x86_64.AppImage`), torne o arquivo executável com `chmod +x Globalpac-Suporte.AppImage` e abra. O nome do arquivo ativa o modo Suporte (ID e senha de uso único). Pode ser preciso ter FUSE (`libfuse2` no Ubuntu/Debian).

### Cliente: passar o ID e a senha ao suporte

1. Abra o **Globalpac-Suporte**.
2. Na tela principal aparecem o **ID** e a **senha** de uso único.
3. Envie os dois para o suporte da Globalpac. Não compartilhe com outras pessoas.
4. Aguarde a conexão. Não feche o programa enquanto o atendimento estiver em andamento.

O Globalpac-Suporte serve só para receber o atendimento. Ele não conecta a outros computadores.

### Funcionário: conectar num Suporte

1. Abra o **Globalpac Conecta**.
2. No painel da direita, digite o ID do Suporte e conecte.
3. Informe a senha temporária que a outra pessoa passou.
4. A senha permanente deste computador não aparece nessa tela e não é a senha dessa conexão.

## Globalpac Conecta (programa do funcionário)

O **Globalpac Conecta** é o Acesso na máquina do funcionário. Fica instalado, sobe com o Windows e deixa a TI entrar a qualquer momento, sem um clique de aceite. O mesmo programa serve para o funcionário conectar num Suporte, com ID e senha temporária. Não substitui o Globalpac-Suporte: o Suporte continua só com senha de uso único, para o atendimento pontual de um cliente.

Na tela o nome é Globalpac Conecta. Por baixo continua o Acesso: pasta `C:\Program Files\RustDesk-Globalpac-Acesso`, serviço `RustDesk-Globalpac-Acesso`, marcador `globalpac-acesso.txt` e arquivos `Globalpac-Acesso-Setup.exe` e `Globalpac-Acesso-{versão}-x86_64.exe`. Assim o updater troca a versão no lugar, e os links fixos de download não mudam.

### Termo de ciência do funcionário

O Conecta só deve ser instalado com a ciência de quem usa o computador. O dono dessa instalação é o funcionário. Antes de instalar, a pessoa precisa saber que:

- o programa fica instalado como serviço do Windows e inicia com a máquina;
- a TI da Globalpac pode ver e usar a tela sem alguém estar na frente do computador e sem um clique de aceite;
- o acesso da TI usa uma senha permanente própria da máquina (aleatória ou definida pela TI com a senha de administrador), que não aparece para o funcionário;
- o computador é cadastrado na agenda compartilhada da TI, no Console da Globalpac, com o nome do PC e a senha de conexão da máquina, e o Console registra quem lê a agenda;
- o funcionário pode, pelo mesmo programa, conectar num Suporte informando um ID e uma senha temporária;
- para encerrar o acesso da TI, é preciso desinstalar o Conecta, e a desinstalação exige a senha de administrador da TI (fechar a janela não encerra o serviço);
- o funcionário não consegue remover nem parar o programa sozinho.

No computador de um cliente externo, use apenas o Globalpac-Suporte. Esse pede o ID e a senha temporária e fica aberto durante o atendimento.

### Instalar (TI)

Desde a 1.5.8, instalar o Conecta exige a **senha de administrador Globalpac**. Senha errada ou ausente recusa a instalação, sem gravar nada. Cada máquina gera sozinha uma senha de conexão aleatória e única, que não aparece na tela, na saída nem no log. A instalação silenciosa, os códigos de saída, a troca da senha de conexão e a geração do hash estão em [docs/acesso.md](docs/acesso.md).

### Conectar sem digitar a senha (TI)

A máquina com o Conecta entra sozinha na agenda **Globalpac Conecta** do [Console](https://github.com/Globalpac/Globalpac-Remote-Console). A TI entra no cliente completo **Globalpac** com usuário, senha e 2FA e conecta clicando na máquina, sem digitar senha e sem aceite. Só o cliente completo tem conta e agenda; o Conecta e o Suporte continuam sem login.

Para testar:

1. Instale o Conecta desta versão num PC de teste (senha de administrador). Se o PC já tinha o Conecta, troque a senha de conexão uma vez com `--password` e reinicie o PC.
2. No Console, confira que a máquina apareceu na agenda **Globalpac Conecta**.
3. No computador da TI, instale o cliente completo **Globalpac**, faça o login de conta com usuário, senha e código do 2FA, abra a agenda e clique na máquina.

O passo a passo completo, o que o Console precisa ter antes e as conferências de segurança estão em [docs/acesso.md](docs/acesso.md#agenda-compartilhada-e-console-da-ti).

### Prévia da tela no app da TI (POC, em teste)

Em teste na [#20](https://github.com/Globalpac/Globalpac-Remote/issues/20), sem release. No app **Globalpac** da TI (o cliente completo), a agenda mostra a **situação** e uma **miniatura da tela** de cada máquina com o Conecta, em dois modos:

- **Miniatura automática:** um quadradinho no cartão, atualizado a cada 15 s, só nos cartões visíveis (até 12 por vez), parado com o app minimizado ou sem foco. Vem **desligada**; cada pessoa da TI liga a sua na chave **Miniatura automática**, no painel da agenda, e a escolha fica salva no app.
- **Clique:** o item **Prévia** no menu do cartão abre uma janela com a imagem e a situação.

O Conecta tira **uma** captura por pedido e não manda imagem com a tela bloqueada. A imagem não fica salva na máquina, no servidor, no Console nem no app (só na memória). Só o grupo da TI, com 2FA, vê, conferido no servidor a cada pedido. A auditoria grava cada pedido do clique; no automático grava **um evento ao ligar e outro ao desligar**, com a contagem de capturas, e nenhum por captura. O Suporte e o Conecta não mostram nada disso. Arquitetura, custo, riscos e o passo a passo de teste estão em [docs/previa-tela.md](docs/previa-tela.md).

### Desinstalar e parar o serviço (senha de administrador)

Desde a 1.5.9, o Conecta só desinstala com a senha de administrador Globalpac:

- `--uninstall`, o atalho de desinstalar e a entrada "Desinstalar" do Windows pedem a senha. Se ela não vier por `GLOBALPAC_ADMIN_PASSWORD` ou `--admin-password`, abre um console que pede a senha sem mostrar o que se digita. Senha errada mostra o aviso, fica registrada no log local (sem o valor) e sai com código `3`, sem remover nada.
- O "Parar serviço" some da tela e da bandeja (`hide-stop-service=Y`), e o serviço ignora pedidos de parada vindos da tela ou do IPC. A tela de configurações fica desligada (`disable-settings=Y`).
- Na subida, o serviço reaplica a DACL (`sc sdset`): só SYSTEM e Administradores param, mudam ou apagam o serviço; usuários comuns só consultam o estado.

Desinstalação silenciosa pela TI, como administrador:

```powershell
$env:GLOBALPAC_ADMIN_PASSWORD = Read-Host "Senha de admin Globalpac"
& "C:\Program Files\RustDesk-Globalpac-Acesso\RustDesk-Globalpac-Acesso.exe" --uninstall
Remove-Item Env:GLOBALPAC_ADMIN_PASSWORD
```

Limite: um administrador do Windows sempre consegue remover o programa (matar o processo como SYSTEM, `sc delete`, apagar arquivos). A proteção vale contra o usuário comum; para valer de verdade, as máquinas precisam de usuários sem admin local. O termo de ciência deve dizer que o funcionário não consegue remover o programa sozinho.

### Quem já tem o Acesso ou o cliente completo

Quem já tem o Acesso não desinstala. O updater troca a versão no mesmo lugar. Depois da atualização, a janela e o atalho passam a se chamar Globalpac Conecta. A pasta e o serviço continuam `RustDesk-Globalpac-Acesso`.

Quem também tem o cliente completo (Programa de TI) no computador do funcionário remove esse cliente na mão. O Conecta não remove nenhum outro programa.

1. Abra Configurações do Windows, Aplicativos.
2. Desinstale o que se chama **RustDesk-Globalpac** (o cliente completo, sem a palavra Acesso e sem o nome Conecta).
3. Não desinstale **RustDesk-Globalpac-Acesso** nem **Globalpac Conecta**.
4. O cliente completo também pede a senha de administrador para desinstalar (a mesma do Conecta) a partir da versão que traz essa mudança. Confirme a remoção e deixe o Conecta instalado.

## Estrutura

```text
.
├── brand/                 # marca aplicada sobre o RustDesk (apply.ps1, ícones, logo, auth e prévia em Rust, telas da prévia em Flutter)
├── assets/readme/         # banner e botões deste README (SVG) e o gerador deles
├── docs/
│   ├── acesso.md          # Conecta: instalação silenciosa, senha de conexão, hash Argon2id, agenda
│   ├── compilar.md        # base RustDesk, o que a marca muda, workflows, versão e release
│   └── previa-tela.md     # prévia da tela no app da TI (POC da #20)
├── .github/workflows/     # windows.yml, linux.yml, release.yml, upstream.yml, brand-tests.yml
├── CHANGELOG.md           # histórico de versões
├── NOTICE.md              # origem do código e licença (AGPL-3.0)
└── LICENSE
```

**Compilar e publicar:** o `windows.yml` e o `linux.yml` rodam a cada push na `main` (os dois ignoram mudanças só em `*.md` e `docs/**`) e o `release.yml` publica a versão gravada neles. A versão está duplicada nos três workflows e também no banner deste README. O passo a passo, a troca da base do RustDesk e o que `brand/apply.ps1` altera estão em [docs/compilar.md](docs/compilar.md).

## Contribuir

- **Issues:** descreva o problema ou a proposta, o sistema afetado e como reproduzir. Nunca cole senhas, hashes ou valores de `.env`.
- **Branch:** `feature/nome-curto`, `fix/nome-curto` ou `docs/nome-curto`, em minúsculas e sem acentos. Não faça push direto na `main`.
- **Commits:** [Conventional Commits](https://www.conventionalcommits.org/) (`feat(acesso): ...`, `fix(linux): ...`, `docs(readme): ...`).
- **Pull request:** resumo, como testar e checklist. Referencie a issue com `Refs #N`. Use `Closes #N` só quando o merge entrega tudo o que a issue pede.
- **Revisão:** pelo menos uma pessoa revisa antes do merge. O merge na `main` dispara o build e a publicação da versão, então confira a versão antes de aprovar.
- **README:** siga o [padrão de README da Globalpac](docs/compilar.md#readme-e-assets). Se mudar a versão ou os botões, rode o gerador de assets.

---

<p align="center"><sub>© 2026 Globalpac · <a href="LICENSE">AGPL-3.0</a> · <a href="NOTICE.md">NOTICE</a> · Desenvolvido por <a href="https://globalpac.com.br">Globalpac</a></sub></p>
