import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/dtos/endereco_dto.dart';
import 'package:shared/validacoes/senha.dart';

import '../../../core/design_system/components/dialogo_confirmacao.dart';
import '../../../core/design_system/components/esqueleto_cards.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/mensagem_erro.dart';
import '../../../core/utils/formatadores.dart';
import '../../../core/utils/validadores.dart';
import '../data/professor_repository.dart';
import '../widgets/endereco_opcional.dart';

const _corScrimDialogo = Color(0x8C141A19);
const _corMarca = Color(0xFF02594F);
const _larguraDialogo = 328.0;
const _topoDialogo = 258.0;
const _estiloTituloDialogo = TextStyle(
  fontSize: 22,
  height: 28 / 22,
  fontWeight: FontWeight.w500,
  color: Color(0xFF28312F),
);
const _estiloTextoDialogo = TextStyle(
  fontSize: 16,
  height: 1.5,
  color: Color(0xFF3D4947),
);

/// Edição de professor pelo admin, no layout da tela de aluno.
class EditarProfessorAdminScreen extends ConsumerStatefulWidget {
  const EditarProfessorAdminScreen({super.key, required this.idProfessor});

  final int idProfessor;

  @override
  ConsumerState<EditarProfessorAdminScreen> createState() =>
      _EditarProfessorAdminScreenState();
}

