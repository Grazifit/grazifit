import 'package:flutter/material.dart';
import 'package:shared/erros/codigo_erro.dart';

import '../../../core/data/repositorios.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/mensagem_erro.dart';
import '../../../core/utils/formatadores.dart';
import '../../avaliacoes/screens/avaliacao_fisica_screen.dart';
import '../data/perfil_aluno.dart';
import '../data/perfil_repository.dart';
import '../widgets/endereco_opcional.dart';
import '../widgets/limite_saude.dart';

/// Tela de edição de perfil do aluno. Telefone, endereço e saúde são editáveis.
/// Nome, e-mail, CPF e nascimento aparecem em leitura: a academia os altera.
class EditarPerfilAlunoScreen extends StatefulWidget {
  /// Dados atuais do aluno, usados para pré-preencher os campos.
  final PerfilAluno perfil;

  /// Se não for informado, usa o definido em `core/data/repositorios.dart`.
  final PerfilRepository? repository;

  const EditarPerfilAlunoScreen({
    super.key,
    required this.perfil,
    this.repository,
  });

  @override
  State<EditarPerfilAlunoScreen> createState() =>
      _EditarPerfilAlunoScreenState();
}

class _EditarPerfilAlunoScreenState extends State<EditarPerfilAlunoScreen> {
  static const Color kGreen = Color(0xFF1B5E3C);
  static const Color kFieldFill = Color(0xFFF5F5F5);
  static const Color kHint = Color(0xFF9AA0A6);
  static const String kAvisoAcademia = 'Alteração pela academia';

  late final TextEditingController _telefoneCtrl;
  late final TextEditingController _restricaoCtrl;
  late final TextEditingController _observacoesCtrl;
  final _endereco = EnderecoController();
  final _formKey = GlobalKey<FormState>();

  bool _salvando = false;
  String? _erroTelefone;
  String? _erroEndereco;

  late final PerfilRepository _repo =
      widget.repository ?? Repositorios.perfil;

  @override
  void initState() {
    super.initState();
    _telefoneCtrl = TextEditingController(text: widget.perfil.telefone);
    _restricaoCtrl = TextEditingController(
      text: widget.perfil.restricaoMedica ?? '',
    );
    _observacoesCtrl = TextEditingController(
      text: widget.perfil.observacoesSaude ?? '',
    );
    _endereco.preencherCom(widget.perfil.endereco);
  }

