import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/models/platform_model.dart';

// Acesso continuo opt-in no Globalpac-Suporte instalado (#55).
// O Rust responde "indisponivel" fora do Suporte instalado no Windows (portatil, Linux,
// Conecta e cliente completo), e ai este bloco nao aparece.

const _cmdEstado = 'globalpac-continuo-estado';
const _cmdAtivar = 'globalpac-continuo-ativar:';
const _cmdRevogar = 'globalpac-continuo-revogar';

String _hex(String s) =>
    utf8.encode(s).map((b) => b.toRadixString(16).padLeft(2, '0')).join();

/// Mesma regra do Rust: 8 a 64 caracteres, com letra e numero, sem espaco nas pontas.
String? globalpacContinuoErroSenha(String senha) {
  if (senha.trim() != senha) return 'A senha não pode ter espaço no começo ou no fim.';
  if (senha.length < 8 || senha.length > 64) return 'Use de 8 a 64 caracteres.';
  final temLetra = senha.contains(RegExp(r'\p{L}', unicode: true));
  final temNumero = senha.contains(RegExp(r'[0-9]'));
  if (!temLetra || !temNumero) return 'Use letras e números.';
  return null;
}

class GlobalpacContinuo extends StatefulWidget {
  const GlobalpacContinuo({Key? key}) : super(key: key);

  @override
  State<GlobalpacContinuo> createState() => _GlobalpacContinuoState();
}

class _GlobalpacContinuoState extends State<GlobalpacContinuo> {
  String _estado = 'indisponivel';
  bool _ocupado = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _atualizar();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) => _atualizar());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _atualizar() async {
    final e = await bind.mainGetCommon(key: _cmdEstado);
    if (mounted && e != _estado) setState(() => _estado = e);
  }

  Future<void> _ativar() async {
    final senha = await showDialog<String>(
      context: context,
      builder: (_) => const _AtivarDialog(),
    );
    if (senha == null) return;
    setState(() => _ocupado = true);
    final r = await bind.mainGetCommon(key: '$_cmdAtivar${_hex(senha)}');
    await _depois(r, 'Não foi possível ativar o acesso contínuo.');
  }

  Future<void> _revogar() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Revogar acesso contínuo?'),
        content: const Text(
            'A senha fixa deixa de valer na hora, as conexões abertas são encerradas e o Suporte volta a usar uma senha de uso único nova.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar')),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Revogar')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _ocupado = true);
    final r = await bind.mainGetCommon(key: _cmdRevogar);
    await _depois(r, 'Não foi possível revogar. Tente de novo.');
  }

  Future<void> _depois(String r, String falha) async {
    await _atualizar();
    if (!mounted) return;
    setState(() => _ocupado = false);
    if (r != 'ok') {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
          content: Text(r == 'senha-invalida'
              ? 'Senha inválida. Use de 8 a 64 caracteres, com letras e números.'
              : falha)));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_estado != 'ativo' && _estado != 'inativo') return const Offstage();
    final ativo = _estado == 'ativo';
    // Mesma linguagem dos campos ID e Senha de uso único: barrinha azul de 2 px,
    // rótulo 14 com opacidade 0.5 e texto do tema. Sem caixa nem pílula.
    final textColor = Theme.of(context).textTheme.titleLarge?.color;
    final labelColor = textColor?.withOpacity(0.5);
    return Container(
      margin: const EdgeInsets.only(left: 20, right: 16, bottom: 13),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 2,
              decoration: const BoxDecoration(color: MyTheme.accent),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(left: 7, top: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Acesso contínuo',
                        style: TextStyle(fontSize: 14, color: labelColor)),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(4),
                            // Mesmas cores da barra de status: verde "Pronto" e cinza.
                            color: ativo
                                ? const Color.fromARGB(255, 50, 190, 166)
                                : MyTheme.darkGray,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(ativo ? 'Ligado' : 'Desligado',
                            style: TextStyle(fontSize: 14, color: textColor)),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      ativo
                          ? 'A senha fixa está liberada; a de uso único não vale agora.'
                          : 'Libere a Globalpac para acessar sem pedir senha a cada atendimento.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 30),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          textStyle: const TextStyle(fontSize: 12),
                          // Revogar usa o vermelho de erro do status, só no texto.
                          foregroundColor: ativo
                              ? const Color.fromARGB(255, 224, 79, 95)
                              : null,
                        ),
                        onPressed:
                            _ocupado ? null : (ativo ? _revogar : _ativar),
                        child: Text(ativo
                            ? 'Revogar acesso contínuo'
                            : 'Ativar acesso contínuo'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AtivarDialog extends StatefulWidget {
  const _AtivarDialog({Key? key}) : super(key: key);

  @override
  State<_AtivarDialog> createState() => _AtivarDialogState();
}

class _AtivarDialogState extends State<_AtivarDialog> {
  final _senha = TextEditingController();
  final _confirma = TextEditingController();
  bool _ciente = false;
  String? _erro;

  @override
  void dispose() {
    _senha.dispose();
    _confirma.dispose();
    super.dispose();
  }

  void _confirmar() {
    final erro = globalpacContinuoErroSenha(_senha.text) ??
        (_senha.text != _confirma.text ? 'As senhas não são iguais.' : null);
    if (erro != null) {
      setState(() => _erro = erro);
      return;
    }
    Navigator.pop(context, _senha.text);
  }

  @override
  Widget build(BuildContext context) {
    final textoMenor = Theme.of(context).textTheme.bodySmall;
    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      titlePadding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      contentPadding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      actionsPadding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      title: const Text('Ativar acesso contínuo', style: TextStyle(fontSize: 16)),
      content: SizedBox(
        width: 320,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'A equipe da Globalpac poderá acessar esta máquina com a senha fixa, sem pedir aceite. A senha de uso único fica desativada. Você pode revogar quando quiser, sem administrador.',
                style: textoMenor,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _senha,
                obscureText: true,
                decoration: const InputDecoration(
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  labelText: 'Senha fixa (mín. 8, letras e números)',
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _confirma,
                obscureText: true,
                decoration: const InputDecoration(
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  labelText: 'Repita a senha',
                ),
              ),
              const SizedBox(height: 4),
              CheckboxListTile(
                dense: true,
                visualDensity: VisualDensity.compact,
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                value: _ciente,
                onChanged: (v) => setState(() => _ciente = v ?? false),
                title: Text(
                  'Entendi que a equipe poderá acessar enquanto estiver ligado.',
                  style: textoMenor,
                ),
              ),
              if (_erro != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(_erro!, style: const TextStyle(color: Colors.red, fontSize: 12)),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar')),
        ElevatedButton(
            onPressed: _ciente ? _confirmar : null, child: const Text('Ativar')),
      ],
    );
  }
}
