# Globalpac Conecta (programa do funcionário): instalação e administração

Detalhe técnico do **Globalpac Conecta** para a TI. Na tela o nome é Globalpac Conecta. Por baixo continua o Acesso: pasta `C:\Program Files\RustDesk-Globalpac-Acesso`, serviço e `APP_NAME` `RustDesk-Globalpac-Acesso`, marcador `globalpac-acesso.txt`, prefixo de update `Globalpac-Acesso`, arquivos `Globalpac-Acesso-{versão}-x86_64.exe` e `Globalpac-Acesso-Setup.exe`. O resumo, o termo de ciência e a seção de desinstalar ficam no [README](../README.md#globalpac-conecta-programa-do-funcionário).

A saída para um Suporte já funciona: este programa não trava em só receber conexão (isso é só do Suporte). O painel da direita aceita ID e senha temporária. A senha permanente continua oculta, porque `verification-method=use-permanent-password` faz a tela mostrar `-`, e `disable-settings` e `disable-change-permanent-password` continuam ligados.

## Como o TI instala (senha de administrador)

Desde a 1.5.8, instalar o Conecta exige a **senha de administrador Globalpac**. Ela é diferente da senha de conexão:

- **Senha de administrador**: só a TI conhece. O `.exe` traz apenas um hash Argon2id dela (vindo do secret `GLOBALPAC_INSTALL_PASSWORD_HASH` do GitHub Actions), nunca a senha. Senha errada ou ausente = instalação recusada, sem gravar nada.
- **Senha de conexão**: na primeira subida do serviço, cada máquina gera uma senha forte, aleatória e única. Ela não aparece na tela, na saída nem no log. A TI usa essa senha sem digitar pela agenda compartilhada do Console (seção [Agenda compartilhada e Console da TI](#agenda-compartilhada-e-console-da-ti), [#19](https://github.com/Globalpac/Globalpac-Remote/issues/19)). A TI também pode definir a senha de conexão de forma controlada, sempre com a senha de admin.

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

## Agenda compartilhada e Console da TI

A TI conecta no Conecta **sem digitar a senha** pela agenda (address book) compartilhada do [Globalpac Console](https://github.com/Globalpac/Globalpac-Remote-Console), em `https://rustdesk.globalpac.com.br`. Refs [#19](https://github.com/Globalpac/Globalpac-Remote/issues/19).

### O que cada programa faz

| Programa | `api-server` do Console | Conta e agenda na tela | O que manda ao Console |
|---|---|---|---|
| **Globalpac** (cliente completo, Programa de TI) | Sim | Ligadas. A TI entra com usuário, senha e 2FA | Heartbeat e dados da máquina |
| **Globalpac Conecta** (Acesso) | Sim, só para o preset | Desligadas. O funcionário não tem login | Heartbeat, dados da máquina e o preset da agenda |
| **Globalpac-Suporte** | Não | Desligadas | Nada além do que já mandava |

O endereço do Console está em `GLOBALPAC_API_SERVER` (`brand/apply.ps1`), e é só ele que muda pra apontar pra outro lugar. É sempre HTTPS, porque a senha da máquina viaja no preset. O nginx da VPS atende em 443 e repassa `/api` pro Console em `127.0.0.1:21114`, e a porta 21114 fica fechada pra fora.

### Como a máquina entra na agenda

No RustDesk 1.5.4 e 1.5.5 o preset não depende de conta logada. O serviço (`--server`) manda o heartbeat e o `sysinfo` para o `api-server` (`src/hbbs_http/sync.rs`) e inclui `preset-address-book-name`, `-alias` e `-password`, lidos das opções do serviço. A senha (`-password`) saiu do `sysinfo` oficial na 1.5.4 (rustdesk/rustdesk#17130); o `brand/apply.ps1` a devolve, porque o Console Globalpac é sempre HTTPS e precisa dela. O Conecta grava essas opções assim:

- `preset-address-book-name` = `Globalpac Conecta` (a agenda precisa existir no Console com esse nome);
- `preset-address-book-alias` = nome do PC;
- `preset-address-book-password` = a senha de conexão da máquina.

A senha permanente fica só em hash, então o texto puro só é conhecido em dois momentos, e o preset é gravado neles: quando o serviço gera a senha aleatória (primeira subida, logo depois da instalação com a senha de admin validada) e quando a TI troca a senha com `--password` e a senha de admin. Nenhuma senha vai para o log nem para a saída. O servidor do Console põe a máquina na agenda e a TI conecta usando a senha guardada ali (o Console entrega o campo `password` a quem tem regra na agenda; ver a [doc do Console](https://github.com/Globalpac/Globalpac-Remote-Console/blob/main/backend/docs/agenda-compartilhada-ti.md)).

O envio acontece quando o serviço sobe. Depois de trocar a senha com `--password`, a agenda só recebe a senha nova na próxima subida do serviço: reinicie o Windows do PC.

**Quem já tem o Conecta instalado** (1.5.12 ou antes) já tem senha permanente, então o serviço não gera outra e o preset não é gravado sozinho. Depois de atualizar, a TI troca a senha uma vez com a senha de admin (`--password`, seção acima) e reinicia o PC.

### O que fica no PC

As três opções do preset ficam no arquivo de configuração do serviço, em texto puro, junto das demais opções (o cliente do RustDesk guarda assim). A senha é única por máquina, então ler esse arquivo não abre outras máquinas. O serviço roda na conta do sistema, então a pasta de configuração dele não deve ser legível por um usuário comum; essa permissão não foi conferida num Windows real.

### Como a TI testa (cliente completo, 2FA e agenda)

Pré-requisitos no Console, uma vez só (veja a [doc do Console](https://github.com/Globalpac/Globalpac-Remote-Console/blob/main/backend/docs/agenda-compartilhada-ti.md)): agenda compartilhada **Globalpac Conecta**, regra de leitura para o grupo TI, usuários da TI com 2FA configurado e obrigatório.

1. Instale o build desta versão do Conecta num PC de teste (senha de admin). Se o PC já tinha o Conecta, rode o `--password` com a senha de admin e reinicie o PC.
2. Espere alguns minutos. No Console, a máquina aparece na agenda **Globalpac Conecta** com o nome do PC como apelido.
3. No computador da TI, instale o cliente completo **Globalpac** (arquivo `Globalpac-...exe`, sem Acesso e sem Suporte no nome).
4. Abra o cliente e faça o login de conta com o usuário da TI, a senha e o código do 2FA.
5. Abra a agenda **Globalpac Conecta**. A máquina aparece na lista.
6. Clique na máquina. A conexão abre **sem pedir senha e sem aceite do funcionário**.
7. Confira os negativos: um usuário de fora do grupo TI não vê a agenda; o Conecta e o Suporte não mostram login de conta nem agenda; digitar o ID da máquina sem passar pela agenda continua pedindo a senha.

Se a máquina não aparecer: confira se a agenda existe com o nome exato, se o PC alcança `https://rustdesk.globalpac.com.br` e olhe **Auditoria > Console** (`preset_address_book_missing`).
