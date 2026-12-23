// Tela de carregamento do Globalpac-Remote no padrao PageLoading do
// @globalpac-ti/ui 0.14.0 (Globalpac-UI #18): o fundo do EDMAR, com o globo
// Globalpac e, no escuro, as duas manchas azuis. O pacote e React, entao aqui a
// tela e reproduzida em Flutter com os mesmos valores de styles/loading.css e
// styles/tokens.css. Detalhes em docs/carregamento.md.
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Unico ponto com a identidade do produto na tela de carregamento.
/// O Globalpac-Remote ainda nao esta no registro de produtos do pacote; ate la
/// o id e provisorio e a marca e o logo do proprio sistema (brand/logo.svg).
/// Quando o EDMAR · Coord registrar o produto, troque so estas constantes.
class GlobalpacLoadingProduto {
  GlobalpacLoadingProduto._();

  static const String id = 'remote';

  /// Azul da marca (meio do gradiente do logo).
  static const Color cor = Color(0xFF1778EE);
}

/// Canvas da PageLoading 0.14.0: hsl(var(--background)).
const Color _canvasClaro = Color(0xFFEAEFF6);
const Color _canvasEscuro = Color(0xFF020817);

/// Veu por cima do globo: hsl(var(--muted) / 0.3), com --muted do tema.
const Color _veuClaro = Color(0x4DE6ECF4);
const Color _veuEscuro = Color(0x4D1E293B);

/// Manchas azuis do escuro: hsl(var(--primary) / 0.2) e / 0.1, --primary #3B82F6.
const Color _mancha1Escuro = Color(0x333B82F6);
const Color _mancha3Escuro = Color(0x1A3B82F6);

/// Globo do pacote (assets/globo-globalpac.png), copiado para flutter/assets.
const String _globoAsset = 'assets/globo-globalpac.png';

/// .gp-page-loading > .gp-loader__svg { width: 6rem; height: 6rem }
const double _tamanhoMarca = 96;

/// Ciclo da marca preenchida: 3.2s.
const Duration _ciclo = Duration(milliseconds: 3200);

/// App minimo mostrado na partida, enquanto a janela principal inicializa.
class GlobalpacLoadingApp extends StatelessWidget {
  const GlobalpacLoadingApp({super.key, required this.escuro});

  /// Tema escolhido no app (em main.dart: MyTheme.currentThemeMode()).
  final bool escuro;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(brightness: escuro ? Brightness.dark : Brightness.light),
      home: const GlobalpacPageLoading(),
    );
  }
}

class GlobalpacPageLoading extends StatefulWidget {
  const GlobalpacPageLoading({super.key, this.label = 'Carregando'});

  /// So para leitor de tela.
  final String label;

  @override
  State<GlobalpacPageLoading> createState() => _GlobalpacPageLoadingState();
}

