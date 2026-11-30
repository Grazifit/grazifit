import 'package:flutter/material.dart';
import 'package:shared/dtos/aula_rotulos.dart';

import '../../../core/design_system/components/app_bar_interna.dart';
import '../../../core/design_system/components/botao_primario.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/mensagem_erro.dart';
import '../data/aula_avulsa_admin_data.dart';

enum EstadoProfessoresAulaAvulsa { carregando, vazio, erro, semConexao, dados }

/// Formulário Admin para criar uma aula sem cronograma.
/// Dados e ações são recebidos por construtor, sem chamada de rede.
class AulaAvulsaAdminScreen extends StatefulWidget {
  const AulaAvulsaAdminScreen({
    super.key,
    this.professores = const [],
    this.estadoProfessores = EstadoProfessoresAulaAvulsa.vazio,
    this.onTentarNovamente,
    this.onSalvar,
    this.agora = DateTime.now,
    this.inicial,
    this.titulo = 'Nova aula avulsa',
    this.textoAcao = 'Criar aula',
    this.travarDataHorarioProfessor = false,
    this.mensagemDeErro,
  });

  final List<ProfessorAulaAvulsaOpcao> professores;
  final EstadoProfessoresAulaAvulsa estadoProfessores;
  final VoidCallback? onTentarNovamente;

  /// Erro lançado aqui vira mensagem na tela; o formulário continua aberto.
  final Future<void> Function(NovaAulaAvulsaAdmin)? onSalvar;
  final DateTime Function() agora;

  /// Valores já preenchidos (edição); nulo = formulário vazio.
  final NovaAulaAvulsaAdmin? inicial;
  final String titulo;
  final String textoAcao;

  /// Com alunos agendados, data, horário e professor não podem mudar.
  final bool travarDataHorarioProfessor;

  /// Texto do erro por código; nulo = [mensagemDoErro].
  final String Function(ApiException)? mensagemDeErro;

  @override
  State<AulaAvulsaAdminScreen> createState() => _AulaAvulsaAdminScreenState();
}

class _AulaAvulsaAdminScreenState extends State<AulaAvulsaAdminScreen> {
  static const _verde = Color(0xFF005B50);
  static const _laranja = Color(0xFFE97542);
  static const _cinza = Color(0xFF78827F);
  // Cores e fonte do manual de marca, usadas só nos seletores de data e hora.
  static const _brandPrimary = Color(0xFF02594F);
  static const _branco = Color(0xFFFFFFFF);
  static const _n800 = Color(0xFF28312F);
  static const _brandAccent = Color(0xFFE37747);
  static const _n300 = Color(0xFFC0CBC8);
  static const _n500 = Color(0xFF6C7977);
  static const _fonte = 'Barlow';

  final _formKey = GlobalKey<FormState>();
  late DateTime? _data = widget.inicial?.data;
  late TimeOfDay? _horaInicio = _paraHora(widget.inicial?.horaInicio);
  late TimeOfDay? _horaFim = _paraHora(widget.inicial?.horaFim);
  late int? _professorId = widget.inicial?.professorId;
  late String? _categoria = widget.inicial?.categoria;
  late TipoAulaAvulsaAdmin? _tipo = widget.inicial?.tipo;
  late int _vagas = widget.inicial?.vagasMaxima ?? 0;
  String? _erroData;
  String? _erroHorario;
  String? _erroVagas;
  bool _enviando = false;

  bool get _travado => widget.travarDataHorarioProfessor;

