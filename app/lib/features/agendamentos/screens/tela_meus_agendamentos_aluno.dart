import 'package:flutter/material.dart';

import '../data/agenda_repository.dart';
import '../data/agendamento.dart';
import '../widgets/icone_modalidade.dart';
import '../../treinos/screens/tela_treino_aluno.dart';
import '../../pessoas/screens/tela_perfil_aluno.dart';
import '../../avaliacoes/screens/tela_evolucao_aluno.dart';
import '../../../core/data/repositorios.dart';
import '../../../core/design_system/components/dialogo_confirmacao.dart';
import '../../../core/design_system/components/entrada_cascata.dart';
import '../../../core/design_system/components/esqueleto_cards.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/mensagem_erro.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/datas.dart';

// Cores da tela (ajuste para o tema do app, se já tiver um).
const _verde = AppColors.verde;
const _verdeClaro = AppColors.verdeClaro;
const _vermelho = AppColors.vermelho;
const _fundo = AppColors.fundo;

/// Tela "Meus agendamentos" do aluno: próximos e histórico, com opção de
/// cancelar os próximos até a antecedência mínima.
///
/// Os dados vêm de um [AgendaRepository]. Se nenhum for informado, usa o
/// definido em `core/data/repositorios.dart`.
class TelaMeusAgendamentosAluno extends StatefulWidget {
  final AgendaRepository? repository;

  /// Relógio da tela, para a janela de cancelamento. Padrão: o do aparelho.
  final DateTime Function()? agora;

  final bool mostrarNavegacaoInferior;

  const TelaMeusAgendamentosAluno({
    super.key,
    this.repository,
    this.agora,
    this.mostrarNavegacaoInferior = true,
  });

  @override
  State<TelaMeusAgendamentosAluno> createState() =>
      _TelaMeusAgendamentosAlunoState();
}

class _TelaMeusAgendamentosAlunoState extends State<TelaMeusAgendamentosAluno> {
  int _abaSelecionada = 1; // 0 = Agenda, 1 = Meus agendamentos
  int _navIndex = 0;

  late final AgendaRepository _repo;
  late Future<_Secoes> _future;

  DateTime _agora() => widget.agora?.call() ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? Repositorios.agenda;
    _future = _carregar();
  }

  Future<_Secoes> _carregar() async {
    final resultados = await Future.wait<List<Agendamento>>([
      _repo.buscarMeusAgendamentos(periodo: PeriodoAgendamento.futuro),
      _repo.buscarMeusAgendamentos(periodo: PeriodoAgendamento.passado),
    ]);
    return _Secoes(proximos: resultados[0], historico: resultados[1]);
  }

  void _recarregar() {
    setState(() {
      _future = _carregar();
    });
  }

  void _selecionarNav(int i) {
    if (i == 0) {
      // Agenda: volta para a tela anterior.
      Navigator.of(context).pop();
    } else if (i == 1) {
      // Treinos: troca esta tela pela de treinos, para que o "voltar"
      // da barra leve de volta à Agenda.
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const TelaTreinosAluno()),
      );
    } else if (i == 2) {
      // Evolução: troca esta tela pela de evolução.
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const TelaEvolucaoAluno()),
      );
    } else if (i == 3) {
      // Perfil: troca esta tela pela de perfil.
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const TelaPerfilAluno()),
      );
    } else {
      setState(() => _navIndex = i);
    }
  }

  Future<void> _cancelar(Agendamento item) async {
    final confirmou = await mostrarDialogoConfirmacao(
      context,
      titulo: 'Cancelar agendamento?',
      texto:
          'Você vai cancelar a aula das ${item.horario} com ${item.professor}.',
      acao: 'Cancelar aula',
      destrutivo: true,
    );

    if (!confirmou || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      await _repo.cancelarAgendamento(item.id);
      if (!mounted) return;
      _recarregar();
      messenger.showSnackBar(
        const SnackBar(content: Text('Agendamento cancelado.')),
      );
    } catch (erro) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            erro is ApiException
                ? mensagemDoErro(erro)
                : 'Não foi possível cancelar. Tente novamente.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _fundo,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              const Text(
                'Agenda',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _AbaChip(
                    label: 'Agenda',
                    selecionada: _abaSelecionada == 0,
                    onTap: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 8),
                  _AbaChip(
                    label: 'Meus agendamentos',
                    selecionada: _abaSelecionada == 1,
                    onTap: () => setState(() => _abaSelecionada = 1),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: _abaSelecionada == 1
                    ? _listaMeusAgendamentos()
                    : const Center(child: Text('Aulas disponíveis')),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: widget.mostrarNavegacaoInferior
          ? _BarraInferior(indexAtual: _navIndex, onTap: _selecionarNav)
          : null,
    );
  }

  Widget _listaMeusAgendamentos() {
    return FutureBuilder<_Secoes>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const EsqueletoCards(
            rotulo: 'Carregando agendamentos',
            recuoLateral: false,
          );
        }
        if (snapshot.hasError || snapshot.data == null) {
          return _buildErro();
        }
        final secoes = snapshot.data!;
        if (secoes.proximos.isEmpty && secoes.historico.isEmpty) {
          return const Center(child: Text('Você não tem agendamentos.'));
        }
        final agora = _agora();
        final blocos = <Widget>[
          const _TituloSecao('Próximos'),
          if (secoes.proximos.isEmpty)
            const _TextoVazio('Nenhum agendamento próximo.'),
          ..._cartoes(secoes.proximos, agora, futuro: true),
          const SizedBox(height: 8),
          const _TituloSecao('Histórico'),
          if (secoes.historico.isEmpty)
            const _TextoVazio('Nenhum agendamento anterior.'),
          ..._cartoes(secoes.historico, agora, futuro: false),
        ];
        // Cascata a cada carga (cancelar recarrega e passa pelo skeleton).
        return EntradaCascata(
          chave: secoes,
          child: ListView(
            padding: const EdgeInsets.only(bottom: 16),
            children: [
              for (var i = 0; i < blocos.length; i++)
                ItemCascata(indice: i, child: blocos[i]),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _cartoes(
    List<Agendamento> itens,
    DateTime agora, {
    required bool futuro,
  }) {
    return [
      for (var i = 0; i < itens.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _CardAgendamento(
            agendamento: itens[i],
            agora: agora,
            destaque: futuro && i == 0,
            cancelavel: futuro,
            onCancelar: () => _cancelar(itens[i]),
          ),
        ),
    ];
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
              'Não foi possível carregar seus agendamentos.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.black87),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: _recarregar,
              style: OutlinedButton.styleFrom(
                foregroundColor: _verde,
                side: const BorderSide(color: _verde),
              ),
              child: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Próximos e histórico, já separados pelo backend (`periodo`).
class _Secoes {
  final List<Agendamento> proximos;
  final List<Agendamento> historico;

  const _Secoes({required this.proximos, required this.historico});
}

class _TituloSecao extends StatelessWidget {
  final String texto;

  const _TituloSecao(this.texto);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 10),
      child: Text(
        texto,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _TextoVazio extends StatelessWidget {
  final String texto;

  const _TextoVazio(this.texto);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        texto,
        style: const TextStyle(fontSize: 13, color: Colors.black54),
      ),
    );
  }
}

class _AbaChip extends StatelessWidget {
  final String label;
  final bool selecionada;
  final VoidCallback onTap;

  const _AbaChip({
    required this.label,
    required this.selecionada,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selecionada ? _verde : Colors.white,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: selecionada ? Colors.white : Colors.black87,
            ),
          ),
        ),
      ),
    );
  }
}