class _GlobalpacPageLoadingState extends State<GlobalpacPageLoading>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controle =
      AnimationController(vsync: this, duration: _ciclo);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controle.stop();
    } else if (!_controle.isAnimating) {
      _controle.repeat();
    }
  }

  @override
  void dispose() {
    _controle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    final parado = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: widget.label,
      liveRegion: true,
      container: true,
      child: Stack(
        fit: StackFit.expand,
        children: [
          GlobalpacFundoGlobo(escuro: escuro),
          Center(
            child: SizedBox.square(
              dimension: _tamanhoMarca,
              child: AnimatedBuilder(
                animation: _controle,
                builder: (context, _) => CustomPaint(
                  painter: _MarcaPainter(
                    t: _controle.value,
                    parado: parado,
                    cor: GlobalpacLoadingProduto.cor,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Fundo da PageLoading 0.14.0 (styles/loading.css do pacote):
/// canvas, as duas manchas (so no escuro), o globo centralizado e o veu.
class GlobalpacFundoGlobo extends StatefulWidget {
  const GlobalpacFundoGlobo({super.key, required this.escuro});

  final bool escuro;

  @override
  State<GlobalpacFundoGlobo> createState() => _GlobalpacFundoGloboState();
}

class _GlobalpacFundoGloboState extends State<GlobalpacFundoGlobo> {
  ImageStream? _fluxo;
  ImageStreamListener? _ouvinte;
  ui.Image? _globo;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final fluxo = const AssetImage(_globoAsset).resolve(
      createLocalImageConfiguration(context),
    );
    if (fluxo.key == _fluxo?.key) return;
    _soltar();
    _fluxo = fluxo;
    _ouvinte = ImageStreamListener((info, _) {
      if (mounted) setState(() => _globo = info.image);
    });
    fluxo.addListener(_ouvinte!);
  }

  void _soltar() {
    if (_fluxo != null && _ouvinte != null) _fluxo!.removeListener(_ouvinte!);
  }

  @override
  void dispose() {
    _soltar();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _FundoPainter(escuro: widget.escuro, globo: _globo),
    );
  }
}

class _FundoPainter extends CustomPainter {
  _FundoPainter({required this.escuro, required this.globo});

  final bool escuro;
  final ui.Image? globo;

  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    canvas.clipRect(area);
    canvas.drawRect(area, Paint()..color = escuro ? _canvasEscuro : _canvasClaro);

    if (escuro) {
      // .gp-atmosphere__wash: circulos com filter: blur(64px).
      final borrao = MaskFilter.blur(BlurStyle.normal, 64);
      // data-n=1: left 18%, top -8rem, 46rem.
      canvas.drawCircle(
        Offset(size.width * 0.18 + 368, -128 + 368),
        368,
        Paint()
          ..color = _mancha1Escuro
          ..maskFilter = borrao,
      );
      // data-n=3: left 50%, top 45%, 36rem, centralizado pelo translate(-50%, -50%).
      canvas.drawCircle(
        Offset(size.width * 0.5, size.height * 0.45),
        288,
        Paint()
          ..color = _mancha3Escuro
          ..maskFilter = borrao,
      );
    }

    final img = globo;
    if (img != null) {
      // width: min(160vmin, 90rem).
      final vmin = size.shortestSide;
      final lado = vmin * 1.6 < 1440 ? vmin * 1.6 : 1440.0;
      final destino = Rect.fromCenter(
        center: area.center,
        width: lado,
        height: lado,
      );
      // Claro: opacity 0.12 e multiply. Escuro: opacity 0.16 e screen.
      canvas.drawImageRect(
        img,
        Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
        destino,
        Paint()
          ..filterQuality = FilterQuality.high
          ..color = Color.fromRGBO(255, 255, 255, escuro ? 0.16 : 0.12)
          ..blendMode = escuro ? BlendMode.screen : BlendMode.multiply,
      );
    }

    canvas.drawRect(area, Paint()..color = escuro ? _veuEscuro : _veuClaro);
  }

  @override
  bool shouldRepaint(_FundoPainter old) =>
      old.escuro != escuro || old.globo != globo;
}

/// Os dois ponteiros de brand/logo.svg, no viewBox 0 0 512 512.
const List<List<Offset>> _ponteiros = [
  [Offset(242, 242), Offset(130, 130), Offset(202, 118), Offset(242, 82)],
  [Offset(270, 270), Offset(382, 382), Offset(310, 394), Offset(270, 430)],
];

/// Recorte do pacote para marca preenchida: viewBox "56 56 400 400".
const double _vbOrigem = 56;
const double _vbLado = 400;

/// Contorno animado (outline 14) e traco do preenchimento (stroke-width 14 do logo).
const double _contorno = 14;

Path _caminho(List<Offset> pontos) {
  final p = Path()..moveTo(pontos.first.dx, pontos.first.dy);
  for (final o in pontos.skip(1)) {
    p.lineTo(o.dx, o.dy);
  }
  return p..close();
}

/// Interpola entre dois quadros com ease-in-out, como o CSS entre keyframes.
double _trecho(double t, double t0, double t1, double v0, double v1) {
  if (t <= t0) return v0;
  if (t >= t1) return v1;
  final k = Curves.easeInOut.transform((t - t0) / (t1 - t0));
  return v0 + (v1 - v0) * k;
}

class _MarcaPainter extends CustomPainter {
  _MarcaPainter({required this.t, required this.parado, required this.cor});

  final double t;
  final bool parado;
  final Color cor;

  @override
  void paint(Canvas canvas, Size size) {
    final caminhos = _ponteiros.map(_caminho).toList();
    canvas.save();
    final escala = size.width / _vbLado;
    canvas.scale(escala);
    canvas.translate(-_vbOrigem, -_vbOrigem);

    Paint preenchido(double opacidade) => Paint()
      ..color = cor.withOpacity(opacidade)
      ..style = PaintingStyle.fill;
    Paint traco(double opacidade, double largura) => Paint()
      ..color = cor.withOpacity(opacidade)
      ..style = PaintingStyle.stroke
      ..strokeWidth = largura
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    // Trilho fraco por baixo (.gp-loader__track { opacity: 0.18 }).
    for (final c in caminhos) {
      canvas.drawPath(c, preenchido(0.18));
      canvas.drawPath(c, traco(0.18, _contorno));
    }

    if (parado) {
      // Sem animacao sobra a marca completa.
      for (final c in caminhos) {
        canvas.drawPath(c, preenchido(1));
        canvas.drawPath(c, traco(1, _contorno));
      }
      canvas.restore();
      return;
    }

    // gp-loader-fill: 0-40% oculto, 65-85% visivel, 100% oculto.
    final opFill = t < 0.40
        ? 0.0
        : t < 0.65
            ? _trecho(t, 0.40, 0.65, 0, 1)
            : t < 0.85
                ? 1.0
                : _trecho(t, 0.85, 1.0, 1, 0);
    if (opFill > 0) {
      for (final c in caminhos) {
        canvas.drawPath(c, preenchido(opFill));
        canvas.drawPath(c, traco(opFill, _contorno));
      }
    }

    // gp-loader-outline: desenha ate 55%, segura, some ate 70%.
    final offset = _trecho(t, 0, 0.55, 101, 0);
    final opTraco = t < 0.55 ? 1.0 : _trecho(t, 0.55, 0.70, 1, 0);
    final fracao = ((100 - offset) / 100).clamp(0.0, 1.0);
    if (opTraco > 0 && fracao > 0) {
      final pincel = traco(opTraco, _contorno);
      for (final c in caminhos) {
        for (final m in c.computeMetrics()) {
          canvas.drawPath(m.extractPath(0, m.length * fracao), pincel);
        }
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MarcaPainter old) =>
      old.t != t || old.parado != parado || old.cor != cor;
}
