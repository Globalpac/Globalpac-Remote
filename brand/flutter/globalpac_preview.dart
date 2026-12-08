// Previa da tela no app da TI (Globalpac-Remote #20). So existe no cliente completo
// "Globalpac": o Suporte e o Conecta nao tem conta nem agenda e nunca mostram isto.
//
// Dois modos:
//  - clique: item "Previa" no menu do cartao abre uma janela (cada pedido fica na auditoria);
//  - automatico: miniatura no cartao, a cada 15 s, so dos cartoes visiveis (ate 12),
//    parada com o app minimizado ou sem foco. Vem desligada; a escolha fica salva no app.
//
// A imagem fica so na memoria deste processo. Nada vai para disco, opcao ou log.
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:flutter_hbb/utils/http_service.dart' as http;
import 'package:get/get.dart';

/// Regras do modo automatico (iguais as do Console).
const int globalpacPreviewIntervaloS = 15;
const int globalpacPreviewMaxCartoes = 12;
const int globalpacPreviewEsperaMaxS = 20;
const int globalpacPreviewPollMs = 2000;

/// Opcao local (por conta) que guarda se a miniatura automatica esta ligada.
const String globalpacPreviewOptionPrefix = 'globalpac-preview-auto';

class GlobalpacPreviewResultado {
  GlobalpacPreviewResultado({
    required this.status,
    this.situacao,
    this.ociosoSegundos,
    this.imagem,
    this.erro,
  });

  /// aguardando, pronta, expirada ou invalida.
  final String status;

  /// logado, ocioso, bloqueado ou sem_usuario.
  final String? situacao;
  final int? ociosoSegundos;
  final Uint8List? imagem;
  final String? erro;

  bool get pronta => status == 'pronta';

  static GlobalpacPreviewResultado fromJson(Map<String, dynamic> json) {
    Uint8List? imagem;
    final raw = json['imagem'];
    if (raw is String) {
      final i = raw.indexOf('base64,');
      if (i >= 0) imagem = base64Decode(raw.substring(i + 7));
    }
    return GlobalpacPreviewResultado(
      status: (json['status'] ?? 'expirada').toString(),
      situacao: json['situacao']?.toString(),
      ociosoSegundos: json['ocioso_s'] is int ? json['ocioso_s'] as int : null,
      imagem: imagem,
      erro: json['erro']?.toString(),
    );
  }
}

/// Ultima captura de um cartao. Fica so na memoria.
class GlobalpacMiniatura {
  GlobalpacMiniatura({
    required this.situacao,
    required this.ociosoSegundos,
    required this.imagem,
    required this.em,
  });

  final String situacao;
  final int? ociosoSegundos;
  final Uint8List? imagem;
  final DateTime em;
}

class GlobalpacPreviewErro implements Exception {
  GlobalpacPreviewErro(this.codigo, this.status);
  final String codigo;
  final int status;

  @override
  String toString() => 'previa: $codigo ($status)';
}

String globalpacSituacaoTexto(String situacao, int? ociosoSegundos) {
  switch (situacao) {
    case 'logado':
      return 'Em uso';
    case 'ocioso':
      final s = ociosoSegundos ?? 0;
      if (s >= 3600) return 'Ociosa há ${s ~/ 3600} h';
      if (s >= 60) return 'Ociosa há ${s ~/ 60} min';
      return 'Ociosa';
    case 'bloqueado':
      return 'Tela bloqueada';
    case 'sem_usuario':
      return 'Ninguém logado';
  }
  return 'Situação desconhecida';
}

/// Controle das duas modalidades da previa no app da TI.
class GlobalpacPreview with WidgetsBindingObserver {
  GlobalpacPreview._() {
    WidgetsBinding.instance.addObserver(this);
  }

  static final GlobalpacPreview instance = GlobalpacPreview._();

  /// So o cliente completo: o Suporte e o Conecta nunca mostram a previa.
  static bool? _clienteCompleto;
  static bool get clienteCompleto => _clienteCompleto ??= _calcularCliente();

