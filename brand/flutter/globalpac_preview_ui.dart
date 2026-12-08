// Telas da previa no app da TI (Globalpac-Remote #20): miniatura no cartao, chave para ligar
// o modo automatico e a janela do modo clique. A logica fica em globalpac_preview.dart.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/common/widgets/globalpac_preview.dart';
import 'package:flutter_hbb/common/widgets/peer_card.dart'
    show PeerUiType, peerCardUiType;
import 'package:flutter_hbb/desktop/widgets/popup_menu.dart';
import 'package:flutter_hbb/models/peer_model.dart';
import 'package:flutter_hbb/models/peer_tab_model.dart';
import 'package:flutter_hbb/models/state_model.dart';
import 'package:get/get.dart';
import 'package:visibility_detector/visibility_detector.dart';

/// Uma ancora so em peer_card.dart: `Obx(...).globalpacPrevia(peer, tab)`.
extension GlobalpacPreviewWidget on Widget {
  Widget globalpacPrevia(Peer peer, PeerTabIndex tab) =>
      GlobalpacPreviewCartao(peer: peer, tab: tab, child: this);
}

/// Envolve o cartao da agenda. Fora do cliente completo, ou fora da agenda, devolve o cartao como esta.
class GlobalpacPreviewCartao extends StatefulWidget {
  const GlobalpacPreviewCartao({
    Key? key,
    required this.peer,
    required this.tab,
    required this.child,
  }) : super(key: key);

  final Peer peer;
  final PeerTabIndex tab;
  final Widget child;

  @override
  State<GlobalpacPreviewCartao> createState() => _GlobalpacPreviewCartaoState();
}

class _GlobalpacPreviewCartaoState extends State<GlobalpacPreviewCartao> {
  bool _visivel = false;

  bool get _habilitado =>
      widget.tab == PeerTabIndex.ab && GlobalpacPreview.clienteCompleto;

  @override
  void initState() {
    super.initState();
    if (!_habilitado) return;
    WidgetsBinding.instance
        .addPostFrameCallback((_) => GlobalpacPreview.instance.iniciar());
    GlobalpacPreview.instance.registrarCartao(this, () {
      return GlobalpacAlvoCartao(
        uuid: GlobalpacPreview.instance.uuidDe(widget.peer.id),
        online: widget.peer.online,
        visivel: mounted && _visivel,
      );
    });
  }

  @override
  void dispose() {
    GlobalpacPreview.instance.removerCartao(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_habilitado) return widget.child;
    return VisibilityDetector(
      key: ObjectKey(this),
      onVisibilityChanged: (info) {
        _visivel = info.visibleFraction >= 0.4;
      },
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          widget.child,
          Positioned.fill(
            // Sem clique: o cartao continua abrindo com duplo clique e abrindo o menu.
            child: IgnorePointer(child: Obx(_miniatura)),
          ),
        ],
      ),
    );
  }

  Widget _miniatura() {
    final previa = GlobalpacPreview.instance;
    final uuid = previa.uuidDe(widget.peer.id);
    final m = uuid == null ? null : previa.miniaturas[uuid];
    if (m == null ||
        !previa.automatico.value ||
        !previa.ativo ||
        stateGlobal.isPortrait.isTrue) {
      return const SizedBox.shrink();
    }
    final antiga = DateTime.now().difference(m.em).inSeconds > 60;
    final quadro = Opacity(
      opacity: antiga ? 0.5 : 1,
      child: _GlobalpacQuadro(
        miniatura: m,
        comRotulo: peerCardUiType.value == PeerUiType.grid,
      ),
    );
    if (peerCardUiType.value == PeerUiType.grid) {
      return Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: SizedBox(width: 64, height: 64, child: quadro),
        ),
      );
    }
    // Lista: ocupa a faixa colorida da esquerda, onde fica o icone do sistema.
    return Align(
      alignment: Alignment.centerLeft,
      child: SizedBox(width: 42, height: double.infinity, child: quadro),
    );
  }
}

