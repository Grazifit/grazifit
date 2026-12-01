// app/lib/features/avaliacoes/screens/avaliacao_fisica_professor_screen.dart
//
// Avaliação física do aluno, edição do dia (professor): peso, altura, IMC
// calculado automaticamente e observação. Aberta pelo item "Avaliação física"
// do Detalhe do aluno. Lê `GET /aluno/<id>/avaliacoes/atual` e salva em
// `POST /aluno/<id>/avaliacoes/hoje`. Não é a mesma tela que "Registrar
// medida do aluno" (essa é a do próprio aluno, com altura travada).

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system/components/app_bar_interna.dart';
import '../../../core/design_system/components/botao_primario.dart';
import '../../../core/design_system/components/campo_texto.dart';
import '../../../core/design_system/tokens/cores_provisorias.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/mensagem_erro.dart';
import '../../vinculos/state/vinculos_providers.dart';
import '../data/avaliacao_repository.dart';
import 'avaliacao_fisica_screen.dart' show corFundoAvaliacao;

class AvaliacaoFisicaProfessorScreen extends ConsumerStatefulWidget {
  const AvaliacaoFisicaProfessorScreen({
    super.key,
    required this.idAluno,
    this.nomeAluno,
  });

  final int idAluno;
  final String? nomeAluno;

  @override
  ConsumerState<AvaliacaoFisicaProfessorScreen> createState() =>
      _AvaliacaoFisicaProfessorScreenState();
}

