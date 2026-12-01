import 'package:flutter/material.dart';

import '../../../core/data/repositorios.dart';
import '../../../core/design_system/components/dialogo_confirmacao.dart';
import '../../../core/design_system/components/escala_toque.dart';
import '../../../core/utils/formatadores.dart';
import '../../auth/screens/login_screen.dart';
import '../../avaliacoes/screens/tela_evolucao_aluno.dart';
import '../../treinos/screens/tela_treino_aluno.dart';
import '../data/perfil_aluno.dart';
import '../data/perfil_repository.dart';
import '../widgets/blocos_perfil.dart';
import '../widgets/esqueleto_perfil_aluno.dart';
import 'editar_perfil_aluno.dart';

/// Tela de perfil do aluno: cabeçalho com nome e data de entrada,
/// cards com dados de contato/documento, seção expansível de
/// informações de saúde e botão para editar o perfil.
///
/// Os dados vêm de um [PerfilRepository]. Se nenhum for informado, usa o
/// definido em `core/data/repositorios.dart`.
class TelaPerfilAluno extends StatefulWidget {
  final PerfilRepository? repository;
  final bool mostrarNavegacaoInferior;

  const TelaPerfilAluno({
    super.key,
    this.repository,
    this.mostrarNavegacaoInferior = true,
  });

  @override
  State<TelaPerfilAluno> createState() => _TelaPerfilAlunoState();
}

class _TelaPerfilAlunoState extends State<TelaPerfilAluno> {
  static const Color kGreen = Color(0xFF1B5E3C);
  static const Color kHeader = Color(0xFF2A327B); // igual ao fundo da logo
  static const Color kBackground = fundoTelaPerfil;
  static const Color kHint = corRotuloPerfil;

  bool _saudeAberta = false;
  int _navSelecionado = 3; // Perfil já selecionado