  static TimeOfDay? _paraHora(String? hhmm) {
    if (hhmm == null) return null;
    final partes = hhmm.split(':');
    return TimeOfDay(hour: int.parse(partes[0]), minute: int.parse(partes[1]));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: appBarInterna(context, widget.titulo),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                _campoData(),
                const SizedBox(height: 20),
                _campoHorario(),
                const SizedBox(height: 20),
                _campoProfessor(),
                const SizedBox(height: 20),
                _campoCategoria(),
                const SizedBox(height: 20),
                _campoTipo(),
                const SizedBox(height: 20),
                _campoVagas(),
              ],
            ),
          ),
        ),
        bottomNavigationBar: BarraAcaoInferior(
          texto: widget.textoAcao,
          onPressed: _enviando ? null : _salvar,
        ),
      );
  }

  Widget _campoData() {
    final texto = _data == null
        ? 'Selecionar data'
        : '${_data!.day.toString().padLeft(2, '0')}/'
              '${_data!.month.toString().padLeft(2, '0')}/'
              '${_data!.year}';
    return _CampoSelecao(
      titulo: 'Data',
      valor: texto,
      erro: _erroData,
      onTap: _travado ? null : _selecionarData,
    );
  }

  Widget _campoHorario() {
    final inicio = _horaInicio;
    final fim = _horaFim;
    final texto = inicio == null || fim == null
        ? 'Selecionar horário'
        : '${_formatarHora(inicio)} – ${_formatarHora(fim)}';
    return _CampoSelecao(
      titulo: 'Horário',
      valor: texto,
      helper: 'Fim depois do início',
      erro: _erroHorario,
      onTap: _travado ? null : _selecionarHorario,
    );
  }

  Widget _campoProfessor() {
    final habilitado =
        widget.estadoProfessores == EstadoProfessoresAulaAvulsa.dados &&
        widget.professores.isNotEmpty &&
        !_travado;
    final textoEstado = switch (widget.estadoProfessores) {
      EstadoProfessoresAulaAvulsa.carregando => 'Carregando professores',
      EstadoProfessoresAulaAvulsa.vazio => 'Aguardando lista de professores',
      EstadoProfessoresAulaAvulsa.erro =>
        'Não foi possível carregar professores',
      EstadoProfessoresAulaAvulsa.semConexao => 'Sem conexão',
      EstadoProfessoresAulaAvulsa.dados => 'Selecionar professor',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<int>(
          value: _professorId,
          decoration: const InputDecoration(
            labelText: 'Professor',
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(),
          ),
          hint: Text(textoEstado),
          items: [
            for (final professor in widget.professores)
              DropdownMenuItem(
                value: professor.id,
                child: Text(professor.nome),
              ),
          ],
          onChanged: habilitado
              ? (valor) => setState(() => _professorId = valor)
              : null,
          validator: (valor) => valor == null ? 'Selecione o professor' : null,
        ),
        if (widget.estadoProfessores == EstadoProfessoresAulaAvulsa.erro ||
            widget.estadoProfessores ==
                EstadoProfessoresAulaAvulsa.semConexao) ...[
          const SizedBox(height: 4),
          TextButton(
            onPressed: widget.onTentarNovamente,
            child: const Text('Tentar novamente'),
          ),
        ],
      ],
    );
  }

  Widget _campoCategoria() {
    return DropdownButtonFormField<String>(
      initialValue: _categoria,
      decoration: const InputDecoration(
        labelText: 'Categoria',
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(),
      ),
      hint: const Text('Selecionar categoria'),
      items: [
        for (final categoria in rotulosCategoriaAula.entries)
          DropdownMenuItem(value: categoria.key, child: Text(categoria.value)),
      ],
      onChanged: (valor) => setState(() => _categoria = valor),
      validator: (valor) => valor == null ? 'Selecione a categoria' : null,
    );
  }

  Widget _campoTipo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Tipo', style: TextStyle(color: _cinza, fontSize: 14)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            for (final tipo in TipoAulaAvulsaAdmin.values)
              _OpcaoTipo(
                rotulo: tipo.rotulo,
                selecionada: _tipo == tipo,
                onTap: () => setState(() {
                  _tipo = tipo;
                  if (tipo == TipoAulaAvulsaAdmin.personal && _vagas > 3) {
                    _vagas = 3;
                  }
                  _erroVagas = null;
                }),
              ),
          ],
        ),
      ],
    );
  }

  Widget _campoVagas() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Vagas', style: TextStyle(color: _cinza, fontSize: 14)),
        const SizedBox(height: 12),
        Row(
          children: [
            _BotaoContador(
              simbolo: '−',
              onPressed: _vagas > 0 ? () => _alterarVagas(-1) : null,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                '$_vagas',
                style: const TextStyle(
                  color: _laranja,
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            _BotaoContador(simbolo: '+', onPressed: () => _alterarVagas(1)),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          _tipo == TipoAulaAvulsaAdmin.personal
              ? 'Personal comporta até 3 alunos'
              : 'Informe o total de vagas',
          style: const TextStyle(fontSize: 12, color: _cinza),
        ),
        if (_erroVagas != null) ...[
          const SizedBox(height: 6),
          Text(
            _erroVagas!,
            style: TextStyle(
              color: Theme.of(context).colorScheme.error,
              fontSize: 12,
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _selecionarData() async {
    final agora = widget.agora();
    final hoje = DateTime(agora.year, agora.month, agora.day);
    final data = await showDatePicker(
      context: context,
      initialDate: _data ?? hoje,
      firstDate: hoje,
      lastDate: DateTime(2100),
      builder: _temaMarca,
    );
    if (data == null || !mounted) return;
    setState(() {
      _data = data;
      _erroData = null;
    });
  }

  Future<void> _selecionarHorario() async {
    final inicio = await showTimePicker(
      context: context,
      initialTime: _horaInicio ?? TimeOfDay.fromDateTime(widget.agora()),
      helpText: 'Horário de início',
      builder: _temaRelogio,
    );
    if (inicio == null || !mounted) return;
    final fim = await showTimePicker(
      context: context,
      initialTime: _horaFim ?? TimeOfDay.fromDateTime(widget.agora()),
      helpText: 'Horário de fim',
      builder: _temaRelogio,
    );
    if (fim == null || !mounted) return;
    setState(() {
      _horaInicio = inicio;
      _horaFim = fim;
      _erroHorario = null;
    });
  }

  Widget _temaRelogio(BuildContext context, Widget? child) {
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
      child: _temaMarca(context, child),
    );
  }

  Widget _temaMarca(BuildContext context, Widget? child) {
    final tema = Theme.of(context);
    WidgetStateColor selecionado(Color sim, Color nao) =>
        WidgetStateColor.resolveWith(
          (estados) => estados.contains(WidgetState.selected) ? sim : nao,
        );
    final botao = TextButton.styleFrom(
      foregroundColor: _brandPrimary,
      textStyle: const TextStyle(
        fontFamily: _fonte,
        fontWeight: FontWeight.w600,
      ),
    );
    return Theme(
      data: tema.copyWith(
        colorScheme: tema.colorScheme.copyWith(
          primary: _brandPrimary,
          onPrimary: _branco,
          secondary: _brandPrimary,
          onSecondary: _branco,
          surface: _branco,
          onSurface: _n800,
          onSurfaceVariant: _n500,
          outline: _n300,
          outlineVariant: _n300,
          surfaceTint: _branco,
          surfaceContainerHigh: _branco,
          surfaceContainerHighest: _branco,
        ),
        textTheme: tema.textTheme.apply(
          fontFamily: _fonte,
          bodyColor: _n800,
          displayColor: _n800,
        ),
        primaryTextTheme: tema.primaryTextTheme.apply(fontFamily: _fonte),
        textButtonTheme: TextButtonThemeData(style: botao),
        datePickerTheme: DatePickerThemeData(
          backgroundColor: _branco,
          surfaceTintColor: _branco,
          headerBackgroundColor: _brandPrimary,
          headerForegroundColor: _branco,
          dividerColor: _n300,
          weekdayStyle: const TextStyle(fontFamily: _fonte, color: _n500),
          dayForegroundColor: selecionado(_branco, _n800),
          dayBackgroundColor: selecionado(_brandPrimary, Colors.transparent),
          todayForegroundColor: selecionado(_branco, _brandPrimary),
          todayBackgroundColor: selecionado(_brandPrimary, Colors.transparent),
          todayBorder: const BorderSide(color: _brandPrimary, width: 1.5),
          dayShape: WidgetStateProperty.resolveWith(
            (estados) => estados.contains(WidgetState.selected)
                ? const _CirculoSelecionado()
                : const CircleBorder(),
          ),
          cancelButtonStyle: botao,
          confirmButtonStyle: botao,
        ),
        timePickerTheme: TimePickerThemeData(
          backgroundColor: _branco,
          dialBackgroundColor: _n300.withValues(alpha: 0.35),
          dialHandColor: _brandPrimary,
          dialTextColor: selecionado(_branco, _n800),
          hourMinuteColor: selecionado(_brandPrimary, _branco),
          hourMinuteTextColor: selecionado(_branco, _n800),
          // No modo relógio o Flutter não varia a borda por estado.
          hourMinuteShape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: const BorderSide(color: _n300),
          ),
          inputDecorationTheme: InputDecorationThemeData(
            contentPadding: EdgeInsets.zero,
            filled: true,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Colors.transparent),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: _brandAccent, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: tema.colorScheme.error, width: 2),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: tema.colorScheme.error, width: 2),
            ),
            hintStyle: tema.textTheme.displayMedium?.copyWith(
              fontFamily: _fonte,
              color: _n800.withValues(alpha: 0.36),
            ),
            errorStyle: const TextStyle(fontSize: 0),
          ),
          helpTextStyle: const TextStyle(fontFamily: _fonte, color: _n500),
          entryModeIconColor: _n500,
          timeSelectorSeparatorColor: const WidgetStatePropertyAll(_n800),
          cancelButtonStyle: botao,
          confirmButtonStyle: botao,
        ),
      ),
      child: child!,
    );
  }

  void _alterarVagas(int incremento) {
    setState(() {
      final novoTotal = _vagas + incremento;
      _vagas = _tipo == TipoAulaAvulsaAdmin.personal && novoTotal > 3
          ? 3
          : novoTotal;
      _erroVagas = null;
    });
  }

  String? _validarHorario() {
    final inicio = _horaInicio;
    final fim = _horaFim;
    final data = _data;
    if (inicio == null || fim == null) {
      return 'Selecione o horário de início e fim';
    }
    if (_minutos(fim) <= _minutos(inicio)) {
      return 'O fim deve ser depois do início';
    }
    final agora = widget.agora();
    final hoje = data != null &&
        data.year == agora.year &&
        data.month == agora.month &&
        data.day == agora.day;
    if (hoje && _minutos(inicio) < agora.hour * 60 + agora.minute) {
      return 'O horário de início já passou';
    }
    return null;
  }

  int _minutos(TimeOfDay hora) => hora.hour * 60 + hora.minute;

  Future<void> _salvar() async {
    final valido = _formKey.currentState?.validate() ?? false;
    setState(() {
      _erroData = _data == null ? 'Selecione a data' : null;
      _erroHorario = _validarHorario();
      _erroVagas = _vagas < 1 ? 'Informe ao menos uma vaga' : null;
    });
    final callback = widget.onSalvar;
    if (!valido ||
        _erroData != null ||
        _erroHorario != null ||
        _erroVagas != null ||
        _tipo == null ||
        _professorId == null ||
        _categoria == null ||
        callback == null) {
      return;
    }

    setState(() => _enviando = true);
    try {
      await callback(
        NovaAulaAvulsaAdmin(
          data: _data!,
          horaInicio: _formatarHora(_horaInicio!),
          horaFim: _formatarHora(_horaFim!),
          professorId: _professorId!,
          tipo: _tipo!,
          categoria: _categoria!,
          vagasMaxima: _vagas,
        ),
      );
    } catch (erro) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            erro is ApiException
                ? (widget.mensagemDeErro ?? mensagemDoErro)(erro)
                : mensagemErroGeral,
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  String _formatarHora(TimeOfDay hora) =>
      '${hora.hour.toString().padLeft(2, '0')}:'
      '${hora.minute.toString().padLeft(2, '0')}';
}

