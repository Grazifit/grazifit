import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/dtos/aluno_criacao_dto.dart';
import 'package:shared/dtos/endereco_dto.dart';
import 'package:shared/erros/codigo_erro.dart';
import 'package:shared/validacoes/senha.dart';

import '../../../core/design_system/components/dialogo_confirmacao.dart';
import '../../../core/design_system/components/app_bar_interna.dart';
import '../../../core/design_system/components/botao_primario.dart';
import '../../../core/design_system/components/campo_texto.dart';
import '../../../core/design_system/components/esqueleto_cards.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/mensagem_erro.dart';
import '../../../core/utils/formatadores.dart';
import '../../../core/utils/validadores.dart';
import '../../avaliacoes/screens/avaliacao_fisica_professor_screen.dart';
import '../data/aluno_cadastro.dart';
import '../data/aluno_repository.dart';
import '../state/cadastro_aluno_notifier.dart';
import '../widgets/endereco_opcional.dart';

/// Diálogos de aluno no padrão de Patterns do Figma (quadro 14:3).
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

/// Cadastro administrativo de aluno: criação e edição.
///
/// Com [criacao], valida o formulário, envia `POST /aluno` e fecha a tela
/// devolvendo `true`; os atalhos ficam ocultos.
///
/// Na edição com [idAluno], lê o cadastro por `GET /aluno/<id>` (sem saúde),
/// salva por `PATCH /aluno/<id>` sem senha e oferece no topo: redefinir
/// senha, inativar/reativar e excluir. Excluir fecha a tela com `true`.
class CriarCadastroAlunoScreen extends ConsumerStatefulWidget {
  const CriarCadastroAlunoScreen({
    super.key,
    this.criacao = false,
    this.idAluno,
    this.onAbrirAvaliacao,
  });

  final bool criacao;
  final int? idAluno;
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
  static const Color kPerigo = Color(0xFFB3261E);

  /// Aviso de exclusão recusada porque o aluno tem histórico.
  static const textoAlunoComHistorico =
      'Este aluno tem histórico na academia e não pode ser excluído. '
      'Você pode inativá-lo.';

  final _formKey = GlobalKey<FormState>();
  final _nomeCtrl = TextEditingController();
  final _cpfCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _telefoneCtrl = TextEditingController();
  final _nascCtrl = TextEditingController();
  final _senhaCtrl = TextEditingController();
  final _endereco = EnderecoController();

  bool _carregando = false;
  ApiException? _erroCarga;
  bool _ativo = true;

  /// Havia endereço salvo ao abrir a edição: apagar tudo manda `null`.
  bool _tinhaEndereco = false;

  /// Valores dos campos como ficaram após a carga ou o último salvamento.
  /// Comparados com os atuais para saber se há alteração não salva.
  Map<String, String>? _valoresCarregados;

  bool _senhaRedefinida = false;
  bool _redefinindoSenha = false;
  bool _alterandoStatus = false;
  bool _excluindo = false;
  bool _senhaVisivel = false;
  bool _salvando = false;

  bool get _ocupado =>
      _salvando || _redefinindoSenha || _alterandoStatus || _excluindo;