  late final PerfilRepository _repo;
  late Future<PerfilAluno> _future;

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? Repositorios.perfil;
    _future = _repo.buscarPerfil();
  }

  void _recarregar() {
    setState(() {
      _future = _repo.buscarPerfil();
    });
  }

  Future<void> _abrirEdicao(PerfilAluno perfil) async {
    // A tela de edição salva pelo repositório e devolve `true` quando deu
    // certo; aí recarregamos para mostrar os dados atualizados.
    final salvou = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            EditarPerfilAlunoScreen(perfil: perfil, repository: _repo),
      ),
    );
    if (salvou == true && mounted) _recarregar();
  }

  Future<void> _sair() async {
    final confirmou = await mostrarDialogoConfirmacao(
      context,
      titulo: 'Sair da conta?',
      acao: 'Sair',
      destrutivo: true,
    );
    if (!confirmou || !mounted) return;

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _repo.sair();
      if (!mounted) return;
      // Remove todas as telas anteriores: o "voltar" não retorna ao app logado.
      navigator.pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Não foi possível sair. Tente novamente.'),
        ),
      );
    }
  }

  void _selecionarNav(int index) {
    if (index == 0) {
      // Agenda: volta para a tela anterior.
      Navigator.of(context).pop();
    } else if (index == 1) {
      // Treinos: troca esta tela pela de treinos.
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const TelaTreinosAluno()),
      );
    } else if (index == 2) {
      // Evolução: troca esta tela pela de evolução.
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const TelaEvolucaoAluno()),
      );
    } else {
      setState(() => _navSelecionado = index);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBackground,
      body: SafeArea(
        bottom: false,
        child: FutureBuilder<PerfilAluno>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              // Skeleton com o mesmo conteúdo da tela.
              return EsqueletoPerfilAluno(construir: _buildConteudo);
            }
            if (snapshot.hasError || snapshot.data == null) {
              return _buildErro();
            }
            return _buildConteudo(snapshot.data!);
          },
        ),
      ),
      bottomNavigationBar:
          widget.mostrarNavegacaoInferior ? _buildNavInferior() : null,
    );
  }

  Widget _buildErro() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 40, color: Colors.black45),
            const SizedBox(height: 12),
            const Text(
              'Não foi possível carregar seu perfil.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.black87),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: _recarregar,
              style: OutlinedButton.styleFrom(
                foregroundColor: kGreen,
                side: const BorderSide(color: kGreen),
              ),
              child: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConteudo(PerfilAluno perfil) {
    return Column(
      children: [
        _buildCabecalho(perfil),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildCampo(valor: perfil.email, rotulo: 'E-mail'),
                const SizedBox(height: 10),
                _buildCampo(
                  valor: Formatadores.telefone(perfil.telefone),
                  rotulo: 'Telefone',
                ),
                const SizedBox(height: 10),
                _buildCampo(valor: Formatadores.cpf(perfil.cpf), rotulo: 'CPF'),
                const SizedBox(height: 10),
                _buildCampo(valor: perfil.nascimento, rotulo: 'Nascimento'),
                const SizedBox(height: 18),
                _buildInformacoesSaude(perfil),
                const SizedBox(height: 20),
                _buildBotaoEditar(perfil),
                const SizedBox(height: 12),
                _buildBotaoSair(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCabecalho(PerfilAluno perfil) {
    // O fundo da logo é o mesmo azul do cabeçalho: ela se mistura sem moldura.
    return CabecalhoPerfil(
      cor: kHeader,
      nome: perfil.nome,
      subtitulo: perfil.desde.isEmpty
          ? 'Aluno(a)'
          : 'Aluno(a) desde ${perfil.desde}',
    );
  }

  Widget _buildCampo({required String valor, required String rotulo}) =>
      CampoPerfil(valor: valor, rotulo: rotulo);

  Widget _buildInformacoesSaude(PerfilAluno perfil) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Encolhe um pouco ao tocar, como no detalhe do aluno do professor.
        EscalaToque(
          ativo: true,
          builder: (context, aoPressionar) => InkWell(
            onTap: () => setState(() => _saudeAberta = !_saudeAberta),
            onHighlightChanged: aoPressionar,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Informações de saúde',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                AnimatedRotation(
                  turns: _saudeAberta ? 0.5 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: const Icon(
                    Icons.keyboard_arrow_down,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          child: _saudeAberta
              ? Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildLinhaSaude(
                        'Restrição médica',
                        perfil.restricaoMedica,
                      ),
                      const SizedBox(height: 10),
                      _buildLinhaSaude(
                        'Observações de saúde',
                        perfil.observacoesSaude,
                      ),
                    ],
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }

  /// Informado pelo aluno no primeiro acesso; se vazio, mostra "—".
  Widget _buildLinhaSaude(String rotulo, String? valor) {
    final texto = valor?.trim() ?? '';
    final informado = texto.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(rotulo, style: const TextStyle(fontSize: 11.5, color: kHint)),
        const SizedBox(height: 2),
        Text(
          informado ? texto : '—',
          style: TextStyle(
            fontSize: 13.5,
            height: 1.4,
            color: informado ? Colors.black87 : kHint,
          ),
        ),
      ],
    );
  }

  Widget _buildBotaoEditar(PerfilAluno perfil) =>
      BotaoEditarPerfil(onPressed: () => _abrirEdicao(perfil));

  Widget _buildBotaoSair() => BotaoSairPerfil(onPressed: _sair);

  Widget _buildNavInferior() {
    final itens = [
      (Icons.calendar_today, 'Agenda'),
      (Icons.fitness_center, 'Treinos'),
      (Icons.trending_up, 'Evolução'),
      (Icons.person, 'Perfil'),
    ];
    return Container(
      color: kGreen,
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: List.generate(itens.length, (index) {
            final selecionado = _navSelecionado == index;
            final item = itens[index];
            return GestureDetector(
              onTap: () => _selecionarNav(index),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    item.$1,
                    size: 22,
                    color: selecionado ? Colors.white : Colors.white54,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.$2,
                    style: TextStyle(
                      fontSize: 11,
                      color: selecionado ? Colors.white : Colors.white54,
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }
}