class _GlobalpacQuadro extends StatelessWidget {
  const _GlobalpacQuadro({required this.miniatura, required this.comRotulo});

  final GlobalpacMiniatura miniatura;
  final bool comRotulo;

  IconData get _icone {
    switch (miniatura.situacao) {
      case 'bloqueado':
        return Icons.lock_outline;
      case 'sem_usuario':
        return Icons.person_off_outlined;
      case 'ocioso':
        return Icons.bedtime_outlined;
    }
    return Icons.desktop_windows_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final imagem = miniatura.imagem;
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (imagem != null)
            Image.memory(
              imagem,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              filterQuality: FilterQuality.low,
              errorBuilder: (_, __, ___) =>
                  const ColoredBox(color: Colors.black87),
            )
          else
            ColoredBox(
              color: Colors.black87,
              child: Icon(_icone,
                  color: Colors.white70, size: comRotulo ? 28 : 20),
            ),
          if (comRotulo)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                color: Colors.black54,
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Text(
                  globalpacSituacaoTexto(
                      miniatura.situacao, miniatura.ociosoSegundos),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 9),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Chave "Miniatura automática" no painel da agenda. Só aparece para a TI no cliente completo.
class GlobalpacPreviewChave extends StatefulWidget {
  const GlobalpacPreviewChave({Key? key}) : super(key: key);

  @override
  State<GlobalpacPreviewChave> createState() => _GlobalpacPreviewChaveState();
}

class _GlobalpacPreviewChaveState extends State<GlobalpacPreviewChave> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => GlobalpacPreview.instance.iniciar());
  }

  void _mudou(bool ligar) {
    final previa = GlobalpacPreview.instance;
    if (!ligar) {
      unawaited(previa.definirAutomatico(false));
      return;
    }
    gFFI.dialogManager.show((setState, close, context) {
      void confirmar() {
        close();
        unawaited(previa.definirAutomatico(true));
      }

      return CustomAlertDialog(
        title: const Text('Miniatura automática'),
        content: const Text(
          'O app vai pedir uma captura pequena das máquinas que aparecem na tela, '
          'a cada $globalpacPreviewIntervaloS s, até $globalpacPreviewMaxCartoes por vez. '
          'Para quando o app está minimizado ou sem foco. '
          'Ligar e desligar ficam na auditoria do Console, com a contagem de capturas.',
        ),
        actions: [
          dialogButton('Cancel', isOutline: true, onPressed: close),
          dialogButton('Ligar', onPressed: confirmar),
        ],
        onSubmit: confirmar,
        onCancel: close,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final previa = GlobalpacPreview.instance;
      if (!GlobalpacPreview.clienteCompleto ||
          !previa.permitido.value ||
          !gFFI.userModel.isLogin) {
        return const SizedBox.shrink();
      }
      return Tooltip(
        message:
            'Mostra a situação e uma miniatura da tela em cada máquina da agenda. '
            'Vem desligada; a escolha fica salva neste app.',
        waitDuration: const Duration(milliseconds: 500),
        child: SwitchListTile(
          dense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 8),
          title: const Text('Miniatura automática',
              style: TextStyle(fontSize: 12)),
          value: previa.automatico.value,
          onChanged: _mudou,
        ),
      );
    });
  }
}

/// Item "Prévia" do menu do cartão (modo clique). Null quando não vale (Suporte, Conecta, fora da TI).
MenuEntryBase<String>? globalpacPreviewMenuItem(
  Peer peer,
  EdgeInsets? padding,
) {
  final previa = GlobalpacPreview.instance;
  if (!GlobalpacPreview.clienteCompleto || !previa.permitido.value) return null;
  final uuid = previa.uuidDe(peer.id);
  if (uuid == null) return null;
  return MenuEntryButton<String>(
    childBuilder: (TextStyle? style) => Text('Prévia', style: style),
    proc: () => globalpacAbrirPrevia(peer, uuid),
    padding: padding,
    dismissOnClicked: true,
  );
}

