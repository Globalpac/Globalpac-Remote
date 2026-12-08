# Globalpac Conecta (programa do funcionário): instalação e administração

Detalhe técnico do **Globalpac Conecta** para a TI. Na tela o nome é Globalpac Conecta. Por baixo continua o Acesso: pasta `C:\Program Files\RustDesk-Globalpac-Acesso`, serviço e `APP_NAME` `RustDesk-Globalpac-Acesso`, marcador `globalpac-acesso.txt`, prefixo de update `Globalpac-Acesso`, arquivos `Globalpac-Acesso-{versão}-x86_64.exe` e `Globalpac-Acesso-Setup.exe`. O resumo, o termo de ciência e a seção de desinstalar ficam no [README](../README.md#globalpac-conecta-programa-do-funcionário).

A saída para um Suporte já funciona: este programa não trava em só receber conexão (isso é só do Suporte). O painel da direita aceita ID e senha temporária. A senha permanente continua oculta, porque `verification-method=use-permanent-password` faz a tela mostrar `-`, e `disable-settings` e `disable-change-permanent-password` continuam ligados.

## Como o TI instala (senha de administrador)

Desde a 1.5.8, instalar o Conecta exige a **senha de administrador Globalpac**. Ela é diferente da senha de conexão:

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

A senha de conexão não pode ser trocada pela tela do Conecta (`disable-change-permanent-password=Y`) nem pelo `--password` sem a senha de admin. Nenhuma das duas senhas deve ser commitada, colada em issue ou gravada no binário.


## Como gerar o hash (TI)

Gere o hash Argon2id numa máquina de confiança, com parâmetros fortes (mínimo `m=65536`, `t=3`; o build recusa menos que isso), e salve só o resultado no secret `GLOBALPAC_INSTALL_PASSWORD_HASH` do repositório. Exemplo com o `argon2` da linha de comando (pacote `argon2` no Linux/WSL):

```bash
read -rs SENHA && printf '%s' "$SENHA" | argon2 "$(openssl rand -base64 16)" -id -t 3 -m 16 -p 1 -e; unset SENHA
```

No Windows, sem WSL, use o Python com o `argon2-cffi`. O hash vai direto pro secret e não aparece na tela (precisa do [GitHub CLI](https://cli.github.com/) logado com `gh auth login`):

```powershell
py -m pip install --user argon2-cffi
py -c "import argon2,getpass,subprocess; s=getpass.getpass('Senha nova: '); assert s==getpass.getpass('Repita: '), 'senhas diferentes'; h=argon2.PasswordHasher(time_cost=3,memory_cost=65536,parallelism=1).hash(s); subprocess.run(['gh','secret','set','GLOBALPAC_INSTALL_PASSWORD_HASH','--repo','Globalpac/Globalpac-Remote'],input=h.encode(),check=True); print('ok, hash com', len(h), 'caracteres')"
```

Não use pipe (`py ... | gh secret set`). No PowerShell, o pipe entre dois programas recodifica o texto, então o secret chega diferente do hash e o build falha com "nao e um hash PHC Argon2id v19". Por isso o comando acima entrega o hash ao `gh` pelo próprio Python, em bytes. No fim ele mostra só o tamanho do hash, nunca o hash.

Depois da troca, a senha nova só vale nos `.exe` de uma release nova. Nos PCs que já têm o Conecta, ela passa a valer quando o updater instalar essa versão, e até lá vale a antiga. O update não pede a senha de admin, e a senha de conexão de cada máquina não muda.

A senha precisa ser longa (frase de 5 palavras ou mais), porque o hash fica dentro do `.exe` e pode ser atacado offline. Trocar a senha exige uma release nova. Sem o secret, o build da `main` falha; em outros branches o Conecta sai recusando toda instalação.

Pasta de instalação: `C:\Program Files\RustDesk-Globalpac-Acesso`. Nome interno e serviço: `RustDesk-Globalpac-Acesso`. Convive com o Suporte e com o cliente completo no mesmo PC.

O Conecta aceita entrada só com a senha permanente (`verification-method=use-permanent-password`) e a TI entra sem clique de aceite (`approve-mode=password`). O funcionário, no mesmo programa, conecta num Suporte com ID e senha temporária. A equipe de TI também pode entrar a partir do cliente completo (`Globalpac`).

## Cliente completo da TI (`Globalpac-{versão}-x86_64.exe`)

O mesmo hash `GLOBALPAC_INSTALL_PASSWORD_HASH` vale para o cliente completo, o programa da TI. Instalar e desinstalar pedem a mesma senha de administrador do Conecta:

- **Instalação silenciosa:** em um prompt elevado, com a senha em `GLOBALPAC_ADMIN_PASSWORD` (ou `--admin-password`). Sem a senha, ou com a senha errada, nada é instalado e o processo sai com código `3`. Outra falha na instalação sai com `1`.
- **Pela tela:** o cartão "Install" da janela principal abre a tela de instalação, que mostra o campo da senha de administrador antes de instalar.
- **Desinstalação:** o `--uninstall`, o atalho de desinstalar e a entrada "Desinstalar" do Windows pedem a senha. Se ela não vier por variável ou argumento, abre um console que pede a senha sem mostrar o que se digita. Senha errada mostra o aviso e sai com código `3`, sem remover nada.
- **Atualização automática:** o `--update` (updater) não passa pela conferência da senha. Quem já tem o cliente completo atualiza sem digitar nada. Depois da atualização, instalar de novo ou desinstalar passa a pedir a senha.

O Suporte (instalador e portátil) continua sem senha de administrador.

```powershell
$env:GLOBALPAC_ADMIN_PASSWORD = Read-Host "Senha de admin Globalpac"
.\Globalpac-{versão}-x86_64.exe --silent-install
Remove-Item Env:GLOBALPAC_ADMIN_PASSWORD
```

## Agenda e console da equipe

A agenda (Address Book) e o login de conta continuam desligados neste programa. No RustDesk, a agenda e a console web de frota dependem do **RustDesk Server Pro** (API/console), não só do hbbs/hbbr de código aberto. Fica como próximo passo: avaliar a console Pro da equipe, apontar o `api-server` e só então ligar a agenda no Conecta. Esta entrega não implementa isso.
