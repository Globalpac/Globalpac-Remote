<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/Globalpac/Globalpac-Remote/main/assets/readme/banner-dark.svg">
    <source media="(prefers-color-scheme: light)" srcset="https://raw.githubusercontent.com/Globalpac/Globalpac-Remote/main/assets/readme/banner-light.svg">
    <img src="https://raw.githubusercontent.com/Globalpac/Globalpac-Remote/main/assets/readme/banner-light.svg" alt="Globalpac Remote v{{VERSION}}" width="900">
  </picture>
</p>

<p align="center">
  <b>Acesso remoto da Globalpac para o atendimento técnico.</b><br>
  Cliente da Globalpac {{VERSION}}, baseado no RustDesk 1.5.3 (AGPL-3.0).<br>
  Servidor gravado: rustdesk.globalpac.com.br
</p>

<p align="center">
  <a href="https://github.com/Globalpac/Globalpac-Remote/releases/latest"><img alt="Última versão" src="https://img.shields.io/github/v/release/Globalpac/Globalpac-Remote?style=flat-square&label=vers%C3%A3o&color=1f6feb"></a>
  <img alt="Plataformas: Windows e Linux" src="https://img.shields.io/badge/plataformas-Windows%20%C2%B7%20Linux-24292f?style=flat-square">
  <img alt="Base: RustDesk 1.5.3" src="https://img.shields.io/badge/base-RustDesk%201.5.3-24292f?style=flat-square">
  <a href="https://github.com/Globalpac/Globalpac-Remote/blob/main/LICENSE"><img alt="Licença AGPL-3.0" src="https://img.shields.io/badge/licen%C3%A7a-AGPL--3.0-24292f?style=flat-square"></a>
</p>

<p align="center">
  <a href="https://github.com/Globalpac/Globalpac-Remote/releases/latest/download/Globalpac-Suporte-Setup.exe"><img src="https://raw.githubusercontent.com/Globalpac/Globalpac-Remote/main/assets/readme/btn-suporte-windows.svg" alt="Baixar o Globalpac-Suporte para Windows (instalador .exe)" width="360"></a>
</p>

<p align="center">
  <a href="https://github.com/Globalpac/Globalpac-Remote/releases/latest/download/Globalpac-Suporte-Portatil.exe"><img src="https://raw.githubusercontent.com/Globalpac/Globalpac-Remote/main/assets/readme/btn-suporte-portatil.svg" alt="Baixar a versão portátil para Windows (.exe, sem instalar)" width="260"></a>
  <a href="https://github.com/Globalpac/Globalpac-Remote/releases/latest/download/Globalpac-Suporte.AppImage"><img src="https://raw.githubusercontent.com/Globalpac/Globalpac-Remote/main/assets/readme/btn-suporte-linux.svg" alt="Baixar o AppImage para Linux (x86_64)" width="260"></a>
  <a href="https://github.com/Globalpac/Globalpac-Remote/releases/latest/download/Globalpac-Acesso-Setup.exe"><img src="https://raw.githubusercontent.com/Globalpac/Globalpac-Remote/main/assets/readme/btn-acesso-windows.svg" alt="Baixar o Globalpac Conecta para Windows (programa do funcionário)" width="260"></a>
</p>

<p align="center">
  <sub>Windows 10 ou superior (servidores: Windows Server 2019 ou superior). Linux x86_64.<br>
  O <b>Conecta</b> fica na máquina do funcionário. Instalar e desinstalar exigem a senha de administrador.</sub>
</p>

> **Aviso do Windows:** se aparecer o SmartScreen ("O Windows protegeu o seu computador"), clique em **Mais informações** e depois em **Executar assim mesmo**. Ele aparece porque o programa ainda não tem certificado de assinatura.

## Programas

São quatro programas, cada um para um público:

| Programa | Para quem | O que faz |
|---|---|---|
| **Globalpac-Suporte** | Cliente externo | Mostra o ID e a senha de uso único. Só recebe atendimento, não conecta a outros computadores. Instala em `C:\Program Files\RustDesk-Globalpac-Suporte` e convive com os outros programas no mesmo PC. |
| **Globalpac-Suporte-Portatil** | Cliente externo | O mesmo Suporte, sem instalação: só abre, mostra o ID e a senha e fecha. |
| **Globalpac Conecta** | Funcionário | O programa do funcionário (arquivo `Globalpac-Acesso-Setup.exe`). Fica na máquina dele: a TI entra sem aceite, com a senha permanente oculta, e o funcionário conecta num Suporte com ID e senha temporária. Instalar, desinstalar e parar o serviço exigem a senha de administrador Globalpac. A pasta, o serviço, o marcador e os arquivos continuam os do Acesso (`C:\Program Files\RustDesk-Globalpac-Acesso`), para o updater subir no lugar. |
| **Globalpac** (Programa de TI) | Equipe de TI | O cliente completo da equipe. Instala em `C:\Program Files\RustDesk-Globalpac`. |

## Atualização

O programa instalado busca a próxima release neste repositório e se substitui, pelo arquivo com versão no nome. O rodapé diz Desenvolvido por Globalpac. Não está assinado, por isso o SmartScreen avisa na primeira abertura.

## Código

- [Globalpac-Remote](https://github.com/Globalpac/Globalpac-Remote) (AGPL-3.0)
- [RustDesk 1.5.3](https://github.com/rustdesk/rustdesk/tree/1.5.3)

---

<p align="center"><sub>© 2026 Globalpac · <a href="https://github.com/Globalpac/Globalpac-Remote/blob/main/LICENSE">AGPL-3.0</a> · Desenvolvido por <a href="https://globalpac.com.br">Globalpac</a></sub></p>