  static bool _calcularCliente() {
    if (isWeb || !isDesktop) return false;
    final nome = bind.mainGetAppNameSync();
    return !nome.contains('Suporte') && !nome.contains('Acesso');
  }

  /// Miniatura automatica ligada neste app (e para esta conta).
  final RxBool automatico = false.obs;

  /// O servidor disse que esta conta e da TI (grupo + 2FA).
  final RxBool permitido = false.obs;

  /// Ultima captura por maquina (chave: device_uuid).
  final RxMap<String, GlobalpacMiniatura> miniaturas =
      <String, GlobalpacMiniatura>{}.obs;

  final Map<String, String> _uuidPorId = {};
  final Map<String, bool> _onlinePorUuid = {};
  final Set<String> _negadas = {};
  final Map<Object, GlobalpacAlvoCartao Function()> _cartoes = {};

  String _contaCarregada = '\u0000';
  String? _sessao;
  Timer? _timer;
  bool _rodando = false;
  bool _appAtivo = true;
  DateTime _pausaAte = DateTime.fromMillisecondsSinceEpoch(0);
  int _capturas = 0;

  int get capturasNestaSessao => _capturas;

  // ---- app ativo ----------------------------------------------------------

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // So "resumed" conta: minimizado (hidden/paused) e sem foco (inactive) param tudo.
    _appAtivo = state == AppLifecycleState.resumed;
    if (state == AppLifecycleState.detached) {
      unawaited(_desligarNoServidor());
    }
    if (_appAtivo) _agendar(const Duration(seconds: 1));
  }

  // ---- agenda -------------------------------------------------------------

  /// Guarda o device_uuid que o Console manda em /api/ab/peers para a TI.
  void lembrarMaquina(dynamic linha) {
    if (linha is! Map) return;
    final id = linha['id'];
    final uuid = linha['device_uuid'];
    if (id is! String || uuid is! String || id.isEmpty || uuid.isEmpty) return;
    _uuidPorId[id] = uuid;
    _onlinePorUuid[uuid] = linha['online'] == true;
  }

  String? uuidDe(String id) => _uuidPorId[id];

  bool online(String uuid) => _onlinePorUuid[uuid] ?? false;

  // ---- conta e opcao salva ------------------------------------------------

  String get _conta => gFFI.userModel.userName.value.trim().toLowerCase();

  String get _opcao => '$globalpacPreviewOptionPrefix-$_conta';

  bool _iniciado = false;

  /// Liga a escuta da conta uma vez. Os widgets chamam depois do primeiro quadro.
  void iniciar() {
    if (_iniciado || !clienteCompleto) return;
    _iniciado = true;
    ever(gFFI.userModel.userName, (_) => sincronizarConta());
    sincronizarConta();
  }

  /// Recarrega a opcao e a permissao quando a conta muda.
  void sincronizarConta() {
    if (!clienteCompleto) return;
    final conta = gFFI.userModel.isLogin ? _conta : '';
    if (conta == _contaCarregada) return;
    _contaCarregada = conta;
    _parar(limpar: true);
    permitido.value = false;
    automatico.value = false;
    if (conta.isEmpty) return;
    automatico.value = bind.mainGetLocalOption(key: _opcao) == 'Y';
    unawaited(_verPermissao().then((_) => _agendar(Duration.zero)));
  }

  Future<void> _verPermissao() async {
    try {
      final r = await _get('/api/remoto/previa/permissao');
      permitido.value = r['permitido'] == true;
    } catch (_) {
      permitido.value = false;
    }
  }

  bool get ativo =>
      clienteCompleto && permitido.value && gFFI.userModel.isLogin;

  /// Liga ou desliga a miniatura automatica. A escolha fica salva no app.
  Future<void> definirAutomatico(bool ligar) async {
    if (!ativo && ligar) return;
    automatico.value = ligar;
    await bind.mainSetLocalOption(key: _opcao, value: ligar ? 'Y' : 'N');
    if (ligar) {
      _agendar(Duration.zero);
    } else {
      _parar(limpar: true);
      await _desligarNoServidor();
    }
  }

  // ---- cartoes visiveis ---------------------------------------------------

  void registrarCartao(Object dono, GlobalpacAlvoCartao Function() alvo) {
    _cartoes[dono] = alvo;
    if (automatico.value) _agendar(const Duration(seconds: 2));
  }

  void removerCartao(Object dono) {
    _cartoes.remove(dono);
  }

  /// Ate 12 maquinas dos cartoes visiveis, online e ainda nao negadas.
  List<String> _visiveis() {
    final vistos = <String>{};
    final lista = <String>[];
    for (final alvo in _cartoes.values.map((f) => f())) {
      final uuid = alvo.uuid;
      if (!alvo.visivel || uuid == null || !vistos.add(uuid)) continue;
      if (!(alvo.online || online(uuid)) || _negadas.contains(uuid)) continue;
      lista.add(uuid);
      if (lista.length >= globalpacPreviewMaxCartoes) break;
    }
    return lista;
  }

  // ---- ciclo automatico ---------------------------------------------------

  void _agendar(Duration espera) {
    if (!automatico.value || !ativo) return;
    _timer?.cancel();
    _timer = Timer(espera, () => unawaited(_ciclo()));
  }

  void _parar({required bool limpar}) {
    _timer?.cancel();
    _timer = null;
    if (limpar) {
      miniaturas.clear();
      _negadas.clear();
    }
  }

  Future<void> _ciclo() async {
    if (_rodando) return;
    _rodando = true;
    final inicio = DateTime.now();
    try {
      if (!automatico.value || !ativo) return;
      if (_appAtivo && DateTime.now().isAfter(_pausaAte)) {
        await _umaVolta();
      }
    } on GlobalpacPreviewErro catch (e) {
      _tratarErro(e);
    } catch (_) {
      // Rede ou formato inesperado: tenta de novo no proximo ciclo.
    } finally {
      _rodando = false;
      if (automatico.value && ativo) {
        final gasto = DateTime.now().difference(inicio);
        final resto = Duration(seconds: globalpacPreviewIntervaloS) - gasto;
        _agendar(resto.isNegative ? const Duration(seconds: 1) : resto);
      }
    }
  }

  void _tratarErro(GlobalpacPreviewErro e) {
    switch (e.status) {
      case 401:
      case 403:
        // Perdeu a conta, o grupo ou o 2FA: para e nao insiste.
        permitido.value = false;
        _sessao = null;
        _parar(limpar: true);
        break;
      case 409:
        if (e.codigo == 'sessao_invalida') _sessao = null;
        break;
      case 429:
      case 503:
        _pausaAte = DateTime.now().add(const Duration(seconds: 30));
        break;
    }
  }

  Future<void> _umaVolta() async {
    final maquinas = _visiveis();
    if (maquinas.isEmpty) return;
    final sessao = await _garantirSessao();
    final lote = await _post('/api/remoto/previa/auto/lote', {
      'sessao': sessao,
      'maquinas': maquinas,
    });
    for (final n in (lote['negadas'] as List? ?? const [])) {
      _negadas.add(n.toString());
    }
    final pedidos = <String, String>{}; // pedido -> maquina
    for (final p in (lote['pedidos'] as List? ?? const [])) {
      if (p is Map) pedidos[p['pedido'].toString()] = p['maquina'].toString();
    }
    final limite = DateTime.now().add(
      const Duration(seconds: globalpacPreviewEsperaMaxS),
    );
    while (pedidos.isNotEmpty && DateTime.now().isBefore(limite)) {
      await Future.delayed(
          const Duration(milliseconds: globalpacPreviewPollMs));
      if (!automatico.value || !_appAtivo) return;
      final r = await _post('/api/remoto/previa/auto/resultados', {
        'sessao': sessao,
        'pedidos': pedidos.keys.toList(),
      });
      for (final item in (r['resultados'] as List? ?? const [])) {
        if (item is! Map<String, dynamic>) continue;
        final pedido = item['pedido'].toString();
        final res = GlobalpacPreviewResultado.fromJson(item);
        if (res.status == 'aguardando') continue;
        final maquina = pedidos.remove(pedido);
        if (maquina == null || !res.pronta) continue;
        _capturas += 1;
        _guardar(maquina, res);
      }
    }
  }

  void _guardar(String uuid, GlobalpacPreviewResultado res) {
    miniaturas[uuid] = GlobalpacMiniatura(
      situacao: res.situacao ?? 'logado',
      ociosoSegundos: res.ociosoSegundos,
      imagem: res.imagem,
      em: DateTime.now(),
    );
    // Sem acumular: guarda as 48 capturas mais novas.
    if (miniaturas.length > 48) {
      final antigas = miniaturas.entries.toList()
        ..sort((a, b) => a.value.em.compareTo(b.value.em));
      for (final e in antigas.take(miniaturas.length - 48)) {
        miniaturas.remove(e.key);
      }
    }
  }

  Future<String> _garantirSessao() async {
    final atual = _sessao;
    if (atual != null) return atual;
    final r = await _post('/api/remoto/previa/auto/ligar', const {});
    final s = r['sessao']?.toString();
    if (s == null || s.isEmpty) throw GlobalpacPreviewErro('sem_sessao', 0);
    _sessao = s;
    _capturas = 0;
    return s;
  }

  /// Fecha a sessao no Console (grava o "desligar" com a contagem).
  Future<void> _desligarNoServidor() async {
    final s = _sessao;
    _sessao = null;
    if (s == null) return;
    try {
      await _post('/api/remoto/previa/auto/desligar', {'sessao': s});
    } catch (_) {
      // Se falhar, o Console encerra e audita a sessao parada em 5 min.
    }
  }

  // ---- modo clique --------------------------------------------------------

  /// Pede uma previa de uma maquina (cada pedido fica na auditoria do Console).
  Future<String> pedirPorClique(String uuid) async {
    final r = await _post(
      '/api/remoto/previa/${Uri.encodeComponent(uuid)}',
      {'modo': 'clique'},
    );
    final pedido = r['pedido']?.toString();
    if (pedido == null) throw GlobalpacPreviewErro('sem_pedido', 0);
    return pedido;
  }

  Future<GlobalpacPreviewResultado> consultarPedido(String pedido) async {
    final r = await _get('/api/remoto/previa/pedido/$pedido');
    return GlobalpacPreviewResultado.fromJson(r);
  }

  // ---- http ---------------------------------------------------------------

  Future<Map<String, dynamic>> _get(String caminho) async {
    final api = await bind.mainGetApiServer();
    final headers = getHttpHeaders();
    final resp = await http.get(Uri.parse('$api$caminho'), headers: headers);
    return _ler(resp);
  }

  Future<Map<String, dynamic>> _post(
    String caminho,
    Map<String, dynamic> corpo,
  ) async {
    final api = await bind.mainGetApiServer();
    final headers = getHttpHeaders();
    headers['Content-Type'] = 'application/json';
    final resp = await http.post(
      Uri.parse('$api$caminho'),
      headers: headers,
      body: jsonEncode(corpo),
    );
    return _ler(resp);
  }

  Map<String, dynamic> _ler(http.Response resp) {
    Map<String, dynamic> json = {};
    try {
      final d = jsonDecode(decode_http_response(resp));
      if (d is Map<String, dynamic>) json = d;
    } catch (_) {}
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw GlobalpacPreviewErro(
        (json['error'] ?? 'http').toString(),
        resp.statusCode,
      );
    }
    return json;
  }
}

/// O que cada cartao responde quando o ciclo pergunta se ele esta visivel.
class GlobalpacAlvoCartao {
  GlobalpacAlvoCartao({
    required this.uuid,
    required this.online,
    required this.visivel,
  });
  final String? uuid;
  final bool online;
  final bool visivel;
}