class _CardAgendamento extends StatelessWidget {
  final Agendamento agendamento;
  final DateTime agora;
  final bool destaque;

  /// `true` nos próximos: só eles têm o botão de cancelar.
  final bool cancelavel;
  final VoidCallback onCancelar;

  const _CardAgendamento({
    required this.agendamento,
    required this.agora,
    required this.cancelavel,
    required this.onCancelar,
    this.destaque = false,
  });

  @override
  Widget build(BuildContext context) {
    final item = agendamento;
    final podeCancelar = item.podeCancelar(agora);
    final mostrarBotao = cancelavel && !item.cancelado;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: destaque ? Border.all(color: _verde, width: 1.5) : null,
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  item.horario,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _BadgeStatus(texto: item.rotuloStatus, cancelado: item.cancelado),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            Datas.porExtenso(item.dataAula) ?? item.dataAula,
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(iconeDaModalidade(item.categoria), size: 18, color: _verde),
              const SizedBox(width: 6),
              Text(
                item.rotuloCategoria,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _verdeClaro,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  item.rotuloTipo,
                  style: const TextStyle(fontSize: 11, color: Colors.black54),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            item.professor,
            style: const TextStyle(fontSize: 15),
          ),
          const SizedBox(height: 10),
          Text(
            '${item.vagasMaxima} vagas',
            style: const TextStyle(fontSize: 13, color: Colors.black87),
          ),
          if (mostrarBotao) ...[
            const SizedBox(height: 12),
            if (!podeCancelar) ...[
              const Text(
                'Cancelamento só até 2 horas antes da aula.',
                style: TextStyle(fontSize: 11.5, color: Colors.black54),
              ),
              const SizedBox(height: 8),
            ],
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: podeCancelar ? onCancelar : null,
                icon: const Icon(Icons.close, size: 18),
                label: const Text('Cancelar agendamento'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _vermelho,
                  disabledForegroundColor: Colors.black26,
                  side: BorderSide(
                    color: podeCancelar ? _vermelho : Colors.black26,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BadgeStatus extends StatelessWidget {
  final String texto;
  final bool cancelado;

  const _BadgeStatus({required this.texto, required this.cancelado});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: cancelado ? const Color(0xFFEDEDED) : _verde,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        texto,
        style: TextStyle(
          color: cancelado ? Colors.black54 : Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _BarraInferior extends StatelessWidget {
  final int indexAtual;
  final ValueChanged<int> onTap;

  const _BarraInferior({required this.indexAtual, required this.onTap});

  static const _itens = [
    (Icons.calendar_today, 'Agenda'),
    (Icons.fitness_center, 'Treinos'),
    (Icons.trending_up, 'Evolução'),
    (Icons.person, 'Perfil'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _verde,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: List.generate(_itens.length, (i) {
              final selecionado = i == indexAtual;
              final cor = selecionado ? Colors.white : Colors.white60;
              return Expanded(
                child: InkWell(
                  onTap: () => onTap(i),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(_itens[i].$1, color: cor),
                      const SizedBox(height: 4),
                      Text(
                        _itens[i].$2,
                        style: TextStyle(
                          color: cor,
                          fontSize: 11,
                          fontWeight: selecionado
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