class _EditarProfessorAdminScreenState
    extends ConsumerState<EditarProfessorAdminScreen> {
  static const Color kGreen = Color(0xFF1B5E3C);
  static const Color kFieldFill = Color(0xFFF5F5F5);
  static const Color kHint = Color(0xFF9AA0A6);
  static const Color kPerigo = Color(0xFFB3261E);

  /// Aviso de remoção de endereço, que o backend não aceita.
  static const textoEnderecoNaoRemovivel =
      'Não é possível apagar o endereço do professor. Altere os campos.';

  final _formKey = GlobalKey<FormState>();
  final _nomeCtrl = TextEditingController();
  final _cpfCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _telefoneCtrl = TextEditingController();
  final _endereco = EnderecoController();

  bool _carregando = true;
  ApiException? _erroCarga;
  bool _ativo = true;

  /// Havia endereço salvo ao abrir: apagar tudo não pode ser salvo.
  bool _tinhaEndereco = false;

  /// Textos dos campos após a carga ou o último salvamento.
  Map<String, String>? _valoresCarregados;

  bool _senhaRedefinida = false;
  bool _redefinindoSenha = false;
  bool _alterandoStatus = false;
  bool _excluindo = false;
  bool _salvando = false;

  bool get _ocupado =>
      _salvando || _redefinindoSenha || _alterandoStatus || _excluindo;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void dispose() {
    _nomeCtrl.dispose();
    _cpfCtrl.dispose();
    _emailCtrl.dispose();
    _telefoneCtrl.dispose();
    _endereco.dispose();
    super.dispose();
  }

  ProfessorRepository get _repositorio => ref.read(professorRepositoryProvider);

  Future<void> _carregar() async {
    try {
      final professor = await _repositorio.buscar(widget.idProfessor);
      if (!mounted) return;
      _preencher(professor);
      _valoresCarregados = _valoresAtuais();
      setState(() => _carregando = false);
    } on ApiException catch (erro) {
      if (!mounted) return;
      setState(() {
        _carregando = false;
        _erroCarga = erro;
      });
    }
  }

  void _tentarCarregarDeNovo() {
    setState(() {
      _carregando = true;
      _erroCarga = null;
    });
    _carregar();
  }

  void _preencher(Professor professor) {
    _nomeCtrl.text = professor.nome;
    final cpf = professor.cpf;
    _cpfCtrl.text = cpf == null ? '' : Formatadores.cpf(cpf);
    _emailCtrl.text = professor.email;
    _telefoneCtrl.text = Formatadores.telefone(professor.telefone);
    _endereco.preencherCom(professor.endereco);
    _ativo = professor.status;
    _tinhaEndereco = professor.endereco != null;
  }

  /// Texto de cada campo editável. A senha não entra: ela não é lida.
  Map<String, String> _valoresAtuais() {
    final endereco = _endereco;
    return {
      'nome': _nomeCtrl.text,
      'email': _emailCtrl.text,
      'telefone': _telefoneCtrl.text,
      'cep': endereco.cep.text,
      'rua': endereco.rua.text,
      'numero': endereco.numero.text,
      'complemento': endereco.complemento.text,
      'bairro': endereco.bairro.text,
      'cidade': endereco.cidade.text,
      'uf': endereco.uf.text,
      'pais': endereco.pais.text,
    };
  }

  /// `true` quando há campo diferente do carregado ou do último salvamento.
  bool get _temAlteracaoNaoSalva {
    final carregados = _valoresCarregados;
    if (carregados == null) return false;
    final atuais = _valoresAtuais();
    return carregados.entries.any((e) => atuais[e.key] != e.value);
  }

  /// Voltar sem alteração fecha direto; com alteração, pede confirmação.
  Future<void> _tentarSair() async {
    if (!_temAlteracaoNaoSalva) {
      _fecharTela();
      return;
    }
    final sair = await mostrarDialogoConfirmacao(
      context,
      titulo: 'Descartar alterações?',
      texto:
          'Você fez mudanças que ainda não foram salvas. '
          'Se sair agora, elas serão perdidas.',
      acao: 'Sair sem salvar',
    );
    if (!sair || !mounted) return;
    _fecharTela();
  }

  void _fecharTela() {
    final navegador = Navigator.of(context);
    if (navegador.canPop()) navegador.pop();
  }

  /// Rótulos do endereço em português.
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

  /// Valida o formulário e o endereço. `false` = não enviar.
  ({bool valido, EnderecoDto? endereco}) _validarFormulario() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return (valido: false, endereco: null);
    }
    try {
      return (valido: true, endereco: EnderecoDto.doCorpo(_endereco.toJson()));
    } on EnderecoInvalido catch (erro) {
      _mostrarMensagem(_mensagemDoCampo(erro.campo));
      return (valido: false, endereco: null);
    }
  }

  /// Envia `PATCH /professor/<id>`; sucesso fecha a tela com `true`.
  Future<void> _salvar() async {
    final id = widget.idProfessor;
    final formulario = _validarFormulario();
    if (!formulario.valido) return;
    if (formulario.endereco == null && _tinhaEndereco) {
      _mostrarMensagem(textoEnderecoNaoRemovivel);
      return;
    }

    setState(() => _salvando = true);
    try {
      await _repositorio.atualizar(
        id,
        nome: _nomeCtrl.text.trim(),
        telefone: _telefoneCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
        endereco: formulario.endereco?.toJson(),
      );
      if (!mounted) return;
      _mostrarMensagem('Professor salvo.');
      Navigator.of(context).pop(true);
    } on ApiException catch (erro) {
      if (!mounted) return;
      _mostrarMensagem(mensagemDoErro(erro));
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final formularioPronto = !_carregando && _erroCarga == null;

    // O voltar passa por _tentarSair para checar alterações.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _tentarSair();
      },
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: Scaffold(
            backgroundColor: const Color(0xFFF3F4F6),
            body: SafeArea(
              child: Column(
                children: [
                  _buildHeader(),
                  Expanded(
                    child: _carregando
                        // Formulário ainda sem dados: skeleton.
                        ? const EsqueletoCards(rotulo: 'Carregando cadastro')
                        : _erroCarga != null
                        ? _buildErroCarga(_erroCarga!)
                        : _buildFormulario(),
                  ),
                  _buildBotaoSalvar(!formularioPronto || _ocupado),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFormulario() {
    return SingleChildScrollView(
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
            _buildAtalhos(),
            const SizedBox(height: 8),
            _buildCamposDestacados(),
            const SizedBox(height: 20),
            EnderecoOpcional(controller: _endereco),
          ],
        ),
      ),
    );
  }

  Widget _buildErroCarga(ApiException erro) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: kGreen, size: 32),
            const SizedBox(height: 12),
            Text(
              mensagemDoErro(erro),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: Colors.black87),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _tentarCarregarDeNovo,
              child: const Text(
                'Tentar novamente',
                style: TextStyle(color: kGreen),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: kGreen),
            onPressed: _tentarSair,
          ),
          const Expanded(
            child: Text(
              'Cadastro de professor',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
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
            hint: 'Não pode ser alterado',
            readOnly: true,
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
    bool readOnly = false,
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
          readOnly: readOnly,
          style: TextStyle(
            fontSize: 15,
            color: readOnly ? kHint : Colors.black87,
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: kFieldFill,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(hint, style: const TextStyle(fontSize: 11.5, color: kHint)),
      ],
    );
  }

  /// Atalhos da edição: redefinir senha, situação e exclusão.
  Widget _buildAtalhos() {
    return Column(
      children: [
        _buildAtalho(
          rotulo: 'Redefinir senha',
          acao: 'Abrir',
          carregando: _redefinindoSenha,
          onPressed: _confirmarRedefinicaoSenha,
          bordaSuperior: true,
        ),
        _buildAtalho(
          rotulo: _ativo ? 'Professor ativo' : 'Professor inativo',
          acao: _ativo ? 'Inativar' : 'Reativar',
          carregando: _alterandoStatus,
          onPressed: _alternarStatus,
        ),
        _buildAtalho(
          rotulo: 'Excluir professor',
          acao: 'Excluir',
          cor: kPerigo,
          carregando: _excluindo,
          onPressed: _confirmarExclusao,
        ),
      ],
    );
  }

  Widget _buildAtalho({
    required String rotulo,
    required String acao,
    required bool carregando,
    required VoidCallback onPressed,
    Color cor = kGreen,
    bool bordaSuperior = false,
  }) {
    const borda = BorderSide(color: Color(0xFFE0E0E0));
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
      decoration: BoxDecoration(
        border: Border(
          top: bordaSuperior ? borda : BorderSide.none,
          bottom: borda,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            rotulo,
            style: const TextStyle(fontSize: 15, color: Colors.black87),
          ),
          TextButton(
            onPressed: _ocupado ? null : onPressed,
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(0, 0),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: carregando
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    acao,
                    style: TextStyle(
                      color: cor,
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

  /// Diálogo com scrim e caixa branca, no padrão de Patterns.
  Future<T?> _mostrarDialogo<T>(WidgetBuilder conteudo) {
    return showGeneralDialog<T>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Fechar',
      barrierColor: _corScrimDialogo,
      transitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        final teclado = MediaQuery.viewInsetsOf(dialogContext).bottom;
        return Padding(
          padding: EdgeInsets.only(bottom: teclado),
          child: Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, _topoDialogo, 16, 0),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _larguraDialogo),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1A141A19),
                        offset: Offset(0, 8),
                        blurRadius: 12,
                      ),
                      BoxShadow(
                        color: Color(0x1F141A19),
                        offset: Offset(0, 4),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                  child: Material(
                    type: MaterialType.transparency,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: conteudo(dialogContext),
                    ),
                  ),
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
  }

  /// Pede a nova senha e envia `PATCH /professor/<id>/senha`.
  Future<void> _confirmarRedefinicaoSenha() async {
    final senha = await _mostrarDialogo<String>(
      (_) => const _DialogoNovaSenha(),
    );
    if (senha == null || !mounted) return;

    setState(() => _redefinindoSenha = true);
    try {
      await _repositorio.redefinirSenha(widget.idProfessor, senha);
      if (!mounted) return;
      setState(() => _senhaRedefinida = true);
      _mostrarMensagem('Senha redefinida.');
    } on ApiException catch (erro) {
      if (!mounted) return;
      _mostrarMensagem(mensagemDoErro(erro));
    } finally {
      if (mounted) setState(() => _redefinindoSenha = false);
    }
  }

  /// Confirma e inativa ou reativa por `PATCH /professor/<id>` com `status`.
  Future<void> _alternarStatus() async {
    final novo = !_ativo;
    final confirmou = await mostrarDialogoConfirmacao(
      context,
      titulo: novo ? 'Reativar o professor?' : 'Inativar o professor?',
      texto: novo
          ? 'O professor volta a aparecer na escolha de aulas avulsas.'
          : 'O professor deixa de aparecer na escolha de aulas avulsas.',
      acao: novo ? 'Reativar' : 'Inativar',
    );
    if (!confirmou || !mounted) return;

    setState(() => _alterandoStatus = true);
    try {
      await _repositorio.alterarStatus(widget.idProfessor, ativo: novo);
      if (!mounted) return;
      setState(() => _ativo = novo);
      _mostrarMensagem(novo ? 'Professor reativado.' : 'Professor inativado.');
    } on ApiException catch (erro) {
      if (!mounted) return;
      _mostrarMensagem(mensagemDoErro(erro));
    } finally {
      if (mounted) setState(() => _alterandoStatus = false);
    }
  }

  /// Confirma e envia `DELETE /professor/<id>`; sucesso fecha com `true`.
  Future<void> _confirmarExclusao() async {
    final confirmou = await mostrarDialogoConfirmacao(
      context,
      titulo: 'Excluir o professor?',
      texto:
          'O cadastro e o endereço serão apagados. '
          'Esta ação não pode ser desfeita.',
      acao: 'Excluir',
      destrutivo: true,
    );
    if (!confirmou || !mounted) return;

    setState(() => _excluindo = true);
    try {
      await _repositorio.excluir(widget.idProfessor);
      if (!mounted) return;
      _mostrarMensagem('Professor excluído.');
      Navigator.of(context).pop(true);
    } on ApiException catch (erro) {
      if (!mounted) return;
      _mostrarMensagem(mensagemDoErro(erro));
    } finally {
      if (mounted) setState(() => _excluindo = false);
    }
  }

  void _mostrarMensagem(String mensagem) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(mensagem)));
  }

  Widget _buildBotaoSalvar(bool desabilitado) {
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
          onPressed: desabilitado ? null : _salvar,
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

/// Nova senha e confirmação; só fecha com valor quando segue a regra e confere.
class _DialogoNovaSenha extends StatefulWidget {
  const _DialogoNovaSenha();

  @override
  State<_DialogoNovaSenha> createState() => _DialogoNovaSenhaState();
}

class _DialogoNovaSenhaState extends State<_DialogoNovaSenha> {
  final _formKey = GlobalKey<FormState>();
  final _novaCtrl = TextEditingController();
  final _confirmacaoCtrl = TextEditingController();
  bool _visivel = false;

  @override
  void dispose() {
    _novaCtrl.dispose();
    _confirmacaoCtrl.dispose();
    super.dispose();
  }

  void _confirmar() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(_novaCtrl.text);
  }

  Widget _campo(
    String rotulo,
    TextEditingController controller,
    String? Function(String?) validator,
  ) {
    return TextFormField(
      controller: controller,
      obscureText: !_visivel,
      validator: validator,
      style: const TextStyle(fontSize: 15),
      decoration: InputDecoration(
        labelText: rotulo,
        filled: true,
        fillColor: _EditarProfessorAdminScreenState.kFieldFill,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        suffixIcon: IconButton(
          icon: Icon(
            _visivel ? Icons.visibility_off : Icons.visibility,
            color: _EditarProfessorAdminScreenState.kHint,
            size: 20,
          ),
          onPressed: () => setState(() => _visivel = !_visivel),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Redefinir a senha?', style: _estiloTituloDialogo),
          const SizedBox(height: 16),
          const Text(
            'A senha atual deixa de valer. Este app não tem recuperação por '
            'e-mail — a nova senha é combinada com o professor.',
            style: _estiloTextoDialogo,
          ),
          const SizedBox(height: 16),
          _campo(
            'Nova senha',
            _novaCtrl,
            (valor) => RegraSenha.validar(valor ?? '')?.mensagem,
          ),
          const SizedBox(height: 12),
          _campo(
            'Confirmar senha',
            _confirmacaoCtrl,
            (valor) =>
                valor == _novaCtrl.text ? null : 'As senhas não conferem.',
          ),
          const SizedBox(height: 4),
          const Text(
            Validadores.textoRegraSenha,
            style: TextStyle(
              fontSize: 11.5,
              color: _EditarProfessorAdminScreenState.kHint,
            ),
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: TextButton.styleFrom(
                    foregroundColor: _corMarca,
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  child: const Text('Voltar'),
                ),
                FilledButton(
                  onPressed: _confirmar,
                  style: FilledButton.styleFrom(
                    backgroundColor: _corMarca,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  child: const Text('Redefinir'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
