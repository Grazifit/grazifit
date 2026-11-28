import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/dtos/aluno_criacao_dto.dart';
import 'package:shared/dtos/endereco_dto.dart';
import 'package:shared/validacoes/senha.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/mensagem_erro.dart';
import '../../../core/utils/formatadores.dart';
import '../../../core/utils/validadores.dart';
import '../state/cadastro_aluno_notifier.dart';
import '../widgets/endereco_opcional.dart';

/// Callback para salvar o formulário de cadastro do aluno.
/// A implementação de integração pode lançar uma exceção em caso de falha.
typedef SalvarCadastroAluno = Future<void> Function({
  required String nome,
  required String cpf,
  required String email,
  required String nascimento,
  required String senha,
});

/// Cadastro administrativo de aluno, incluindo a ação para redefinir senha.
///
/// Com [criacao], valida o formulário, envia `POST /aluno` e fecha a tela
/// devolvendo `true`; os atalhos de redefinir senha e avaliação física
/// ficam ocultos.
class CriarCadastroAlunoScreen extends ConsumerStatefulWidget {
  const CriarCadastroAlunoScreen({
    super.key,
    this.criacao = false,
    this.nomeInicial,
    this.cpfInicial,
    this.emailInicial,
    this.nascimentoInicial,
    this.senhaRedefinida = false,
    this.onRedefinirSenha,
    this.onSalvar,
    this.onAbrirAvaliacao,
  });

  final bool criacao;
  final String? nomeInicial;
  final String? cpfInicial;
  final String? emailInicial;
  final String? nascimentoInicial;
  final bool senhaRedefinida;
  final Future<void> Function()? onRedefinirSenha;
  final SalvarCadastroAluno? onSalvar;
  final VoidCallback? onAbrirAvaliacao;

  @override
  ConsumerState<CriarCadastroAlunoScreen> createState() =>
      _CriarCadastroAlunoScreenState();
}