class _AvaliacaoFisicaProfessorScreenState
    extends ConsumerState<AvaliacaoFisicaProfessorScreen> {
  static const double _pesoMax = 500;
  static const double _alturaMax = 3;

  /// Número com até duas casas decimais (vírgula ou ponto).
  static final _formatoNumero = RegExp(r'^\d+([.,]\d{1,2})?$');

  final _formKey = GlobalKey<FormState>();
  final _pesoController = TextEditingController();
  final _alturaController = TextEditingController();
  final _imcController = TextEditingController();
  final _observacaoController = TextEditingController();
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    _pesoController.addListener(_recalcularImc);
    _alturaController.addListener(_recalcularImc);
    _recalcularImc();
    _preencherDaAvaliacaoAtual();
  }

  /// Pré-preenche com a avaliação mais recente; a observação só se for a de
  /// hoje (o registro que será atualizado).
  Future<void> _preencherDaAvaliacaoAtual() async {
    try {
      final atual = await ref
          .read(avaliacaoRepositoryProvider)
          .atual(widget.idAluno);
      if (!mounted || atual == null) return;
      String fmt(double v, int casas) =>
          v.toStringAsFixed(casas).replaceAll('.', ',');
      if (_pesoController.text.isEmpty) {
        _pesoController.text = fmt(atual.peso, 1);
      }
      if (_alturaController.text.isEmpty) {
        _alturaController.text = fmt(atual.altura, 2);
      }
      if (atual.data == _hojeIso && _observacaoController.text.isEmpty) {
        _observacaoController.text = atual.observacao ?? '';
      }
    } catch (_) {
      // Sem a avaliação atual, os campos ficam em branco.
    }
  }

  static String _doisDigitos(int n) => n.toString().padLeft(2, '0');

  String get _hojeIso {
    final d = DateTime.now();
    return '${d.year}-${_doisDigitos(d.month)}-${_doisDigitos(d.day)}';
  }

  String get _hoje {
    final d = DateTime.now();
    return '${_doisDigitos(d.day)}/${_doisDigitos(d.month)}/${d.year}';
  }

  @override
  void dispose() {
    _pesoController.dispose();
    _alturaController.dispose();
    _imcController.dispose();
    _observacaoController.dispose();
    super.dispose();
  }

  double? _numero(String? texto) =>
      double.tryParse((texto ?? '').trim().replaceAll(',', '.'));

  void _recalcularImc() {
    final peso = _numero(_pesoController.text);
    final altura = _numero(_alturaController.text);
    if (peso == null || altura == null || peso <= 0 || altura <= 0) {
      _imcController.text = '--';
      return;
    }
    final imc = peso / (altura * altura);
    _imcController.text = imc.toStringAsFixed(1).replaceAll('.', ',');
  }

  String? _validarPeso(String? valor) {
    final peso = _numero(valor);
    if (!_formatoNumero.hasMatch((valor ?? '').trim()) ||
        peso == null ||
        peso <= 0 ||
        peso >= _pesoMax) {
      return 'Informe um peso entre 0 e 500 kg, com até duas casas decimais.';
    }
    return null;
  }

  String? _validarAltura(String? valor) {
    final altura = _numero(valor);
    if (!_formatoNumero.hasMatch((valor ?? '').trim()) ||
        altura == null ||
        altura <= 0 ||
        altura >= _alturaMax) {
      return 'Informe uma altura entre 0 e 3 m, com até duas casas decimais.';
    }
    return null;
  }

  Future<void> _atualizar() async {
    if (_salvando || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _salvando = true);
    final mensageiro = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(avaliacaoRepositoryProvider)
          .salvar(
            widget.idAluno,
            peso: _numero(_pesoController.text)!,
            altura: _numero(_alturaController.text)!,
            observacao: _observacaoController.text.trim(),
          );
      if (!mounted) return;
      // O detalhe mostra a data e o IMC da última avaliação.
      ref.invalidate(alunoDetalheProvider(widget.idAluno));
      Navigator.of(context).pop();
      mensageiro
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Avaliação salva.')));
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _salvando = false);
      final texto = e.statusCode == 400
          ? mensagemAvaliacao(e)
          : mensagemDoErro(e);
      mensageiro
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(texto)));
    } catch (_) {
      if (!mounted) return;
      setState(() => _salvando = false);
      mensageiro
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text(mensagemErroGeral)));
    }
  }

  // CampoTexto ainda não tem modo somente leitura.
  Widget _bloqueado(Widget campo) => Opacity(
    opacity: 0.6,
    child: IgnorePointer(child: ExcludeFocus(child: campo)),
  );

  @override
  Widget build(BuildContext context) {
    final formatoDecimal = [
      FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
    ];
    return Scaffold(
      // Mesmo fundo claro da avaliação do aluno e do cadastro.
      backgroundColor: corFundoAvaliacao,
      appBar: appBarInterna(context, 'Avaliação física'),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            children: [
              Text(
                widget.nomeAluno ??
                    ref.watch(alunoDetalheProvider(widget.idAluno)).valueOrNull?.nome ??
                    '—',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Editando o registro de hoje, $_hoje',
                style: const TextStyle(fontSize: 12, color: corAlerta),
              ),
              const SizedBox(height: 20),
              CampoTexto(
                label: 'Peso (kg)',
                controller: _pesoController,
                helper: 'Entre 0 e 500',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: formatoDecimal,
                validator: _validarPeso,
              ),
              const SizedBox(height: 20),
              CampoTexto(
                label: 'Altura (m)',
                controller: _alturaController,
                helper: 'Preenchida da última avaliação',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: formatoDecimal,
                validator: _validarAltura,
              ),
              const SizedBox(height: 20),
              _bloqueado(
                CampoTexto(
                  label: 'IMC',
                  controller: _imcController,
                  helper: 'Calculado automaticamente a partir de peso e altura',
                ),
              ),
              const SizedBox(height: 20),
              CampoTexto(
                label: 'Observação',
                controller: _observacaoController,
                hint: 'Toque para escrever',
                helper: 'Opcional',
                textCapitalization: TextCapitalization.sentences,
                keyboardType: TextInputType.multiline,
                minLines: 3,
                maxLines: 5,
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: BarraAcaoInferior(
        texto: 'Atualizar avaliação',
        onPressed: _salvando ? null : _atualizar,
      ),
    );
  }
}
