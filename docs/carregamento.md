# Tela de carregamento

A tela mostrada na partida da janela principal segue a `PageLoading` do [`@globalpac-ti/ui` 0.14.0](https://github.com/Globalpac/Globalpac-UI/pull/18): o fundo do EDMAR, com o globo Globalpac e, no tema escuro, as duas manchas azuis, e a marca do sistema no centro, sem texto visível.

O pacote é React, e o app é Flutter. Por isso a tela é uma **reprodução em Flutter**, em [`brand/flutter/globalpac_loading.dart`](../brand/flutter/globalpac_loading.dart). O `brand/apply.ps1` copia o arquivo para `flutter/lib/common/widgets/` e acrescenta duas âncoras em `flutter/lib/main.dart`.

## Quando aparece

O RustDesk inicializa (FFI, configuração, caches) antes do primeiro `runApp`, e a janela só aparece depois disso. Agora, depois de `initEnv`, a janela principal abre com a tela de carregamento enquanto o resto da partida roda, e o `runApp(App())` troca para a tela principal. Se o app foi aberto com argumento (por exemplo um link `rustdesk-globalpac://...`), a janela principal pode ficar oculta, então a tela de carregamento não aparece e a partida segue como antes. Janelas de sessão, `--cm`, `--install` e mobile não mudam.

A janelinha "Loading..." do empacotador (`libs/portable`, só no Windows e só quando ele extrai os arquivos na primeira execução) continua como está.

## Valores vindos do pacote

| Item | Pacote 0.14.0 | Aqui |
|---|---|---|
| Canvas | `hsl(var(--background))` | claro `#EAEFF6`, escuro `#020817` |
| Globo | `assets/globo-globalpac.png` do pacote, centralizado, `min(160vmin, 90rem)`; claro opacidade 0,12 `multiply`, escuro 0,16 `screen` | [`brand/globo-globalpac.png`](../brand/globo-globalpac.png), copiado por `brand/apply.ps1` para `flutter/assets/` |
| Manchas (só no escuro) | dois círculos com `blur(64px)`: 46rem em `left 18%`, `top -8rem`, `hsl(var(--primary) / 0.2)`; 36rem centrado em `50%`, `45%`, `hsl(var(--primary) / 0.1)`; `--primary` `#3B82F6` | igual |
| Véu | `hsl(var(--muted) / 0.3)` por cima do globo | claro `#E6ECF4` a 30%, escuro `#1E293B` a 30% |
| Tamanho da marca | `.gp-page-loading > .gp-loader__svg` 6rem | 96 px, centralizada |
| Marca preenchida | `FilledMark`: recorte `56 56 400 400`, trilho com opacidade 0,18, contorno 14 | igual |
| Animação | ciclo de 3,2 s, `ease-in-out`: o contorno se desenha até 55%, some até 70%; o preenchimento aparece de 40% a 65%, fica até 85% e some até 100% | igual (`styles/loading.css`) |
| Movimento reduzido | `prefers-reduced-motion` desliga a animação e mostra a marca completa | `MediaQuery.disableAnimationsOf` |
| Rótulo | "Carregando" só para leitor de tela, `role="status"` | `Semantics(label: 'Carregando', liveRegion: true)` |

O tema claro/escuro é o escolhido no app (`MyTheme.currentThemeMode()`).

O fundo é desenhado por `GlobalpacFundoGlobo`, na ordem do CSS: canvas, manchas, globo e véu.

## Marca provisória

O Globalpac-Remote ainda não está no registro de produtos do pacote. Até o registro existir, a tela usa a marca do próprio sistema: os dois ponteiros de [`brand/logo.svg`](../brand/logo.svg), sem o quadrado azul do ícone, no azul `#1778EE` da marca. O id provisório, a marca e a cor ficam num único ponto, a classe `GlobalpacLoadingProduto`. Quando o produto for registrado, basta trocar ali.

## Teste

[`brand/flutter/test/globalpac_loading_test.dart`](../brand/flutter/test/globalpac_loading_test.dart) confere fundo, tamanho e centro da marca, ausência de texto visível, rótulo de leitor de tela e movimento reduzido. Com `GLOBALPAC_PRINTS=<pasta>` também grava os prints. Para rodar, com a marca aplicada no RustDesk 1.5.5:

```sh
cp <repo>/brand/flutter/globalpac_loading.dart flutter/lib/common/widgets/
cp <repo>/brand/flutter/test/globalpac_loading_test.dart flutter/test/
cd flutter && flutter test test/globalpac_loading_test.dart
```
