# Prévia da tela antes de conectar (POC da #20)

Na lista de dispositivos do [Globalpac Console](https://github.com/Globalpac/Globalpac-Remote-Console), a TI pede uma **miniatura da tela** de uma máquina com o **Globalpac Conecta** e vê também a **situação** da máquina: em uso, ociosa, tela bloqueada ou ninguém logado. Não abre conexão e não aparece nada na tela do funcionário.

Decisão do Vitor (08/12/2026): *"Prévia, sem clausula nova e a situação tbm"*. Ou seja, vai com imagem e com situação, sem cláusula nova no termo de ciência, com o risco de LGPD aceito. Ficam as travas que não precisam de cláusula: só o grupo da TI vê, a imagem não é guardada e cada prévia vai para a auditoria.

Status: **POC em PR, sem merge e sem release.** Refs [#20](https://github.com/Globalpac/Globalpac-Remote/issues/20).

## Como funciona

```text
TI (Console web)           Console (NestJS)                  Conecta (--server, sessão do usuário)
      |  POST /api/remoto/previa/:uuid   |                                   |
      |--------------------------------->| grupo TI + 2FA + devices.view     |
      |                                  | auditoria "previa.pedir"          |
      |                                  | pedido + nonce só na memória      |
      |                                  |<---- heartbeat (a cada 15 s) -----|
      |                                  |-- resposta + globalpac_preview -->|
      |                                  |                                   | 1 captura GDI 320 px
      |                                  |                                   | JPEG q50 (5 a 20 KB)
      |                                  |<- POST /api/remoto/previa/resposta (HTTPS)
      | GET .../pedido/:pedido (1,5 s)   |                                   |
      |<---------------------------------| entrega 1 vez, apaga, auditoria "previa.ver"
```

1. **Pedido.** A TI clica em **Prévia** na lista de dispositivos. O Console confere a conta (grupo da TI, 2FA, acesso ao dispositivo), grava a auditoria e guarda o pedido **só na memória**, com um nonce aleatório de 32 bytes.
2. **Canal.** O Console não abre conexão com a máquina. O pedido vai na **resposta do próximo heartbeat** (campo `globalpac_preview`), o mesmo canal que já leva `disconnect` e `strategy`. O RustDesk ignora campos que não conhece, então os outros clientes não mudam.
3. **Captura.** Quem faz o heartbeat é o processo `--server`, que o serviço SYSTEM já abre **na sessão do usuário**. Por isso não precisa de helper novo nem de trocar de sessão: o mesmo processo que captura a tela numa conexão normal tira **uma** imagem pelo GDI (`StretchBlt` com `HALFTONE`, já reduzida para 320 px de largura) e codifica em JPEG qualidade 50. Não passa pelo serviço de vídeo nem pelo DXGI de uma conexão aberta.
4. **Situação.** Junto vai a situação: `logado`, `ocioso` (5 min sem teclado ou mouse, por `GetLastInputInfo`), `bloqueado` ou `sem_usuario`. **Com a tela bloqueada ou sem ninguém logado, não vai imagem**, só a situação.
5. **Resposta.** O Conecta manda para `/api/remoto/previa/resposta` com o nonce. O endereço sai do heartbeat, mas **nunca em HTTP aberto pela internet**: `http://servidor:21114` vira `https://servidor`. HTTP só fica para `localhost` e IP de rede interna (lab).
6. **Entrega.** O Console repassa a imagem a quem pediu **uma vez só** e apaga na hora (o buffer é zerado). Pedido sem resposta some em 45 s, e imagem não buscada some em 15 s.

## O que muda em cada parte

| Parte | Mudança |
|---|---|
| **Cliente (este repo)** | `brand/rust/src/globalpac_preview.rs` (lógica pura e testes) e, pelo `brand/apply.ps1`, a captura GDI e o envio em `src/common.rs` e 3 linhas em `src/hbbs_http/sync.rs`. Só o **Conecta** responde. O Suporte e o cliente completo ignoram o pedido. |
| **Console** | Endpoints `/api/remoto/previa/*`, pedido no heartbeat e botão **Prévia** com a janela na lista de dispositivos. PR [Globalpac-Remote-Console#8](https://github.com/Globalpac/Globalpac-Remote-Console/pull/8). |
| **Servidor (VPS)** | Só o deploy da imagem nova do Console. Não muda nginx, porta nem `hbbs`/`hbbr`. Variável opcional `PREVIA_GRUPO_TI` (padrão `TI`). |

## Quem pode ver

- Conta **ativa**, no **grupo de usuários `TI`** do Console (ou o nome em `PREVIA_GRUPO_TI`). Vale também para o admin: fora do grupo, não vê.
- **2FA ligado** na conta.
- Permissão `devices.view` no dispositivo (respeita o escopo por grupo de dispositivos).
- Quem não pode não vê o botão. A tentativa direta na API volta 403 e fica na auditoria como `denied`.

## Auditoria

Na tela de auditoria do Console (registros do console):

- `previa.pedir`: quem pediu, quando e qual máquina (UUID e ID). Se a auditoria não gravar, o pedido é desfeito e a prévia não sai.
- `previa.ver`: quando a imagem foi entregue, com a situação e se tinha imagem. **Os bytes da imagem nunca vão para a auditoria, o banco ou o log.**

## Custo

| Onde | Custo por prévia |
|---|---|
| Máquina (CPU) | Uma captura GDI reduzida + JPEG. O JPEG de 320×180 leva cerca de 2 ms (medido no lab). A captura GDI de uma tela 1080p fica na casa de dezenas de ms (estimado, não medido no Windows). Nada contínuo: sem pedido, custo zero. |
| Rede | Resposta do heartbeat +~150 bytes, uma vez. Upload de 5 a 20 KB numa tela comum (pior caso medido com ruído: ~50 KB; o limite é 60 KB) + base64. |
| Servidor | Memória: no máximo 50 pedidos abertos × 60 KB = ~3 MB. CPU desprezível. |
| Tempo até aparecer | Até o próximo heartbeat (máx. 15 s, média ~8 s) + menos de 1 s. No lab, sem esperar o heartbeat, a prévia ficou pronta em ~0,2 s. |

## Como testar (Vitor, numa máquina de funcionário)

Precisa de duas coisas que dependem do teu ok: **o deploy do Console da PR na VPS** e **um build do Conecta desta branch** (rodar o workflow *Cliente Windows Globalpac* na branch, sem release). Não use o teu PC.

1. No Console, crie o grupo de usuários **TI** (Usuários → Grupos) e coloque a tua conta nele. Ligue o 2FA na tua conta.
2. Na máquina do funcionário (a que já tem o Conecta 1.5.12), instale o `Globalpac-Acesso-Setup.exe` do build da branch, num prompt elevado, com a senha de admin:
   ```powershell
   $env:GLOBALPAC_ADMIN_PASSWORD = Read-Host "Senha de admin Globalpac"
   .\Globalpac-Acesso-Setup.exe --silent-install
   Remove-Item Env:GLOBALPAC_ADMIN_PASSWORD
   ```
3. Espere a máquina aparecer **online** em **Dispositivos** no Console (até 15 s).
4. Clique em **Prévia** na linha da máquina. Em até ~15 s aparecem a miniatura e a situação (**Em uso**).
5. Na máquina, aperte **Win+L** e peça de novo: aparece **Tela bloqueada**, sem imagem.
6. Deixe a máquina 5 min sem mexer e peça de novo: **Ocioso há X min**, com imagem.
7. Em **Auditoria** (registros do console), confira `previa.pedir` e `previa.ver` com a tua conta, a hora e a máquina.
8. Entre com uma conta fora do grupo TI: o botão **Prévia** não aparece.

Se a prévia não chegar: confira se a máquina está online no Console e se o serviço do Conecta está rodando. O log do serviço (caminho padrão do RustDesk para SYSTEM: `C:\Windows\System32\config\systemprofile\AppData\Roaming\RustDesk-Globalpac-Acesso\log\server`) mostra `Globalpac: previa enviada ao Console` ou o motivo.

## Dependências

- **[#19](https://github.com/Globalpac/Globalpac-Remote/issues/19)** (login da TI no Console com 2FA e Conecta no address book). A #20 usa as mesmas contas e o mesmo grupo da TI, mas **não depende do merge da #19**: o Conecta já manda heartbeat para o Console hoje.
- **[#18](https://github.com/Globalpac/Globalpac-Remote/issues/18)** (assinatura). Sem assinatura, o antivírus pode estranhar captura de tela em segundo plano.

## Riscos

- **LGPD (aceito pelo Vitor):** a miniatura pode mostrar dados pessoais (e-mail, banco, saúde) sem a pessoa saber e sem conexão aberta. Mitigação: 320 px, uma captura por pedido, sem imagem com tela bloqueada, retenção zero, só TI com 2FA e auditoria de cada prévia.
- **Conta da TI ou Console comprometidos:** dá para ver telas sem abrir sessão. A trava por pedido (uma por máquina por vez, 10 pedidos por minuto por pessoa) e a auditoria limitam e deixam rastro, mas não impedem.
- **Nonce no heartbeat em HTTP:** o heartbeat do Conecta ainda vai em `http://...:21114`. Quem intercepta pode ver o nonce e mandar uma imagem falsa para aquele pedido. Não consegue ver a imagem verdadeira, que vai em HTTPS. Some quando o heartbeat passar para HTTPS (a #19 grava o `api-server`).
- **Antivírus:** captura em segundo plano pode gerar alerta até a #18.
- **Várias telas:** a POC mostra só a tela principal.

## O que não foi verificado

- A captura GDI no Windows de verdade (só compila contra a `winapi` no lab; o build completo roda no CI do Windows).
- O tempo real de captura e o tamanho do JPEG numa tela de verdade.
- Tela bloqueada, sessão RDP, UAC e várias telas numa máquina real.
- Integração no cliente completo da TI (Flutter). Por enquanto a prévia fica só no Console web.