class _CampoSelecao extends StatelessWidget {
  const _CampoSelecao({
    required this.titulo,
    required this.valor,
    required this.onTap,
    this.helper,
    this.erro,
  });

  final String titulo;
  final String valor;
  final VoidCallback? onTap;
  final String? helper;
  final String? erro;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titulo,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(6),
          child: InkWell(
            borderRadius: BorderRadius.circular(6),
            onTap: onTap,
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.centerLeft,
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFBECBC8)),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(valor, style: const TextStyle(fontSize: 15)),
            ),
          ),
        ),
        if (helper != null || erro != null) ...[
          const SizedBox(height: 6),
          Text(
            erro ?? helper!,
            style: TextStyle(
              color: erro == null
                  ? const Color(0xFF78827F)
                  : Theme.of(context).colorScheme.error,
              fontSize: 12,
            ),
          ),
        ],
      ],
    );
  }
}

class _OpcaoTipo extends StatelessWidget {
  const _OpcaoTipo({
    required this.rotulo,
    required this.selecionada,
    required this.onTap,
  });

  final String rotulo;
  final bool selecionada;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selecionada ? const Color(0xFF005B50) : const Color(0xFFEFF3F2),
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Text(
            rotulo,
            style: TextStyle(
              color: selecionada ? Colors.white : const Color(0xFF33413F),
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }
}

class _BotaoContador extends StatelessWidget {
  const _BotaoContador({required this.simbolo, required this.onPressed});

  final String simbolo;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48,
      height: 48,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF33413F),
          backgroundColor: Colors.white,
          side: const BorderSide(color: Color(0xFFBECBC8)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          padding: EdgeInsets.zero,
        ),
        child: Text(simbolo, style: const TextStyle(fontSize: 20)),
      ),
    );
  }
}

// Mantém a borda laranja mesmo quando o dia selecionado é hoje.
class _CirculoSelecionado extends CircleBorder {
  const _CirculoSelecionado()
    : super(side: const BorderSide(color: Color(0xFFE37747), width: 2));

  @override
  CircleBorder copyWith({BorderSide? side, double? eccentricity}) => this;
}