  @override
  void dispose() {
    _telefoneCtrl.dispose();
    _restricaoCtrl.dispose();
    _observacoesCtrl.dispose();
    _endereco.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (_salvando) return;
    setState(() {
      _erroTelefone = null;
      _erroEndereco = null;
    });
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _salvando = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await _repo.atualizarPerfil(
        telefone: _telefoneCtrl.text.trim(),
        endereco: _endereco.toJson(),
        // Endereço salvo apagado por completo: manda null para remover.
        removerEndereco:
            _endereco.toJson() == null && widget.perfil.endereco != null,
        restricaoMedica: _restricaoCtrl.text.trim(),
        observacaoSaude: _observacoesCtrl.text.trim(),
      );
      if (!mounted) return;
      navigator.pop(true);
      messenger.showSnackBar(
        const SnackBar(content: Text('Alterações salvas!')),
      );
    } on ApiException catch (erro) {
      if (!mounted) return;
      final campo = _campoDoErro(erro);
      final texto = mensagemDoErro(erro);
      setState(() {
        _salvando = false;
        _erroTelefone = campo == 'telefone' ? texto : null;
        _erroEndereco = campo == 'endereco' ? texto : null;
      });
      if (campo == null) {
        messenger.showSnackBar(SnackBar(content: Text(texto)));
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _salvando = false);
      messenger.showSnackBar(
        const SnackBar(content: Text(mensagemErroGeral)),
      );
    }
  }

  /// Campo editável apontado pelo backend (`telefone` ou `endereco`), ou
  /// `null` quando o erro não é de um campo desta tela.
  static String? _campoDoErro(ApiException erro) {
    if (erro.codigoErro != CodigoErro.campoInvalido) return null;
    final campo = erro.campo ?? '';
    if (campo == 'telefone') return 'telefone';
    if (campo == 'endereco' || campo.startsWith('endereco.')) return 'endereco';
    return null;
  }

  String? _validarTelefone(String? valor) {
    return (valor ?? '').trim().isEmpty ? 'Informe o telefone.' : null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildCamposDestacados(),
                      const SizedBox(height: 20),
                      _buildEnderecoExpansivel(),
                      const SizedBox(height: 12),
                      _buildSaude(),
                      const SizedBox(height: 12),
                      _buildAvaliacaoFisica(),
                    ],
                  ),
                ),
              ),
            ),
            _buildBotaoSalvar(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: kGreen),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          const Text(
            'Editar perfil',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCamposDestacados() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSomenteLeitura(
            label: 'Nome completo',
            valor: widget.perfil.nome,
          ),
          const SizedBox(height: 16),
          _buildSomenteLeitura(
            label: 'CPF',
            valor: Formatadores.cpf(widget.perfil.cpf),
          ),
          const SizedBox(height: 16),
          _buildSomenteLeitura(label: 'E-mail', valor: widget.perfil.email),
          const SizedBox(height: 16),
          _buildSomenteLeitura(
            label: 'Nascimento',
            valor: widget.perfil.nascimento,
          ),
          const SizedBox(height: 16),
          _buildCampo(
            label: 'Telefone',
            controller: _telefoneCtrl,
            hint: 'Com DDD',
            keyboardType: TextInputType.phone,
            validator: _validarTelefone,
            erro: _erroTelefone,
          ),
        ],
      ),
    );
  }

  Widget _buildSomenteLeitura({required String label, required String valor}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: Colors.black87,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFE9EAEC),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            valor.isEmpty ? '—' : valor,
            style: const TextStyle(fontSize: 15, color: Colors.black54),
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          kAvisoAcademia,
          style: TextStyle(fontSize: 11.5, color: kHint),
        ),
      ],
    );
  }

  Widget _buildCampo({
    required String label,
    required TextEditingController controller,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
    String? erro,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: Colors.black87,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          validator: validator,
          style: const TextStyle(fontSize: 15),
          decoration: InputDecoration(
            filled: true,
            fillColor: kFieldFill,
            errorText: erro,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          hint,
          style: const TextStyle(fontSize: 11.5, color: kHint),
        ),
      ],
    );
  }

  Widget _buildEnderecoExpansivel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        EnderecoOpcional(
          controller: _endereco,
        ),
        if (_erroEndereco != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              _erroEndereco!,
              style: const TextStyle(fontSize: 12, color: Colors.redAccent),
            ),
          ),
      ],
    );
  }

  Widget _buildSaude() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Informações de saúde',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 12),
          _buildCampoSaude(
            label: 'Restrição médica',
            helper: 'Lesões, cirurgias, limitações. Opcional.',
            controller: _restricaoCtrl,
          ),
          const SizedBox(height: 16),
          _buildCampoSaude(
            label: 'Observações de saúde',
            helper: 'Medicamentos, condições, o que achar relevante. Opcional.',
            controller: _observacoesCtrl,
          ),
        ],
      ),
    );
  }

  /// Campo de saúde com contador e limite de [limiteCaracteresSaude].
  Widget _buildCampoSaude({
    required String label,
    required String helper,
    required TextEditingController controller,
  }) {
    final excede = erroLimiteSaude(controller.text) != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: Colors.black87,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          maxLines: 2,
          minLines: 1,
          validator: erroLimiteSaude,
          onChanged: (_) => setState(() {}),
          style: const TextStyle(fontSize: 15),
          decoration: InputDecoration(
            hintText: '—',
            filled: true,
            fillColor: kFieldFill,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: Text(
                helper,
                style: const TextStyle(fontSize: 11.5, color: kHint),
              ),
            ),
            Text(
              '${contarCaracteresSaude(controller.text)}/$limiteCaracteresSaude',
              style: TextStyle(
                fontSize: 11.5,
                color: excede ? Colors.redAccent : kHint,
              ),
            ),
          ],
        ),
      ],
    );
  }

  void _abrirAvaliacaoFisica() {
    Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const AvaliacaoFisicaScreen()),
    );
  }

  Widget _buildAvaliacaoFisica() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: Color(0xFFE0E0E0)),
          bottom: BorderSide(color: Color(0xFFE0E0E0)),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Avaliação física',
            style: TextStyle(fontSize: 15, color: Colors.black87),
          ),
          TextButton(
            onPressed: _abrirAvaliacaoFisica,
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(0, 0),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'Abrir',
              style: TextStyle(
                color: kGreen,
                fontWeight: FontWeight.w600,
                fontSize: 15,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBotaoSalvar(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SizedBox(
        height: 50,
        child: ElevatedButton(
          onPressed: _salvando ? null : _salvar,
          style: ElevatedButton.styleFrom(
            backgroundColor: kGreen,
            foregroundColor: Colors.white,
            disabledBackgroundColor: kGreen.withValues(alpha: 0.6),
            disabledForegroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: _salvando
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                )
              : const Text(
                  'Salvar alterações',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
        ),
      ),
    );
  }
}
