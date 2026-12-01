# Acesso não assistido (Globalpac-Acesso): instalação e administração

Detalhe técnico do **Globalpac-Acesso** para a TI. O resumo, o termo de ciência e a seção de desinstalar ficam no [README](../README.md#globalpac-acesso-acesso-não-assistido).

## Como o TI instala (senha de administrador)

Desde a 1.5.8, instalar o Acesso exige a **senha de administrador Globalpac**. Ela é diferente da senha de conexão:

- **Senha de administrador**: só a TI conhece. O `.exe` traz apenas um hash Argon2id dela (vindo do secret `GLOBALPAC_INSTALL_PASSWORD_HASH` do GitHub Actions), nunca a senha. Senha errada ou ausente = instalação recusada, sem gravar nada.
- **Senha de conexão**: na primeira subida do serviço, cada máquina gera uma senha forte, aleatória e única. Ela não aparece na tela, na saída nem no log. A forma de a TI usar essa senha sem digitar fica para a [#19](https://github.com/Globalpac/Globalpac-Remote/issues/19) (address book do console). Até lá, a TI pode definir a senha de conexão de forma controlada, sempre com a senha de admin.

Instalação silenciosa, em um prompt elevado. Passe a senha de admin pela variável `GLOBALPAC_ADMIN_PASSWORD`, que não fica salva na linha de comando do processo:

```powershell
$env:GLOBALPAC_ADMIN_PASSWORD = Read-Host "Senha de admin Globalpac"
.\Globalpac-Acesso-Setup.exe --silent-install
# Opcional: definir a senha de conexão em vez da aleatória
.\Globalpac-Acesso-Setup.exe --silent-install --password "SENHA-DE-CONEXAO"
Remove-Item Env:GLOBALPAC_ADMIN_PASSWORD
```

Também é aceito `--admin-password "SENHA-ADMIN"`, mas esse valor fica visível na lista de processos enquanto o comando roda. Códigos de saída do `--silent-install`: `0` ok, `1` falha na instalação, `3` senha de admin incorreta, `4` instalou, mas não gravou a senha de conexão informada.

Pela janela do instalador (dois cliques no `Globalpac-Acesso-Setup.exe`), a tela pede a senha de administrador antes de instalar. Senha errada mostra o aviso e não instala.

Para trocar a senha de conexão depois, como administrador e com a senha de admin:

```powershell
$env:GLOBALPAC_ADMIN_PASSWORD = Read-Host "Senha de admin Globalpac"
& "C:\Program Files\RustDesk-Globalpac-Acesso\RustDesk-Globalpac-Acesso.exe" --password "NOVA-SENHA-DE-CONEXAO"
Remove-Item Env:GLOBALPAC_ADMIN_PASSWORD
```

A senha de conexão não pode ser trocada pela tela do Acesso (`disable-change-permanent-password=Y`) nem pelo `--password` sem a senha de admin. Nenhuma das duas senhas deve ser commitada, colada em issue ou gravada no binário.


## Como gerar o hash (TI)

Gere o hash Argon2id numa máquina de confiança, com parâmetros fortes (mínimo `m=65536`, `t=3`; o build recusa menos que isso), e salve só o resultado no secret `GLOBALPAC_INSTALL_PASSWORD_HASH` do repositório. Exemplo com o `argon2` da linha de comando (pacote `argon2` no Linux/WSL):

```bash
read -rs SENHA && printf '%s' "$SENHA" | argon2 "$(openssl rand -base64 16)" -id -t 3 -m 16 -p 1 -e; unset SENHA
```

A senha precisa ser longa (frase de 5 palavras ou mais), porque o hash fica dentro do `.exe` e pode ser atacado offline. Trocar a senha exige uma release nova. Sem o secret, o build da `main` falha; em outros branches o Acesso sai recusando toda instalação.

Pasta de instalação: `C:\Program Files\RustDesk-Globalpac-Acesso`. Nome interno e serviço: `RustDesk-Globalpac-Acesso`. Convive com o Suporte e com o cliente completo no mesmo PC.

O cliente aceita só a senha permanente (`verification-method=use-permanent-password`) e entra sem clique de aceite (`approve-mode=password`). A equipe se conecta a partir do cliente completo (`Globalpac`).

## Agenda e console da equipe

A agenda (Address Book) e o login de conta continuam desligados neste cliente. No RustDesk, a agenda e a console web de frota dependem do **RustDesk Server Pro** (API/console), não só do hbbs/hbbr de código aberto. Fica como próximo passo: avaliar a console Pro da equipe, apontar o `api-server` e só então ligar a agenda no Acesso. Esta entrega não implementa isso.