void globalpacAbrirPrevia(Peer peer, String uuid) {
  final controle = _PreviaControle(uuid);
  final nome = peer.alias.isEmpty ? peer.id : peer.alias;
  gFFI.dialogManager.show((setState, close, context) {
    void fechar() {
      controle.fechar();
      close();
    }

    return CustomAlertDialog(
      title: Text('Prévia · $nome'),
      content: AnimatedBuilder(
        animation: controle,
        builder: (context, _) => _PreviaConteudo(controle: controle),
      ),
      actions: [
        AnimatedBuilder(
          animation: controle,
          builder: (context, _) => dialogButton(
            'Atualizar',
            isOutline: true,
            onPressed: controle.pedindo ? null : controle.pedir,
          ),
        ),
        dialogButton('Close', onPressed: fechar),
      ],
      onSubmit: fechar,
      onCancel: fechar,
    );
  }).then((_) => controle.fechar());
  unawaited(controle.pedir());
}

/// Estado da janela do modo clique. A imagem só existe aqui e some ao fechar.
class _PreviaControle extends ChangeNotifier {
  _PreviaControle(this.uuid);

  final String uuid;
  bool pedindo = false;
  String? mensagem;
  GlobalpacPreviewResultado? resultado;
  bool _fechado = false;

  Future<void> pedir() async {
    if (pedindo || _fechado) return;
    pedindo = true;
    mensagem = null;
    resultado = null;
    notifyListeners();
    try {
      final pedido = await GlobalpacPreview.instance.pedirPorClique(uuid);
      final limite = DateTime.now().add(const Duration(seconds: 45));
      while (!_fechado && DateTime.now().isBefore(limite)) {
        await Future.delayed(const Duration(milliseconds: 1500));
        if (_fechado) return;
        final r = await GlobalpacPreview.instance.consultarPedido(pedido);
        if (r.pronta) {
          resultado = r;
          return;
        }
        if (r.status == 'expirada') break;
      }
      mensagem = 'A máquina não respondeu. Ela pode estar offline.';
    } on GlobalpacPreviewErro catch (e) {
      mensagem = switch (e.codigo) {
        'ocupada' => 'Outra pessoa da TI já pediu a prévia desta máquina.',
        'previa_grupo' ||
        'previa_tfa' ||
        'previa_usuario' =>
          'Só a TI, com 2FA, vê a prévia.',
        'auditoria' => 'Não foi possível registrar a prévia. Tente de novo.',
        _ => 'Não foi possível pedir a prévia (${e.status}).',
      };
    } catch (_) {
      mensagem = 'Não foi possível pedir a prévia. Confira a rede.';
    } finally {
      pedindo = false;
      if (!_fechado) notifyListeners();
    }
  }

  void fechar() {
    _fechado = true;
    resultado = null;
  }
}

class _PreviaConteudo extends StatelessWidget {
  const _PreviaConteudo({required this.controle});

  final _PreviaControle controle;

  @override
  Widget build(BuildContext context) {
    final r = controle.resultado;
    final Widget corpo;
    if (controle.pedindo) {
      corpo = const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(height: 16),
          CircularProgressIndicator(),
          SizedBox(height: 12),
          Text('Pedindo a prévia. A máquina responde em até 15 s.'),
          SizedBox(height: 16),
        ],
      );
    } else if (r != null) {
      final imagem = r.imagem;
      corpo = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (imagem != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.memory(imagem,
                  fit: BoxFit.contain, gaplessPlayback: true),
            )
          else
            Container(
              height: 120,
              alignment: Alignment.center,
              color: Colors.black87,
              child: const Text('Sem imagem',
                  style: TextStyle(color: Colors.white70)),
            ),
          const SizedBox(height: 8),
          Text(
            globalpacSituacaoTexto(r.situacao ?? '', r.ociosoSegundos),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          if (r.erro != null && r.erro!.isNotEmpty) Text(r.erro!),
        ],
      );
    } else {
      corpo = Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Text(controle.mensagem ?? ''),
      );
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 320),
      child: corpo,
    );
  }
}