class _CriarCadastroAlunoScreenState
    extends ConsumerState<CriarCadastroAlunoScreen> {
  static const Color kGreen = Color(0xFF1B5E3C);
  static const Color kFieldFill = Color(0xFFF5F5F5);
  static const Color kHint = Color(0xFF9AA0A6);

  final _formKey = GlobalKey<FormState>();
  final _nomeCtrl = TextEditingController();
  final _cpfCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _telefoneCtrl = TextEditingController();
  final _nascCtrl = TextEditingController();
  final _senhaCtrl = TextEditingController();
  final _endereco = EnderecoController();

  bool _senhaRedefinida = false;
  bool _redefinindoSenha = false;
  bool _senhaVisivel = false;
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    _nomeCtrl.text = widget.nomeInicial ?? '';
    _cpfCtrl.text = widget.cpfInicial ?? '';
    _emailCtrl.text = widget.emailInicial ?? '';
    _nascCtrl.text = widget.nascimentoInicial ?? '';
    _senhaRedefinida = widget.senhaRedefinida;
  }

  @override
  void didUpdateWidget(covariant CriarCadastroAlunoScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.nomeInicial != widget.nomeInicial) {
      _nomeCtrl.text = widget.nomeInicial ?? '';
    }
    if (oldWidget.cpfInicial != widget.cpfInicial) {
      _cpfCtrl.text = widget.cpfInicial ?? '';
    }
    if (oldWidget.emailInicial != widget.emailInicial) {
      _emailCtrl.text = widget.emailInicial ?? '';
    }
    if (oldWidget.nascimentoInicial != widget.nascimentoInicial) {
      _nascCtrl.text = widget.nascimentoInicial ?? '';
    }
    if (oldWidget.senhaRedefinida != widget.senhaRedefinida) {
      _senhaRedefinida = widget.senhaRedefinida;
    }
  }

  @override
  void dispose() {
    _nomeCtrl.dispose();
    _cpfCtrl.dispose();
    _emailCtrl.dispose();
    _telefoneCtrl.dispose();
    _nascCtrl.dispose();
    _senhaCtrl.dispose();
    _endereco.dispose();
    super.dispose();
  }

  String? _validarSenha(String? valor) =>
      RegraSenha.validar(valor ?? '')?.mensagem;

  /// `dd/mm/aaaa` -> `aaaa-mm-dd`. Chamado depois da validação do campo.
  String _nascimentoIso() {
    final d = _nascCtrl.text.replaceAll(RegExp(r'\D'), '');
    return '${d.substring(4, 8)}-${d.substring(2, 4)}-${d.substring(0, 2)}';
  }

  /// Rótulos do endereço em português. Campo sem rótulo não aparece pelo
  /// nome técnico.
  static const Map<String, String> _rotulosCampo = {
    'endereco': 'Endereço',
    'endereco.rua': 'Rua',
    'endereco.numero': 'Número',
    'endereco.complemento': 'Complemento',
    'endereco.bairro': 'Bairro',
    'endereco.cidade': 'Cidade',
    'endereco.uf': 'UF',
    'endereco.cep': 'CEP',
    'endereco.pais': 'País',
  };

  String _mensagemDoCampo(String campo) {
    final rotulo = _rotulosCampo[campo];
    return rotulo == null
        ? 'Confira os dados do endereço.'
        : 'Confira o campo: $rotulo.';
  }

  /// Valida o formulário e envia `POST /aluno` pelo notifier.
  Future<void> _criar() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final EnderecoDto? endereco;
    try {
      endereco = EnderecoDto.doCorpo(_endereco.toJson());
    } on EnderecoInvalido catch (erro) {
      _mostrarMensagem(_mensagemDoCampo(erro.campo));
      return;
    }

    await ref.read(cadastroAlunoProvider.notifier).salvar(
          AlunoCriacaoDto(
            cpf: _cpfCtrl.text.replaceAll(RegExp(r'\D'), ''),
            senha: _senhaCtrl.text,
            nome: _nomeCtrl.text.trim(),
            telefone: _telefoneCtrl.text.trim(),
            email: _emailCtrl.text.trim(),
            dataNascimento: _nascimentoIso(),
            endereco: endereco,
          ),
        );
  }

  /// Sucesso fecha a tela com `true`; erro mostra o texto do código.
  void _aoMudarCadastro(AsyncValue<int?>? anterior, AsyncValue<int?> atual) {
    if (atual.valueOrNull != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aluno cadastrado.')),
      );
      Navigator.of(context).pop(true);
      return;
    }
    final erro = atual.error;
    if (erro is ApiException) _mostrarMensagem(mensagemDoErro(erro));
  }

  Future<void> _salvar() async {
    if (widget.criacao) return _criar();

    final onSalvar = widget.onSalvar;
    final messenger = ScaffoldMessenger.of(context);
    if (onSalvar == null) {
      // Sem integração, não afirmar que o cadastro foi salvo.
      messenger.showSnackBar(
        const SnackBar(content: Text('Cadastro aguardando integração.')),
      );
      return;
    }

    setState(() => _salvando = true);
    try {
      await onSalvar(
        nome: _nomeCtrl.text.trim(),
        cpf: _cpfCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
        nascimento: _nascCtrl.text.trim(),
        senha: _senhaCtrl.text,
      );
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('Cadastro salvo!')),
      );
    } catch (_) {
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Não foi possível salvar o cadastro. Tente novamente.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(cadastroAlunoProvider, _aoMudarCadastro);
    final enviando = _salvando || ref.watch(cadastroAlunoProvider).isLoading;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 430),
        child: Scaffold(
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
                          if (_senhaRedefinida) ...[
                            _buildBannerSenhaRedefinida(),
                            const SizedBox(height: 20),
                          ],
                          _buildCamposDestacados(),
                          const SizedBox(height: 20),
                          EnderecoOpcional(
                            controller: _endereco,
                            nota: 'Informações de saúde são preenchidas pelo '
                                'próprio aluno no primeiro acesso.',
                          ),
                          const SizedBox(height: 12),
                          if (!widget.criacao) ...[
                            _buildAvaliacaoFisica(),
                            _buildRedefinirSenha(),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                _buildBotaoSalvar(context, enviando),
              ],
            ),
          ),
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
            'Cadastro de aluno',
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
          _buildCampo(
            label: 'Nome completo',
            controller: _nomeCtrl,
            hint: 'Como aparece no app',
            validator: Validadores.nome,
          ),
          const SizedBox(height: 16),
          _buildCampo(
            label: 'CPF',
            controller: _cpfCtrl,
            hint: '11 dígitos',
            keyboardType: TextInputType.number,
            inputFormatters: [CpfInputFormatter()],
            validator: Validadores.cpf,
          ),
          const SizedBox(height: 16),
          _buildCampo(
            label: 'E-mail',
            controller: _emailCtrl,
            hint: 'Será a credencial de acesso',
            keyboardType: TextInputType.emailAddress,
            validator: Validadores.email,
          ),
          const SizedBox(height: 16),
          _buildCampo(
            label: 'Telefone',
            controller: _telefoneCtrl,
            hint: 'Com DDD',
            keyboardType: TextInputType.phone,
            inputFormatters: [TelefoneInputFormatter()],
            validator: Validadores.telefone,
          ),
          const SizedBox(height: 16),
          _buildCampo(
            label: 'Nascimento',
            controller: _nascCtrl,
            hint: 'dd/mm/aaaa, anterior a hoje',
            keyboardType: TextInputType.datetime,
            inputFormatters: [DataInputFormatter()],
            validator: Validadores.nascimento,
          ),
          const SizedBox(height: 16),
          _buildCampoSenha(),
        ],
      ),
    );
  }

  Widget _buildCampo({
    required String label,
    required TextEditingController controller,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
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
          inputFormatters: inputFormatters,
          validator: validator,
          style: const TextStyle(fontSize: 15),
          decoration: InputDecoration(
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
        Text(
          hint,
          style: const TextStyle(fontSize: 11.5, color: kHint),
        ),
      ],
    );
  }

  Widget _buildCampoSenha() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Senha',
          style: TextStyle(
            fontSize: 13,
            color: Colors.black87,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: _senhaCtrl,
          obscureText: !_senhaVisivel,
          validator: _validarSenha,
          style: const TextStyle(fontSize: 15),
          decoration: InputDecoration(
            hintText: 'Digite uma senha',
            hintStyle: const TextStyle(color: kHint, fontSize: 14),
            filled: true,
            fillColor: kFieldFill,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none,
            ),
            suffixIcon: IconButton(
              icon: Icon(
                _senhaVisivel ? Icons.visibility_off : Icons.visibility,
                color: kHint,
                size: 20,
              ),
              onPressed: () => setState(() => _senhaVisivel = !_senhaVisivel),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          Validadores.textoRegraSenha,
          style: TextStyle(fontSize: 11.5, color: kHint),
        ),
      ],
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
            onPressed: _abrirAvaliacao,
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

  Widget _buildRedefinirSenha() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFE0E0E0))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Redefinir senha',
            style: TextStyle(fontSize: 15, color: Colors.black87),
          ),
          TextButton(
            onPressed: _redefinindoSenha ? null : _confirmarRedefinicaoSenha,
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(0, 0),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: _redefinindoSenha
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text(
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

  Widget _buildBannerSenhaRedefinida() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: kGreen,
        borderRadius: BorderRadius.circular(4),
      ),
      child: const Row(
        children: [
          Icon(Icons.check, color: Colors.white, size: 22),
          SizedBox(width: 14),
          Text(
            'Senha redefinida',
            style: TextStyle(color: Colors.white, fontSize: 15),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmarRedefinicaoSenha() async {
    final nome = _nomeCtrl.text.trim();
    final complementoNome = nome.isEmpty ? ' do aluno' : ' de $nome';
    final confirmou = await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Fechar confirmação',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return Center(
          child: Material(
            color: Colors.transparent,
            child: Dialog(
              insetPadding: const EdgeInsets.symmetric(horizontal: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Redefinir a senha?',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'A senha atual$complementoNome deixa de valer. Este app '
                      'não tem recuperação por e-mail — a nova senha é '
                      'combinada na academia.',
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.55,
                        color: Color(0xFF374141),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () =>
                              Navigator.of(dialogContext).pop(false),
                          child: const Text(
                            'Voltar',
                            style: TextStyle(color: kGreen),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: () =>
                              Navigator.of(dialogContext).pop(true),
                          style: FilledButton.styleFrom(
                            backgroundColor: kGreen,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: const Text('Redefinir'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.96, end: 1).animate(animation),
            child: child,
          ),
        );
      },
    );

    if (confirmou != true || !mounted) return;

    final redefinirSenha = widget.onRedefinirSenha;
    if (redefinirSenha == null) {
      _mostrarMensagem('Redefinição aguardando integração.');
      return;
    }

    setState(() => _redefinindoSenha = true);
    try {
      await redefinirSenha();
      if (!mounted) return;
      setState(() => _senhaRedefinida = true);
    } catch (_) {
      if (!mounted) return;
      _mostrarMensagem(
        'Não foi possível redefinir a senha. Tente novamente.',
      );
    } finally {
      if (mounted) setState(() => _redefinindoSenha = false);
    }
  }

  void _abrirAvaliacao() {
    final abrirAvaliacao = widget.onAbrirAvaliacao;
    if (abrirAvaliacao == null) {
      _mostrarMensagem('Avaliação física aguardando integração.');
      return;
    }
    abrirAvaliacao();
  }

  void _mostrarMensagem(String mensagem) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(mensagem)));
  }

  Widget _buildBotaoSalvar(BuildContext context, bool enviando) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SizedBox(
        height: 50,
        child: ElevatedButton(
          onPressed: enviando ? null : _salvar,
          style: ElevatedButton.styleFrom(
            backgroundColor: kGreen,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: const Text(
            'Salvar cadastro',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}

/// Container com borda tracejada (dashed) reutilizável.
class DashedBorderContainer extends StatelessWidget {
  final Widget child;
  final Color color;
  final double strokeWidth;
  final double dashLength;
  final double gap;
  final double radius;

  const DashedBorderContainer({
    super.key,
    required this.child,
    this.color = Colors.blue,
    this.strokeWidth = 1.5,
    this.dashLength = 5,
    this.gap = 4,
    this.radius = 8,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedBorderPainter(
        color: color,
        strokeWidth: strokeWidth,
        dashLength: dashLength,
        gap: gap,
        radius: radius,
      ),
      child: child,
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double dashLength;
  final double gap;
  final double radius;

  _DashedBorderPainter({
    required this.color,
    required this.strokeWidth,
    required this.dashLength,
    required this.gap,
    required this.radius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Radius.circular(radius),
    );

    final path = Path()..addRRect(rrect);
    final metrics = path.computeMetrics();

    for (final metric in metrics) {
      double distance = 0;
      while (distance < metric.length) {
        final next = distance + dashLength;
        canvas.drawPath(
          metric.extractPath(distance, next.clamp(0, metric.length)),
          paint,
        );
        distance = next + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) => false;
}
