import 'package:flutter/material.dart';

import '../data/usuarios_admin_data.dart';

enum EstadoUsuariosAdmin { carregando, vazio, erro, semConexao, dados }

enum DestinoUsuariosAdmin { inicio, pessoas, aulas, treinos }

enum CategoriaUsuariosAdmin { alunos, professores }

enum FiltroUsuariosAdmin { ativos, inativos }

/// Lista de alunos e professores do perfil Admin.
///
/// A tela trabalha com dados recebidos e callbacks opcionais. A implementação
/// vêm de `PaginaUsuariosAdmin` (Repositorios.admin).
class TelaUsuariosAdmin extends StatefulWidget {
  const TelaUsuariosAdmin({
    super.key,
    this.dados = UsuariosAdminData.vazio,
    this.estado = EstadoUsuariosAdmin.carregando,
    this.categoria = CategoriaUsuariosAdmin.alunos,
    this.filtro = FiltroUsuariosAdmin.ativos,
    this.pagina = 1,
    this.onMudarCategoria,
    this.onMudarFiltro,
    this.onMudarPagina,
    this.onTentarNovamente,
    this.onSelecionarUsuario,
    this.onAbrirAluno,
    this.onAbrirProfessor,
    this.onAbrirVinculos,
    this.onNavegar,
    this.onNovoAluno,
    this.onNovoProfessor,
    this.mostrarNavegacaoInferior = true,
  });

  final UsuariosAdminData dados;
  final EstadoUsuariosAdmin estado;

  /// Aba inicial; com [onMudarCategoria], a troca de aba vai para fora.
  final CategoriaUsuariosAdmin categoria;

  /// Situação listada na aba. A troca vai ao servidor via [onMudarFiltro].
  final FiltroUsuariosAdmin filtro;

  /// Página atual da aba ativa (começa em 1).
  final int pagina;
  final ValueChanged<CategoriaUsuariosAdmin>? onMudarCategoria;
  final ValueChanged<FiltroUsuariosAdmin>? onMudarFiltro;
  final ValueChanged<int>? onMudarPagina;
  final VoidCallback? onTentarNovamente;
  final ValueChanged<UsuarioAdminData>? onSelecionarUsuario;

  /// Abre o cadastro de um aluno com id. Sem ele, a linha mostra o resumo.
  final ValueChanged<int>? onAbrirAluno;

  /// Abre a edição de um professor com id. Sem ele, a linha mostra o resumo.
  final ValueChanged<int>? onAbrirProfessor;
  final VoidCallback? onAbrirVinculos;

  final ValueChanged<DestinoUsuariosAdmin>? onNavegar;

  /// Ações do botão de cadastro flutuante, conforme a categoria.
  final VoidCallback? onNovoAluno;
  final VoidCallback? onNovoProfessor;
  final bool mostrarNavegacaoInferior;

  static const _verde = Color(0xFF005B50);
  static const _texto = Color(0xFF33413F);
  static const _apoio = Color(0xFF78827F);
  static const _borda = Color(0xFFBECBC8);

  @override
  State<TelaUsuariosAdmin> createState() => _TelaUsuariosAdminState();
}

class _TelaUsuariosAdminState extends State<TelaUsuariosAdmin> {
  final _buscaController = TextEditingController();
  late CategoriaUsuariosAdmin _categoria = widget.categoria;
  String _termo = '';

