// Tela de carregamento do Globalpac-Remote no padrao PageLoading do
// @globalpac-ti/ui 0.12.0 (Globalpac-UI #16). O pacote e React, entao aqui a
// tela e reproduzida em Flutter com os mesmos valores de styles/loading.css e
// styles/tokens.css. Detalhes em docs/carregamento.md.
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

/// Fundo da PageLoading: hsl(var(--muted) / 0.3) sobre hsl(var(--background)).
const Color _fundoClaro = Color(0xFFE9EEF5);
const Color _fundoEscuro = Color(0xFF0A1222);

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
      child: ColoredBox(
        color: escuro ? _fundoEscuro : _fundoClaro,
        child: Center(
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
      ),
    );
  }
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
