<!-- Padrão de README Globalpac (variante app com downloads). Guia: GLOBALPAC-DEVELOPMENT/docs/padroes/readme -->
<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/readme/banner-dark.svg">
    <source media="(prefers-color-scheme: light)" srcset="assets/readme/banner-light.svg">
    <img src="assets/readme/banner-light.svg" alt="Globalpac Remote v1.5.9" width="900">
  </picture>
</p>

<p align="center">
  <b>Acesso remoto da Globalpac para o atendimento técnico.</b><br>
  Abra o programa, envie o ID e a senha para o suporte e aguarde a conexão.
</p>

<p align="center">
  <a href="https://github.com/Globalpac/Globalpac-Remote/releases/latest"><img alt="Última versão" src="https://img.shields.io/github/v/release/Globalpac/Globalpac-Remote?style=flat-square&label=vers%C3%A3o&color=1f6feb"></a>
  <img alt="Plataformas: Windows e Linux" src="https://img.shields.io/badge/plataformas-Windows%20%C2%B7%20Linux-24292f?style=flat-square">
  <img alt="Base: RustDesk 1.5.3" src="https://img.shields.io/badge/base-RustDesk%201.5.3-24292f?style=flat-square">
  <a href="LICENSE"><img alt="Licença AGPL-3.0" src="https://img.shields.io/badge/licen%C3%A7a-AGPL--3.0-24292f?style=flat-square"></a>
</p>

<p align="center">
  <a href="https://github.com/Globalpac/Globalpac-Remote/releases/latest/download/Globalpac-Suporte-Setup.exe"><img src="assets/readme/btn-suporte-windows.svg" alt="Baixar o Globalpac-Suporte para Windows (instalador .exe)" width="360"></a>
</p>

<p align="center">
  <a href="https://github.com/Globalpac/Globalpac-Remote/releases/latest/download/Globalpac-Suporte-Portatil.exe"><img src="assets/readme/btn-suporte-portatil.svg" alt="Baixar a versão portátil para Windows (.exe, sem instalar)" width="260"></a>
  <a href="https://github.com/Globalpac/Globalpac-Remote/releases/latest/download/Globalpac-Suporte.AppImage"><img src="assets/readme/btn-suporte-linux.svg" alt="Baixar o AppImage para Linux (x86_64)" width="260"></a>
  <a href="https://github.com/Globalpac/Globalpac-Remote/releases/latest/download/Globalpac-Acesso-Setup.exe"><img src="assets/readme/btn-acesso-windows.svg" alt="Baixar o Globalpac-Acesso para Windows (uso da TI)" width="260"></a>
</p>

<p align="center">
  <sub>Tamanhos da v1.5.9: instalador 24,8 MB · portátil 24,8 MB · AppImage 84,6 MB · Acesso 24,8 MB.<br>
  Windows 10 ou superior (servidores: Windows Server 2019 ou superior). Linux x86_64. O <b>Acesso</b> é para a TI e exige a senha de administrador.</sub>
</p>

> **Aviso do Windows:** se aparecer o SmartScreen ("O Windows protegeu o seu computador"), clique em **Mais informações** e depois em **Executar assim mesmo**. Ele aparece porque o programa ainda não tem certificado de assinatura.

## ✨ Novidades