  @override
  void didUpdateWidget(TelaUsuariosAdmin oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.categoria != oldWidget.categoria) {
      _categoria = widget.categoria;
    }
  }

  @override
  void dispose() {
    _buscaController.dispose();
    super.dispose();
  }

  @override
    @override
  Widget build(BuildContext context) {
    return Scaffold(
        body: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
            children: [
              const _TituloUsuarios(),
              const SizedBox(height: 17),
              _abasCategoria(),
              const SizedBox(height: 16),
              _campoBusca(),
              const SizedBox(height: 12),
              _filtrosStatus(),
              const SizedBox(height: 16),
              _listaUsuarios(),
              if (_mostrarPaginacao) ...[
                const SizedBox(height: 12),
                _paginacao(),
              ],
              const SizedBox(height: 16),
              _cartaoVinculos(),
            ],
          ),
        ),
        bottomNavigationBar: widget.mostrarNavegacaoInferior
            ? _navegacaoInferior(context)
            : null,
        floatingActionButton: _botaoNovoCadastro(),
      );
  }

  /// Sem os dois callbacks, a tela nao oferece cadastro.
  Widget? _botaoNovoCadastro() {
    final aoCadastrarAluno = widget.onNovoAluno;
    final aoCadastrarProfessor = widget.onNovoProfessor;
    if (aoCadastrarAluno == null || aoCadastrarProfessor == null) return null;

    final alunos = _categoria == CategoriaUsuariosAdmin.alunos;
    return FloatingActionButton.extended(
      onPressed: alunos ? aoCadastrarAluno : aoCadastrarProfessor,
      backgroundColor: TelaUsuariosAdmin._verde,
      foregroundColor: Colors.white,
      icon: Icon(alunos ? Icons.person_add : Icons.badge_outlined),
      label: Text(alunos ? 'Novo aluno' : 'Novo professor'),
    );
  }

  Widget _abasCategoria() {
    return Row(
      children: [
        _AbaCategoria(
          rotulo: 'Alunos',
          selecionada: _categoria == CategoriaUsuariosAdmin.alunos,
          onTap: () => _selecionarCategoria(CategoriaUsuariosAdmin.alunos),
        ),
        const SizedBox(width: 8),
        _AbaCategoria(
          rotulo: 'Professores',
          selecionada: _categoria == CategoriaUsuariosAdmin.professores,
          onTap: () => _selecionarCategoria(CategoriaUsuariosAdmin.professores),
        ),
      ],
    );
  }

  Widget _campoBusca() {
    final tipo = _categoria == CategoriaUsuariosAdmin.alunos
        ? 'aluno'
        : 'professor';

    return SizedBox(
      height: 48,
      child: TextField(
        controller: _buscaController,
        onChanged: (valor) => setState(
          () => _termo = valor.trim().toLowerCase(),
        ),
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Buscar $tipo',
          hintStyle: const TextStyle(
            color: TelaUsuariosAdmin._apoio,
            fontSize: 14,
          ),
          prefixIcon: const Icon(
            Icons.search,
            color: TelaUsuariosAdmin._verde,
            size: 22,
          ),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(5),
            borderSide: const BorderSide(color: TelaUsuariosAdmin._borda),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(5),
            borderSide: const BorderSide(color: TelaUsuariosAdmin._borda),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(5),
            borderSide: const BorderSide(
              color: TelaUsuariosAdmin._verde,
              width: 1.5,
            ),
          ),
        ),
      ),
    );
  }

  Widget _filtrosStatus() {
    final aoMudar = widget.onMudarFiltro;
    return Row(
      children: [
        _FiltroStatus(
          rotulo: 'Ativos',
          selecionado: widget.filtro == FiltroUsuariosAdmin.ativos,
          onTap: () => aoMudar?.call(FiltroUsuariosAdmin.ativos),
        ),
        const SizedBox(width: 8),
        _FiltroStatus(
          rotulo: 'Inativos',
          selecionado: widget.filtro == FiltroUsuariosAdmin.inativos,
          onTap: () => aoMudar?.call(FiltroUsuariosAdmin.inativos),
        ),
      ],
    );
  }

  /// Paginação só quando há mais de uma página.
  bool get _mostrarPaginacao =>
      widget.estado == EstadoUsuariosAdmin.dados && _totalPaginas > 1;

  List<UsuarioAdminData> get _usuariosDaAba =>
      _categoria == CategoriaUsuariosAdmin.alunos
          ? widget.dados.alunos
          : widget.dados.professores;

  int get _totalPaginas =>
      ((widget.dados.total ?? _usuariosDaAba.length) /
              tamanhoPaginaUsuariosAdmin)
          .ceil();

  Widget _paginacao() {
    return _Paginacao(
      pagina: widget.pagina,
      totalPaginas: _totalPaginas,
      onMudarPagina: widget.onMudarPagina,
    );
  }

  Widget _listaUsuarios() {
    return switch (widget.estado) {
      EstadoUsuariosAdmin.dados => _listaComDados(),
      EstadoUsuariosAdmin.carregando => const _EstadoLista(
          icone: null,
          mensagem: 'Carregando usuários',
          carregando: true,
        ),
      EstadoUsuariosAdmin.vazio => _EstadoLista(
          icone: Icons.search,
          mensagem: 'Não há usuários para exibir.',
        ),
      EstadoUsuariosAdmin.erro => _EstadoLista(
          icone: Icons.error_outline,
          mensagem: 'Não foi possível carregar os usuários.',
          onTentarNovamente: widget.onTentarNovamente,
        ),
      EstadoUsuariosAdmin.semConexao => _EstadoLista(
          icone: Icons.cloud_off,
          mensagem: 'Sem conexão. Confira sua internet e tente novamente.',
          onTentarNovamente: widget.onTentarNovamente,
        ),
    };
  }

  Widget _listaComDados() {
    final usuarios = _usuariosDaAba;
    // A situação já vem filtrada do servidor. Só a busca por nome fica aqui.
    final filtrados = usuarios
        .where((usuario) => usuario.nome.toLowerCase().contains(_termo))
        .toList(growable: false);

    if (filtrados.isEmpty) {
      final categoria = _categoria == CategoriaUsuariosAdmin.alunos
          ? 'aluno'
          : 'professor';
      final situacao =
          widget.filtro == FiltroUsuariosAdmin.ativos ? 'ativo' : 'inativo';
      return _EstadoLista(
        icone: Icons.search,
        mensagem: _termo.isEmpty
            ? 'Nenhum $categoria $situacao.'
            : 'Nenhum usuário encontrado.',
      );
    }

    return Material(
      color: Colors.white,
      child: Column(
        children: [
          for (var indice = 0; indice < filtrados.length; indice++) ...[
            _LinhaUsuario(
              usuario: filtrados[indice],
              onTap: () => _abrirUsuario(filtrados[indice]),
            ),
            if (indice < filtrados.length - 1)
              const Divider(height: 1, color: Color(0xFFD4DEDB)),
          ],
        ],
      ),
    );
  }

  Widget _cartaoVinculos() {
    return Material(
      color: Colors.white,
      child: InkWell(
        onTap: _abrirVinculos,
        child: SizedBox(
          height: 72,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Vínculos professor-aluno',
                    style: TextStyle(
                      color: TelaUsuariosAdmin._texto,
                      fontSize: 14,
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                  child: Text(
                    'Abrir',
                    style: TextStyle(
                      color: TelaUsuariosAdmin._verde,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _navegacaoInferior(BuildContext context) {
    final alturaComConteudo = (84 - MediaQuery.of(context).viewPadding.bottom)
        .clamp(60.0, 84.0)
        .toDouble();
    const destinos = [
      (DestinoUsuariosAdmin.inicio, Icons.home_outlined, 'Início'),
      (DestinoUsuariosAdmin.pessoas, Icons.people_outline, 'Pessoas'),
      (DestinoUsuariosAdmin.aulas, Icons.directions_run, 'Aulas'),
      (DestinoUsuariosAdmin.treinos, Icons.fitness_center, 'Treinos'),
    ];

    return Container(
      color: TelaUsuariosAdmin._verde,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: alturaComConteudo,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              for (final destino in destinos)
                _ItemNavegacao(
                  icone: destino.$2,
                  rotulo: destino.$3,
                  selecionado: destino.$1 == DestinoUsuariosAdmin.pessoas,
                  onTap: () => _selecionarDestino(context, destino.$1),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _selecionarCategoria(CategoriaUsuariosAdmin categoria) {
    if (_categoria == categoria) return;
    setState(() {
      _categoria = categoria;
      _termo = '';
      _buscaController.clear();
    });
    widget.onMudarCategoria?.call(categoria);
  }

  void _abrirUsuario(UsuarioAdminData usuario) {
    if (widget.onSelecionarUsuario != null) {
      widget.onSelecionarUsuario!(usuario);
      return;
    }
    final abrirAluno = widget.onAbrirAluno;
    final abrirProfessor = widget.onAbrirProfessor;
    final id = usuario.id;
    if (_categoria == CategoriaUsuariosAdmin.alunos &&
        abrirAluno != null &&
        id != null) {
      abrirAluno(id);
      return;
    }
    if (_categoria == CategoriaUsuariosAdmin.professores &&
        abrirProfessor != null &&
        id != null) {
      abrirProfessor(id);
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _DetalheUsuario(
        usuario: usuario,
        mostrarVinculo: usuario.complemento != null,
      ),
    );
  }

  void _abrirVinculos() {
    if (widget.onAbrirVinculos != null) {
      widget.onAbrirVinculos!();
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const _VinculosAguardandoIntegracao(),
    );
  }

  void _selecionarDestino(BuildContext context, DestinoUsuariosAdmin destino) {
    if (widget.onNavegar != null) {
      widget.onNavegar!(destino);
      return;
    }
    if (destino == DestinoUsuariosAdmin.pessoas) return;

    final nome = switch (destino) {
      DestinoUsuariosAdmin.inicio => 'Início',
      DestinoUsuariosAdmin.aulas => 'Aulas',
      DestinoUsuariosAdmin.treinos => 'Treinos',
      DestinoUsuariosAdmin.pessoas => 'Pessoas',
    };
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('A área de $nome aguarda integração.'),
          duration: const Duration(seconds: 2),
        ),
      );
  }
}

/// Setas e números de página. Mostra até cinco números em volta da atual.
class _Paginacao extends StatelessWidget {
  const _Paginacao({
    required this.pagina,
    required this.totalPaginas,
    this.onMudarPagina,
  });

  final int pagina;
  final int totalPaginas;
  final ValueChanged<int>? onMudarPagina;

  @override
  Widget build(BuildContext context) {
    var primeira = pagina - 2;
    if (primeira + 4 > totalPaginas) primeira = totalPaginas - 4;
    if (primeira < 1) primeira = 1;
    final ultima = primeira + 4 > totalPaginas ? totalPaginas : primeira + 4;
    final aoMudar = onMudarPagina;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          tooltip: 'Página anterior',
          onPressed: aoMudar == null || pagina <= 1
              ? null
              : () => aoMudar(pagina - 1),
          icon: const Icon(Icons.chevron_left, color: TelaUsuariosAdmin._verde),
        ),
        for (var numero = primeira; numero <= ultima; numero++) ...[
          if (numero > primeira) const SizedBox(width: 4),
          _BotaoPagina(
            numero: numero,
            selecionada: numero == pagina,
            onTap: aoMudar == null || numero == pagina
                ? null
                : () => aoMudar(numero),
          ),
        ],
        IconButton(
          tooltip: 'Próxima página',
          onPressed: aoMudar == null || pagina >= totalPaginas
              ? null
              : () => aoMudar(pagina + 1),
          icon: const Icon(Icons.chevron_right, color: TelaUsuariosAdmin._verde),
        ),
      ],
    );
  }
}

class _BotaoPagina extends StatelessWidget {
  const _BotaoPagina({
    required this.numero,
    required this.selecionada,
    required this.onTap,
  });

  final int numero;
  final bool selecionada;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selecionada,
      label: 'Página $numero',
      child: Material(
        color: selecionada
            ? TelaUsuariosAdmin._verde
            : const Color(0xFFEFF3F2),
        borderRadius: BorderRadius.circular(5),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(5),
          child: SizedBox(
            width: 40,
            height: 40,
            child: Center(
              child: Text(
                '$numero',
                style: TextStyle(
                  color: selecionada ? Colors.white : TelaUsuariosAdmin._texto,
                  fontSize: 12,
                  fontWeight: selecionada ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TituloUsuarios extends StatelessWidget {
  const _TituloUsuarios();

  @override
  Widget build(BuildContext context) {
    return const Text(
      'Usuários',
      style: TextStyle(
        color: TelaUsuariosAdmin._texto,
        fontSize: 25,
        fontWeight: FontWeight.w700,
        height: 1,
      ),
    );
  }
}

class _AbaCategoria extends StatelessWidget {
  const _AbaCategoria({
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
      color: selecionada ? TelaUsuariosAdmin._verde : const Color(0xFFEFF3F2),
      borderRadius: BorderRadius.circular(5),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(5),
        child: SizedBox(
          height: 40,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13),
            child: Center(
              child: Text(
                rotulo,
                style: TextStyle(
                  color: selecionada ? Colors.white : TelaUsuariosAdmin._texto,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FiltroStatus extends StatelessWidget {
  const _FiltroStatus({
    required this.rotulo,
    required this.selecionado,
    required this.onTap,
  });

  final String rotulo;
  final bool selecionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selecionado ? const Color(0xFFE2ECE9) : const Color(0xFFEFF3F2),
      borderRadius: BorderRadius.circular(5),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(5),
        child: SizedBox(
          height: 40,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Center(
              child: Text(
                rotulo,
                style: TextStyle(
                  color: TelaUsuariosAdmin._texto,
                  fontSize: 12,
                  fontWeight: selecionado ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LinhaUsuario extends StatelessWidget {
  const _LinhaUsuario({
    required this.usuario,
    required this.onTap,
  });

  final UsuarioAdminData usuario;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final complemento = usuario.complemento;
    final subtitulo = complemento == null || complemento.isEmpty
        ? usuario.status
        : '${usuario.status} · $complemento';

    return Material(
      color: Colors.white,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 67,
          width: double.infinity,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  usuario.nome,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: TelaUsuariosAdmin._texto,
                    fontSize: 13,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: TelaUsuariosAdmin._apoio,
                    fontSize: 10,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EstadoLista extends StatelessWidget {
  const _EstadoLista({
    required this.icone,
    required this.mensagem,
    this.carregando = false,
    this.onTentarNovamente,
  });

  final IconData? icone;
  final String mensagem;
  final bool carregando;
  final VoidCallback? onTentarNovamente;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 100),
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      color: Colors.white,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (carregando)
            const CircularProgressIndicator(color: TelaUsuariosAdmin._verde)
          else if (icone != null)
            Icon(icone, size: 30, color: TelaUsuariosAdmin._verde),
          const SizedBox(height: 10),
          Text(
            mensagem,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: TelaUsuariosAdmin._apoio,
              fontSize: 12,
            ),
          ),
          if (onTentarNovamente != null) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: onTentarNovamente,
              child: const Text('Tentar novamente'),
            ),
          ],
        ],
      ),
    );
  }
}

class _ItemNavegacao extends StatelessWidget {
  const _ItemNavegacao({
    required this.icone,
    required this.rotulo,
    required this.selecionado,
    required this.onTap,
  });

  final IconData icone;
  final String rotulo;
  final bool selecionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selecionado,
      label: rotulo,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 72,
          height: 68,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: selecionado ? 28 : 0,
                height: 3,
                margin: const EdgeInsets.only(bottom: 7),
                decoration: BoxDecoration(
                  color: selecionado ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Icon(
                icone,
                size: 22,
                color: selecionado ? Colors.white : Colors.white70,
              ),
              const SizedBox(height: 4),
              Text(
                rotulo,
                style: TextStyle(
                  color: selecionado ? Colors.white : Colors.white70,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetalheUsuario extends StatelessWidget {
  const _DetalheUsuario({
    required this.usuario,
    required this.mostrarVinculo,
  });

  final UsuarioAdminData usuario;
  final bool mostrarVinculo;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              usuario.nome,
              style: const TextStyle(
                color: TelaUsuariosAdmin._texto,
                fontSize: 21,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            _LinhaDetalhe(rotulo: 'Situação', valor: usuario.status),
            if (mostrarVinculo && usuario.complemento != null)
              _LinhaDetalhe(
                rotulo: 'Vínculo',
                valor: usuario.complemento!,
              ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: TelaUsuariosAdmin._verde,
                ),
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Fechar'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VinculosAguardandoIntegracao extends StatelessWidget {
  const _VinculosAguardandoIntegracao();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Vínculos professor-aluno',
              style: TextStyle(
                color: TelaUsuariosAdmin._texto,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Esta área está pronta para receber a navegação e os dados de vínculos.',
              style: TextStyle(
                color: TelaUsuariosAdmin._apoio,
                fontSize: 13,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: TelaUsuariosAdmin._verde,
                ),
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Fechar'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LinhaDetalhe extends StatelessWidget {
  const _LinhaDetalhe({required this.rotulo, required this.valor});

  final String rotulo;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
            child: Text(
              rotulo,
              style: const TextStyle(
                color: TelaUsuariosAdmin._apoio,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              valor,
              style: const TextStyle(
                color: TelaUsuariosAdmin._texto,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