  @override
  void initState() {
    super.initState();
    if (!widget.criacao && widget.idAluno != null) {
      _carregando = true;
      _carregar();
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

  AlunoRepository get _repositorio => ref.read(alunoRepositoryProvider);

  /// Lê o cadastro do aluno e preenche o formulário.
  Future<void> _carregar() async {
    try {
      final aluno = await _repositorio.buscar(widget.idAluno!);
      if (!mounted) return;
      _preencher(aluno);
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

  void _preencher(AlunoCadastro aluno) {
    _nomeCtrl.text = aluno.nome;
    _cpfCtrl.text = Formatadores.cpf(aluno.cpf);
    _emailCtrl.text = aluno.email;
    _telefoneCtrl.text = Formatadores.telefone(aluno.telefone);
    _nascCtrl.text = _dataBr(aluno.dataNascimento);
    _endereco.preencherCom(aluno.endereco);
    _ativo = aluno.ativo;
    _tinhaEndereco = aluno.endereco != null;
  }

  /// Texto de cada campo editável. A senha não entra: na edição ela não existe.
  Map<String, String> _valoresAtuais() {
    final endereco = _endereco;
    return {
      'nome': _nomeCtrl.text,
      'cpf': _cpfCtrl.text,
      'email': _emailCtrl.text,
      'telefone': _telefoneCtrl.text,
      'nascimento': _nascCtrl.text,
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
  /// Antes da carga não há o que descartar.
  bool get _temAlteracaoNaoSalva {
    final carregados = _valoresCarregados;
    if (carregados == null) return false;
    final atuais = _valoresAtuais();
    return carregados.entries.any((e) => atuais[e.key] != e.value);
  }

  /// Voltar (botão ou gesto): sem alteração, fecha direto; com alteração,
  /// pergunta antes. "Sair sem salvar" fecha sem enviar nada.
  Future<void> _tentarSair() async {
    if (!_temAlteracaoNaoSalva) {
      _fecharTela();
      return;
    }
    final sair = await _mostrarDialogo<bool>(
      (dialogContext) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Descartar alterações?',
            style: _estiloTituloDialogo,
          ),
          const SizedBox(height: 16),
          const Text(
            'Você fez mudanças que ainda não foram salvas. '
            'Se sair agora, elas serão perdidas.',
            style: _estiloTextoDialogo,
          ),
          const SizedBox(height: 16),
          _BotoesDialogo(
            acao: 'Sair sem salvar',
            rotuloVoltar: 'Cancelar',
            onVoltar: () => Navigator.of(dialogContext).pop(false),
            onConfirmar: () => Navigator.of(dialogContext).pop(true),
          ),
        ],
      ),
    );
    if (sair != true || !mounted) return;
    _fecharTela();
  }

  void _fecharTela() {
    final navegador = Navigator.of(context);
    if (navegador.canPop()) navegador.pop();
  }

  /// `aaaa-mm-dd` -> `dd/mm/aaaa`. Fora do formato, volta vazio.
  static String _dataBr(String iso) {
    final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(iso);
    if (m == null) return '';
    return '${m[3]}/${m[2]}/${m[1]}';
  }

  String? _validarSenha(String? valor) =>
      RegraSenha.validar(valor ?? '')?.mensagem;

  /// `dd/mm/aaaa` -> `aaaa-mm-dd`. Chamado depois da validação do campo.
  String _nascimentoIso() {
    final d = _nascCtrl.text.replaceAll(RegExp(r'\D'), '');
    return '${d.substring(4, 8)}-${d.substring(2, 4)}-${d.substring(0, 2)}';
  }

  String get _cpfDigitos => _cpfCtrl.text.replaceAll(RegExp(r'\D'), '');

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

  /// Valida o formulário e envia `POST /aluno` pelo notifier.
  Future<void> _criar() async {
    final formulario = _validarFormulario();
    if (!formulario.valido) return;

    await ref.read(cadastroAlunoProvider.notifier).salvar(
          AlunoCriacaoDto(
            cpf: _cpfDigitos,
            senha: _senhaCtrl.text,
            nome: _nomeCtrl.text.trim(),
            telefone: _telefoneCtrl.text.trim(),
            email: _emailCtrl.text.trim(),
            dataNascimento: _nascimentoIso(),
            endereco: formulario.endereco,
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
    return _atualizar();
  }

  /// Envia `PATCH /aluno/<id>` com os dados do formulário, sem senha.
  Future<void> _atualizar() async {
    final id = widget.idAluno;
    if (id == null) {
      // Sem aluno, não afirmar que o cadastro foi salvo.
      _mostrarMensagem('Cadastro aguardando integração.');
      return;
    }
    final formulario = _validarFormulario();
    if (!formulario.valido) return;

    setState(() => _salvando = true);
    try {
      await _repositorio.atualizar(
        id,
        nome: _nomeCtrl.text.trim(),
        cpf: _cpfDigitos,
        email: _emailCtrl.text.trim(),
        telefone: _telefoneCtrl.text.trim(),
        dataNascimento: _nascimentoIso(),
        endereco: formulario.endereco?.toJson(),
        removerEndereco: formulario.endereco == null && _tinhaEndereco,
      );
      if (!mounted) return;
      _valoresCarregados = _valoresAtuais();
      _mostrarMensagem('Cadastro salvo.');
    } on ApiException catch (erro) {
      if (!mounted) return;
      _mostrarMensagem(mensagemDoErro(erro));
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(cadastroAlunoProvider, _aoMudarCadastro);
    final enviando = _ocupado || ref.watch(cadastroAlunoProvider).isLoading;
    final formularioPronto = !_carregando && _erroCarga == null;

    // Na edição, o voltar passa por _tentarSair para checar alterações.
    return PopScope(
      canPop: widget.criacao,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _tentarSair();
      },
      child: widget.criacao
          ? _buildTelaCriacao(enviando)
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: Scaffold(
                  backgroundColor: const Color(0xFFF3F4F6),
                  body: SafeArea(
                    child: Column(
                      children: [
                        _buildHeader(context),
                        Expanded(
                          child: _carregando
                              ? const EsqueletoCards(rotulo: 'Carregando cadastro')
                              : _erroCarga != null
                                  ? _buildErroCarga(_erroCarga!)
                                  : _buildFormulario(),
                        ),
                        _buildBotaoSalvar(context, enviando || !formularioPronto),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }


  /// Cadastro de aluno no mesmo padrão visual do cadastro de professor.
  /// Mantém os campos específicos do aluno, incluindo data de nascimento.
  Widget _buildTelaCriacao(bool enviando) {
    return Scaffold(
      backgroundColor: const Color(0xD3D3D3D3),
      appBar: appBarInterna(context, 'Cadastro de aluno'),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            children: [
              CampoTexto(
                label: 'Nome completo',
                controller: _nomeCtrl,
                hint: 'Como aparece no app',
                helper: 'Como os alunos verão',
                textCapitalization: TextCapitalization.words,
                validator: Validadores.nome,
              ),
              const SizedBox(height: 20),
              CampoTexto(
                label: 'CPF',
                controller: _cpfCtrl,
                hint: '000.000.000-00',
                helper: '11 dígitos',
                keyboardType: TextInputType.number,
                inputFormatters: [CpfInputFormatter()],
                validator: Validadores.cpf,
              ),
              const SizedBox(height: 20),
              CampoTexto(
                label: 'E-mail',
                controller: _emailCtrl,
                hint: 'aluno@exemplo.com',
                helper: 'Será a credencial de acesso',
                keyboardType: TextInputType.emailAddress,
                validator: Validadores.email,
              ),
              const SizedBox(height: 20),
              CampoSenha(controller: _senhaCtrl, validator: _validarSenha),
              const SizedBox(height: 20),
              CampoTexto(
                label: 'Telefone',
                controller: _telefoneCtrl,
                hint: '(45) 90000-0000',
                helper: 'Obrigatório',
                keyboardType: TextInputType.phone,
                inputFormatters: [TelefoneInputFormatter()],
                validator: Validadores.telefone,
              ),
              const SizedBox(height: 20),
              CampoTexto(
                label: 'Nascimento',
                controller: _nascCtrl,
                hint: 'dd/mm/aaaa',
                helper: 'Data de nascimento do aluno',
                keyboardType: TextInputType.datetime,
                inputFormatters: [DataInputFormatter()],
                validator: Validadores.nascimento,
              ),
              const SizedBox(height: 20),
              EnderecoOpcional(controller: _endereco),
            ],
          ),
        ),
      ),
      bottomNavigationBar: BarraAcaoInferior(
        texto: 'Salvar cadastro',
        onPressed: enviando ? null : _salvar,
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
            if (!widget.criacao) ...[
              _buildAtalhos(),
              const SizedBox(height: 8),
            ],
            _buildCamposDestacados(),
            const SizedBox(height: 20),
            EnderecoOpcional(
              controller: _endereco,
            ),
            const SizedBox(height: 12),
            if (!widget.criacao) _buildAvaliacaoFisica(),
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

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: kGreen),
            onPressed: _tentarSair,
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
            hint: 'dd/mm/aaaa',
            keyboardType: TextInputType.datetime,
            inputFormatters: [DataInputFormatter()],
            validator: Validadores.nascimento,
          ),
          // Na edição, a senha só muda pela redefinição.
          if (widget.criacao) ...[
            const SizedBox(height: 16),
            _buildCampoSenha(),
          ],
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
          rotulo: _ativo ? 'Aluno ativo' : 'Aluno inativo',
          acao: _ativo ? 'Inativar' : 'Reativar',
          carregando: _alterandoStatus,
          onPressed: _alternarStatus,
        ),
        _buildAtalho(
          rotulo: 'Excluir aluno',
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

  String get _complementoNome {
    final nome = _nomeCtrl.text.trim();
    return nome.isEmpty ? ' do aluno' : ' de $nome';
  }

  /// Diálogo do padrão de Patterns: scrim e caixa branca de 328, centralizada
  /// com 16 de margem e a 258 do topo. Sobe com o teclado.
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
                  key: const ValueKey('dialogo-aluno'),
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

  /// Pede a nova senha (com confirmação) e envia `PATCH /aluno/<id>/senha`.
  Future<void> _confirmarRedefinicaoSenha() async {
    final complementoNome = _complementoNome;
    final senha = await _mostrarDialogo<String>(
      (_) => _DialogoNovaSenha(complementoNome: complementoNome),
    );
    if (senha == null || !mounted) return;

    final id = widget.idAluno;
    if (id == null) {
      _mostrarMensagem('Redefinição aguardando integração.');
      return;
    }

    setState(() => _redefinindoSenha = true);
    try {
      await _repositorio.redefinirSenha(id, senha);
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

  /// Inativa ou reativa por `PATCH /aluno/<id>/status`.
  Future<void> _alternarStatus() async {
    final id = widget.idAluno;
    if (id == null) {
      _mostrarMensagem('Situação aguardando integração.');
      return;
    }
    final novo = !_ativo;
    final confirmou = await mostrarDialogoConfirmacao(
      context,
      titulo: novo ? 'Reativar o aluno?' : 'Inativar o aluno?',
      texto: novo
          ? 'O aluno volta a conseguir entrar no app.'
          : 'O aluno deixa de conseguir entrar no app.',
      acao: novo ? 'Reativar' : 'Inativar',
    );
    if (!confirmou || !mounted) return;

    setState(() => _alterandoStatus = true);
    try {
      await _repositorio.alterarStatus(id, ativo: novo);
      if (!mounted) return;
      setState(() => _ativo = novo);
      _mostrarMensagem(novo ? 'Aluno reativado.' : 'Aluno inativado.');
    } on ApiException catch (erro) {
      if (!mounted) return;
      _mostrarMensagem(mensagemDoErro(erro));
    } finally {
      if (mounted) setState(() => _alterandoStatus = false);
    }
  }

  /// Confirma e envia `DELETE /aluno/<id>`. Sucesso fecha a tela com `true`.
  Future<void> _confirmarExclusao() async {
    final complementoNome = _complementoNome;
    final confirmou = await _mostrarDialogo<bool>(
      (dialogContext) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Excluir o aluno?',
            style: _estiloTituloDialogo,
          ),
          const SizedBox(height: 16),
          Text(
            'O cadastro$complementoNome e o endereço serão apagados. '
            'Esta ação não pode ser desfeita.',
            style: _estiloTextoDialogo,
          ),
          const SizedBox(height: 16),
          _BotoesDialogo(
            acao: 'Excluir',
            destrutivo: true,
            onVoltar: () => Navigator.of(dialogContext).pop(false),
            onConfirmar: () => Navigator.of(dialogContext).pop(true),
          ),
        ],
      ),
    );
    if (confirmou != true || !mounted) return;

    final id = widget.idAluno;
    if (id == null) {
      _mostrarMensagem('Exclusão aguardando integração.');
      return;
    }

    setState(() => _excluindo = true);
    try {
      await _repositorio.excluir(id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aluno excluído.')),
      );
      Navigator.of(context).pop(true);
    } on ApiException catch (erro) {
      if (!mounted) return;
      _mostrarMensagem(
        erro.codigoErro == CodigoErro.registroEmUso
            ? textoAlunoComHistorico
            : mensagemDoErro(erro),
      );
    } finally {
      if (mounted) setState(() => _excluindo = false);
    }
  }

  void _abrirAvaliacao() {
    final abrirAvaliacao = widget.onAbrirAvaliacao;
    if (abrirAvaliacao != null) {
      abrirAvaliacao();
      return;
    }
    final idAluno = widget.idAluno;
    if (idAluno == null) {
      _mostrarMensagem('Avaliação física aguardando integração.');
      return;
    }
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => AvaliacaoFisicaProfessorScreen(
          idAluno: idAluno,
          nomeAluno: _valoresCarregados?['nome'],
        ),
      ),
    );
  }

  void _mostrarMensagem(String mensagem) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(mensagem)));
  }

  Widget _buildBotaoSalvar(BuildContext context, bool desabilitado) {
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

/// "Voltar" e o botão de confirmação dos diálogos do cadastro.
class _BotoesDialogo extends StatelessWidget {
  const _BotoesDialogo({
    required this.acao,
    required this.onVoltar,
    required this.onConfirmar,
    this.destrutivo = false,
    this.rotuloVoltar = 'Voltar',
  });

  final String acao;
  final VoidCallback onVoltar;
  final VoidCallback onConfirmar;
  final String rotuloVoltar;

  /// Confirma uma exclusão: o botão de confirmar fica vermelho e o foco
  /// inicial vai para Voltar.
  final bool destrutivo;

  static const _estiloBotao = TextStyle(fontSize: 14, fontWeight: FontWeight.w500);

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Wrap(
        alignment: WrapAlignment.end,
        spacing: 8,
        runSpacing: 8,
        children: [
          TextButton(
            autofocus: destrutivo,
            onPressed: onVoltar,
            style: TextButton.styleFrom(
              foregroundColor: _corMarca,
              minimumSize: const Size(0, 48),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              textStyle: _estiloBotao,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(rotuloVoltar),
          ),
          FilledButton(
            onPressed: onConfirmar,
            style: FilledButton.styleFrom(
              backgroundColor: destrutivo
                  ? _CriarCadastroAlunoScreenState.kPerigo
                  : _corMarca,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 48),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              textStyle: _estiloBotao,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(acao),
          ),
        ],
      ),
    );
  }
}

/// Nova senha e confirmação. Só fecha com a senha quando ela segue a
/// [RegraSenha] e a confirmação é igual; "Voltar" fecha sem valor.
class _DialogoNovaSenha extends StatefulWidget {
  const _DialogoNovaSenha({required this.complementoNome});

  final String complementoNome;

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
        fillColor: _CriarCadastroAlunoScreenState.kFieldFill,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide.none,
        ),
        suffixIcon: IconButton(
          icon: Icon(
            _visivel ? Icons.visibility_off : Icons.visibility,
            color: _CriarCadastroAlunoScreenState.kHint,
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
          const Text(
            'Redefinir a senha?',
            style: _estiloTituloDialogo,
          ),
          const SizedBox(height: 16),
          Text(
            'A senha atual${widget.complementoNome} deixa de valer. Este app '
            'não tem recuperação por e-mail — a nova senha é '
            'combinada na academia.',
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
              color: _CriarCadastroAlunoScreenState.kHint,
            ),
          ),
          const SizedBox(height: 16),
          _BotoesDialogo(
            acao: 'Redefinir',
            onVoltar: () => Navigator.of(context).pop(),
            onConfirmar: _confirmar,
          ),
        ],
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
