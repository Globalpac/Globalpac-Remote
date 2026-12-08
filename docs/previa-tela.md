# Prévia da tela no app da TI (POC da #20)

No app **Globalpac** da TI (o cliente completo), a agenda compartilhada mostra a **situação** de cada máquina com o **Globalpac Conecta** (em uso, ociosa, tela bloqueada ou ninguém logado) e uma **miniatura da tela**, sem abrir conexão. Não aparece nada na tela do funcionário.

Decisão do Vitor (08/12/2026): *"Prévia, sem clausula nova e a situação tbm"*, e depois *"Refaz a prévia direto no app da TI"*, com *"sempre mostre a prévia em um quadradinho no app, podendo ter tbm o outro modo"*. Vai com imagem e com situação, sem cláusula nova no termo de ciência, com o risco de LGPD aceito. Ficam as travas que não precisam de cláusula: só o grupo da TI vê, a imagem não é guardada e a auditoria registra o uso.

Status: **POC em PR, sem merge e sem release.** Refs [#20](https://github.com/Globalpac/Globalpac-Remote/issues/20).

## Dois modos

| | Miniatura automática | Clique |
|---|---|---|
| Onde | Quadradinho no cartão de cada máquina da agenda | Item **Prévia** no menu do cartão, abre uma janela |
| Quando | A cada 15 s, só nos cartões **visíveis**, **até 12** por vez. Para com o app minimizado ou sem foco | Só quando a TI clica (e em **Atualizar**) |
| Padrão | **Desligada.** Cada pessoa da TI liga a sua na chave **Miniatura automática** (painel da agenda). A escolha fica salva no app, por conta | Sempre disponível para a TI |
| Auditoria | Um evento ao **ligar** e outro ao **desligar**, com quem fez e a contagem de capturas. **Nenhum evento por captura** | Cada pedido e cada visualização, como antes |

Ao ligar, o app mostra um aviso do que vai acontecer (captura a cada 15 s, até 12 máquinas, auditoria). Quem fecha o app sem desligar tem a sessão encerrada pelo Console depois de 5 min sem pedidos, com o evento de desligar e a contagem.

## Como funciona

```text
App da TI (Flutter)            Console (NestJS)                  Conecta (--server, sessão do usuário)
      | auto/ligar (1 evento)         |                                     |
      | auto/lote (≤ 12 visíveis)     | grupo TI + 2FA + devices.view       |
      |------------------------------>| pedido + nonce só na memória        |
      |                               |<----- heartbeat (a cada 15 s) ------|
      |                               |-- resposta + globalpac_preview ---->|
      |                               |                                     | 1 captura GDI 320 px, JPEG q50
      |                               |<-- POST /api/remoto/previa/resposta (HTTPS)
      | auto/resultados (a cada 2 s)  |                                     |
      |<------------------------------| entrega 1 vez e apaga
      | auto/desligar (1 evento + contagem)
```

1. **Login.** O app já entra com usuário, senha e 2FA (a #19) e manda o token em todo pedido. O `api-server` do cliente completo é o Console. O Console devolve em `/api/ab/peers` o `device_uuid` e o `online` de cada máquina, e o `device_uuid` **só para quem é da TI com 2FA**.
2. **Pedido.** No automático, o app junta os cartões visíveis em **um lote** (até 12) e depois busca os resultados em lote, para não estourar o limite de pedidos. No clique, é um pedido por máquina.
3. **Canal.** O Console não abre conexão com a máquina. O pedido vai na **resposta do próximo heartbeat** (campo `globalpac_preview`, uma vez). O RustDesk ignora campos que não conhece, então os outros clientes não mudam.
4. **Captura.** Quem faz o heartbeat é o processo `--server`, que o serviço SYSTEM já abre **na sessão do usuário**. Ele tira **uma** imagem pelo GDI (já reduzida para 320 px) e codifica em JPEG qualidade 50. Com a **tela bloqueada ou sem ninguém logado, não vai imagem**, só a situação.
5. **Resposta.** O Conecta manda para `/api/remoto/previa/resposta` com o nonce. O endereço sai do heartbeat, mas **nunca em HTTP aberto pela internet**: `http://servidor:21114` vira `https://servidor`.
6. **Entrega.** O Console repassa a imagem a quem pediu **uma vez só** e apaga na hora (o buffer é zerado). Pedido sem resposta some em 45 s, e imagem não buscada some em 15 s. No app, a imagem fica só em objetos na memória; nada vai para disco, opção ou log, e tudo é descartado ao desligar, trocar de conta ou fechar a janela do clique.

## O que muda em cada parte

| Parte | Mudança |
|---|---|
| **Conecta (Rust)** | `brand/rust/src/globalpac_preview.rs` (lógica pura e testes) e, pelo `brand/apply.ps1`, a captura GDI e o envio em `src/common.rs` e 3 linhas em `src/hbbs_http/sync.rs`. Só o **Conecta** responde. O Suporte e o cliente completo ignoram o pedido. |
| **App da TI (Flutter)** | `brand/flutter/globalpac_preview.dart` (modos, ciclo de 15 s, lote, chamadas ao Console) e `globalpac_preview_ui.dart` (quadradinho no cartão, chave, janela do clique), copiados para `flutter/lib/common/widgets/`. Quatro âncoras de uma linha no `apply.ps1`: o cartão (`peer_card.dart`), o item do menu (`peer_card.dart`), a chave (`address_book.dart`) e a leitura do `device_uuid` (`ab_model.dart`). Só aparece no cliente completo (nome do app sem *Suporte* nem *Acesso*) e na agenda. |
| **Console** | Só API (sem tela web): `/api/remoto/previa/*`, `device_uuid` e `online` em `/api/ab/peers`, pedido no heartbeat. PR [Globalpac-Remote-Console#8](https://github.com/Globalpac/Globalpac-Remote-Console/pull/8). |
| **Servidor (VPS)** | Só o deploy da imagem nova do Console. Não muda nginx, porta nem `hbbs`/`hbbr`. Variável opcional `PREVIA_GRUPO_TI` (padrão `TI`). |

## Quem pode ver

- Conta **ativa**, no **grupo de usuários `TI`** do Console (ou o nome em `PREVIA_GRUPO_TI`). Vale também para o admin: fora do grupo, não vê.
- **2FA ligado** na conta.
- Permissão `devices.view` em cada máquina (respeita o escopo por grupo de dispositivos).
- O servidor confere isso **a cada pedido**, inclusive em cada lote. O app só decide o que mostrar: sem a permissão ele não mostra a chave, o item nem a miniatura, mas quem manda é o Console (403 e `denied` na auditoria).
- **Suporte e Conecta** não têm conta nem agenda, e o código da tela nem liga neles.

## Auditoria

Na tela de auditoria do Console (registros do console):

- Clique: `previa.pedir` (quem, quando, máquina, `modo: clique`) e `previa.ver` (situação e se tinha imagem).
- Automático: `previa.auto.ligar` e `previa.auto.desligar` (com `capturas`, `com_imagem`, `lotes`, `duracao_s` e `motivo`: `usuario`, `expirou` ou `console_encerrou`).

**Os bytes da imagem nunca vão para a auditoria, o banco ou o log.**

## Custo

| Onde | Custo |
|---|---|
| Máquina (CPU) | Uma captura GDI reduzida + JPEG por pedido. O JPEG de 320×180 leva cerca de 2 ms (medido no lab). Com a miniatura automática ligada e a máquina visível, é uma captura a cada ~15 s. Máquina fora da tela da TI: custo zero. |
| Rede (máquina) | Upload de 5 a 20 KB por captura numa tela comum (pior caso medido com ruído: ~50 KB; o limite é 60 KB) + base64. Cerca de 20 a 80 KB por minuto por máquina visível. |
| Rede (app) | Por volta de 4 lotes e 30 buscas por minuto, mais as imagens (até 12 × 20 KB a cada 15 s). |
| Servidor | Memória: no máximo 200 pedidos abertos × 60 KB = ~12 MB. CPU desprezível. |
| Tempo até aparecer | Até o próximo heartbeat (máx. 15 s, média ~8 s) + menos de 3 s da busca. Por isso o ciclo real é de 15 a 20 s. |

## Como testar (Vitor)

Precisa de coisas que dependem do teu ok: **o deploy do Console da PR na VPS**, **um build do cliente completo e do Conecta desta branch** (rodar os workflows *Cliente Windows Globalpac* e *Cliente Linux Globalpac* na branch, sem release) e uma máquina de funcionário com o Conecta. Não use o teu PC de trabalho para o Conecta de teste.

1. No Console, crie o grupo de usuários **TI** (Usuários → Grupos), coloque a tua conta nele e ligue o 2FA.
2. Na máquina do funcionário (já com o Conecta na agenda **Globalpac Conecta**), instale o Conecta do build da branch (senha de admin, ver [acesso.md](acesso.md)).
3. No PC da TI, instale o cliente completo **Globalpac** do build, entre com usuário, senha e 2FA e abra a agenda.
4. **Clique:** no menu do cartão da máquina, **Prévia**. Em até ~15 s aparecem a imagem e **Em uso**.
5. **Automático:** no painel da agenda, ligue **Miniatura automática** e confirme o aviso. O quadradinho aparece nos cartões visíveis e se atualiza a cada ~15 s. Role a lista: só os cartões na tela atualizam. Minimize o app: para. Desligue a chave: os quadradinhos somem.
6. Na máquina, aperte **Win+L**: o cartão mostra o ícone de cadeado e **Tela bloqueada**, sem imagem. Deixe 5 min sem mexer: **Ociosa há X min**, com imagem.
7. Em **Auditoria** (registros do console), confira `previa.auto.ligar` e `previa.auto.desligar` (com a contagem, e sem um evento por captura) e, no clique, `previa.pedir` e `previa.ver`.
8. Entre com uma conta fora do grupo TI (ou sem 2FA): não aparecem a chave, o item nem a miniatura.

Se a prévia não chegar: confira se a máquina está online no Console e se o serviço do Conecta está rodando. O log do serviço (`C:\Windows\System32\config\systemprofile\AppData\Roaming\RustDesk-Globalpac-Acesso\log\server`) mostra `Globalpac: previa enviada ao Console` ou o motivo.

## Dependências

- **[#19](https://github.com/Globalpac/Globalpac-Remote/issues/19)** (login da TI com 2FA e Conecta na agenda): já entrou. O app usa o login, o `api-server` e a agenda dela.
- **[#41](https://github.com/Globalpac/Globalpac-Remote/pull/41)** (conserto do build do Dart na tela de instalação): a `main` não compila o Flutter sem ele. Esta branch já o inclui.
- **[#18](https://github.com/Globalpac/Globalpac-Remote/issues/18)** (assinatura). Sem assinatura, o antivírus pode estranhar captura de tela em segundo plano.

## Riscos

- **LGPD (aceito pelo Vitor):** a miniatura pode mostrar dados pessoais (e-mail, banco, saúde) sem a pessoa saber e sem conexão aberta. O modo automático aumenta isso: com a chave ligada, é uma captura a cada 15 s de cada máquina que a TI está olhando, em vez de uma por clique. Mitigação: 320 px, sem imagem com tela bloqueada, retenção zero, só TI com 2FA, chave desligada por padrão, auditoria de ligar e desligar com a contagem.
- **A auditoria do automático é por sessão, não por captura:** dá para saber quem ligou, quando e quantas capturas, mas não quais máquinas ficaram na tela em cada captura. Foi o que o Vitor pediu.
- **Conta da TI ou Console comprometidos:** dá para ver telas sem abrir sessão. Os limites por IP, a trava de um pedido por máquina e a auditoria deixam rastro, mas não impedem.
- **Limites por IP:** a TI toda atrás do mesmo IP divide os limites do Console (30 lotes e 240 buscas por minuto). Com muita gente da TI no automático ao mesmo tempo, o app recebe 429 e espera 30 s.
- **Nonce no heartbeat em HTTP:** o heartbeat do Conecta ainda vai em `http://...:21114`. Quem intercepta pode ver o nonce e mandar uma imagem falsa para aquele pedido. Não consegue ver a imagem verdadeira, que vai em HTTPS.
- **`device_uuid` na agenda:** o UUID identifica a máquina no heartbeat, que não tem login. Por isso o Console só o manda para a TI com 2FA.
- **Foco do app:** o app para quando o sistema marca a janela como inativa (minimizada ou sem foco). Abrir uma sessão remota numa janela nova tira o foco da janela principal e pausa a miniatura.
- **Antivírus:** captura em segundo plano pode gerar alerta até a #18.
- **Várias telas:** a POC mostra só a tela principal.

## O que não foi verificado

- A captura GDI no Windows de verdade (só compila contra a `winapi` no lab; o build completo roda no CI do Windows).
- O tempo real de captura e o tamanho do JPEG numa tela de verdade.
- A tela do app **rodando**: o CI compila o Flutter (Windows e Linux), mas ninguém abriu o app com a miniatura ligada. O comportamento de foco e minimizar depende do sistema e precisa de teste manual.
- Tela bloqueada, sessão RDP, UAC e várias telas numa máquina real.
