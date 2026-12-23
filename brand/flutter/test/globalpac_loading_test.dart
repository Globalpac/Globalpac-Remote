// Teste de widget da tela de carregamento (PageLoading reproduzida em Flutter).
// Rodar dentro do flutter do RustDesk com a marca aplicada:
//   cp ../brand-repo/brand/flutter/globalpac_loading.dart lib/common/widgets/
//   cp ../brand-repo/brand/flutter/test/globalpac_loading_test.dart test/
//   flutter test test/globalpac_loading_test.dart
// Com GLOBALPAC_PRINTS=<pasta> tambem grava os prints em 390, 768 e 1280 px.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_hbb/common/widgets/globalpac_loading.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app({required bool escuro, bool parado = false}) => MaterialApp(
      // Tema novo a cada pumpWidget (o MaterialApp anima a troca de tema).
      key: UniqueKey(),
      debugShowCheckedModeBanner: false,
      theme: ThemeData(brightness: escuro ? Brightness.dark : Brightness.light),
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: parado),
        child: const GlobalpacPageLoading(),
      ),
    );

Future<void> _tamanho(WidgetTester tester, Size s) async {
  tester.view.physicalSize = s;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('fundo claro e escuro com o globo seguem o pacote 0.14.0', (tester) async {
    await _tamanho(tester, const Size(1280, 800));
    for (final escuro in [false, true]) {
      await tester.pumpWidget(_app(escuro: escuro));
      // Espera o globo (asset) carregar.
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
      await tester.pump();
      final fundo = tester.widget<GlobalpacFundoGlobo>(find.byType(GlobalpacFundoGlobo));
      expect(fundo.escuro, escuro);
    }
  });

  testWidgets('marca com 96 px no centro, sem texto visivel', (tester) async {
    await _tamanho(tester, const Size(390, 844));
    await tester.pumpWidget(_app(escuro: false));
    final marca = find.byType(CustomPaint).evaluate().where((e) {
      final w = e.widget as CustomPaint;
      return w.size == const Size(96, 96);
    });
    // O SizedBox de 96 px envolve o CustomPaint.
    final caixa = tester.getSize(find
        .ancestor(of: find.byType(CustomPaint), matching: find.byType(SizedBox))
        .first);
    expect(caixa, const Size(96, 96));
    expect(marca.length, lessThanOrEqualTo(1));
    final centro = tester.getCenter(find.byType(CustomPaint).last);
    expect(centro.dx, closeTo(195, 0.5));
    expect(centro.dy, closeTo(422, 0.5));
    expect(find.byType(Text), findsNothing);
  });

  testWidgets('rotulo Carregando so para leitor de tela', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_app(escuro: false));
    expect(find.bySemanticsLabel('Carregando'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('reduce motion nao anima', (tester) async {
    await tester.pumpWidget(_app(escuro: false, parado: true));
    await tester.pump(const Duration(seconds: 2));
    expect(tester.binding.transientCallbackCount, 0);
    await tester.pumpWidget(_app(escuro: false));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.binding.transientCallbackCount, greaterThan(0));
  });

  final pasta = Platform.environment['GLOBALPAC_PRINTS'];
  for (final t in const [
    [390, 844],
    [768, 1024],
    [1280, 800],
  ]) {
    for (final escuro in [false, true]) {
      testWidgets('print ${t[0]} ${escuro ? 'escuro' : 'claro'}', (tester) async {
        await _tamanho(tester, Size(t[0].toDouble(), t[1].toDouble()));
        final chave = GlobalKey();
        await tester.pumpWidget(RepaintBoundary(
          key: chave,
          child: _app(escuro: escuro),
        ));
        // ~70% do ciclo de 3,2 s: marca completa e visivel.
        await tester.pump(const Duration(milliseconds: 2240));
        if (pasta == null) return;
        final limite =
            chave.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final img = await limite.toImage(pixelRatio: 1);
          final png = await img.toByteData(format: ui.ImageByteFormat.png);
          final tema = escuro ? 'escuro' : 'claro';
          File('$pasta/remote-${t[0]}-$tema.png')
              .writeAsBytesSync(png!.buffer.asUint8List());
        });
      });
    }
  }
}