Versões [1.5.9](https://github.com/Globalpac/Globalpac-Remote/releases/tag/v1.5.9) e [1.5.8](https://github.com/Globalpac/Globalpac-Remote/releases/tag/v1.5.8), do **Globalpac-Acesso** (o Suporte e o cliente completo não mudam). Histórico completo no [CHANGELOG](CHANGELOG.md).

<table>
  <tr>
    <td width="50%" valign="top"><b>🔐 Desinstalar só com senha</b><br><sub>v1.5.9</sub><br>Desinstalar exige a senha de administrador. Senha errada sai com código 3 e não remove nada.</td>
    <td width="50%" valign="top"><b>🛑 Sem "Parar serviço"</b><br><sub>v1.5.9</sub><br>O botão fica escondido e o serviço ignora pedidos de parada vindos da tela.</td>
  </tr>
  <tr>
    <td width="50%" valign="top"><b>🛡️ Serviço protegido</b><br><sub>v1.5.9</sub><br>Configurações desligadas e permissões do serviço reaplicadas a cada subida.</td>
    <td width="50%" valign="top"><b>🔑 Instalar exige senha</b><br><sub>v1.5.8</sub><br>A instalação confere a senha de administrador contra um hash Argon2id.</td>
  </tr>
  <tr>
    <td width="50%" valign="top"><b>🎲 Senha única por máquina</b><br><sub>v1.5.8</sub><br>Cada computador gera a própria senha de conexão, aleatória e forte.</td>
    <td width="50%" valign="top"><b>🔒 Senha só muda com a de admin</b><br><sub>v1.5.8</sub><br>A senha de conexão não pode ser trocada pela tela, só com a senha de administrador.</td>
  </tr>
</table>

## O que é

O **Globalpac Remote** é o cliente [RustDesk](https://github.com/rustdesk/rustdesk) 1.5.3 com a marca Globalpac, apontado para o servidor da empresa (`rustdesk.globalpac.com.br`). Este repositório não copia o código do RustDesk: o GitHub Actions baixa a tag oficial, aplica `brand/apply.ps1` e compila os executáveis.

São quatro programas, cada um para um público:

| Programa | Para quem | O que faz |
|---|---|---|
| **Globalpac-Suporte** (instalador e portátil) | Cliente externo | Mostra um ID e uma senha de uso único. Só recebe atendimento, não conecta a outros computadores. |
| **Globalpac-Acesso** | TI | Acesso não assistido, com senha permanente por máquina. Instalar e desinstalar exigem a senha de administrador. |
| **Globalpac** (cliente completo) | Equipe | Conecta aos computadores dos clientes. É o arquivo que se chama só `Globalpac-...exe`. |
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

## Globalpac-Acesso (acesso não assistido)

O **Globalpac-Acesso** é um quarto artefato, separado do Suporte e do cliente completo. Serve para o TI instalar no computador e, depois, entrar a qualquer momento com uma senha permanente, sem alguém precisar aceitar a conexão. Não substitui o Globalpac-Suporte: o Suporte continua só com senha de uso único, para atendimento pontual.


### Termo de ciência do cliente

O acesso não assistido só deve ser instalado com o consentimento informado de quem usa o computador. A pessoa precisa saber, antes da instalação, que:

- o programa fica instalado como serviço do Windows e inicia com a máquina;
- o TI da Globalpac pode ver e usar a tela sem alguém estar na frente do computador e sem um clique de aceite;
- o acesso usa uma senha permanente própria da máquina (aleatória ou definida pelo TI com a senha de administrador), não a senha de uso único do Suporte;
- para encerrar esse tipo de acesso, é preciso desinstalar o Globalpac-Acesso, e a desinstalação exige a senha de administrador da TI (fechar a janela não encerra o serviço);
- a pessoa não consegue remover nem parar o programa sozinha.

Sem esse aceite, use apenas o Globalpac-Suporte, que exige passar o ID e a senha temporária e deixar o programa aberto durante o atendimento.


### Instalar (TI)

Desde a 1.5.8, instalar o Acesso exige a **senha de administrador Globalpac**. Senha errada ou ausente recusa a instalação, sem gravar nada. Cada máquina gera sozinha uma senha de conexão aleatória e única, que não aparece na tela, na saída nem no log. A instalação silenciosa, os códigos de saída, a troca da senha de conexão e a geração do hash estão em [docs/acesso.md](docs/acesso.md).

### Desinstalar e parar o serviço (senha de administrador)

Desde a 1.5.9, o Acesso só desinstala com a senha de administrador Globalpac:

- `--uninstall`, o atalho "Uninstall" e a entrada "Desinstalar" do Windows pedem a senha. Se ela não vier por `GLOBALPAC_ADMIN_PASSWORD` ou `--admin-password`, abre um console que pede a senha sem mostrar o que se digita. Senha errada mostra o aviso, fica registrada no log local (sem o valor) e sai com código `3`, sem remover nada.
- O "Parar serviço" some da tela e da bandeja (`hide-stop-service=Y`), e o serviço ignora pedidos de parada vindos da tela ou do IPC. A tela de configurações fica desligada (`disable-settings=Y`).
- Na subida, o serviço reaplica a DACL (`sc sdset`): só SYSTEM e Administradores param, mudam ou apagam o serviço; usuários comuns só consultam o estado.

Desinstalação silenciosa pela TI, como administrador:

```powershell
$env:GLOBALPAC_ADMIN_PASSWORD = Read-Host "Senha de admin Globalpac"
& "C:\Program Files\RustDesk-Globalpac-Acesso\RustDesk-Globalpac-Acesso.exe" --uninstall
Remove-Item Env:GLOBALPAC_ADMIN_PASSWORD
```

Limite: um administrador do Windows sempre consegue remover o programa (matar o processo como SYSTEM, `sc delete`, apagar arquivos). A proteção vale contra o usuário comum; para valer de verdade, as máquinas precisam de usuários sem admin local. O termo de ciência deve dizer que a pessoa não consegue remover o programa sozinha.

## Estrutura

```text
.
├── brand/                 # marca aplicada sobre o RustDesk (apply.ps1, ícones, logo, auth em Rust)
├── assets/readme/         # banner e botões deste README (SVG) e o gerador deles
├── docs/
│   ├── acesso.md          # Acesso: instalação silenciosa, senha de conexão, hash Argon2id, agenda
│   └── compilar.md        # base RustDesk, o que a marca muda, workflows, versão e release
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
