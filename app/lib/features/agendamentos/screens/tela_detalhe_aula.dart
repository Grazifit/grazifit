import 'package:flutter/material.dart';
import '../data/agenda_repository.dart';
import '../data/agendamento.dart' show antecedenciaCancelamento;
import '../data/aula.dart';
import '../widgets/icone_modalidade.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/mensagem_erro.dart';
import '../../../core/utils/datas.dart';

/// Tela de detalhe da aula: resumo da aula, ocupação das vagas
/// e botão para agendar.
///
/// Recebe a [Aula] já carregada e o [AgendaRepository] usado para agendar
/// (o mesmo da tela de agenda). Ao agendar, a tela mostra "Já agendada" e,
/// ao voltar, devolve `true` para a agenda recarregar.
class TelaDetalheAula extends StatefulWidget {
  final Aula aula;
  final AgendaRepository repository;

  const TelaDetalheAula({
    super.key,
    required this.aula,
    required this.repository,
  });

  @override
  State<TelaDetalheAula> createState() => _TelaDetalheAulaState();
}

class _TelaDetalheAulaState extends State<TelaDetalheAula> {
  static const Color kGreen = Color(0xFF1B5E3C);
  static const Color kBackground = Color(0xFFF3F4F6);

  bool _confirmando = false;
  bool _agendou = false;

  Aula get _aula => widget.aula;

  bool get _disponivel =>
      !_agendou && _aula.status == StatusAula.disponivel;

  /// Texto que explica por que o agendamento não está disponível.
  String? get _motivoIndisponivel {
    if (_agendou) return null;
    return switch (_aula.status) {
      StatusAula.lotada => 'Não há vagas livres nesta aula.',
      StatusAula.cancelada => 'Esta aula foi cancelada.',
      StatusAula.disponivel => null,
    };
  }

  void _voltar() => Navigator.of(context).pop(_agendou);

  Future<void> _confirmar() async {
    setState(() => _confirmando = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await widget.repository.agendarAula(_aula.id);
      if (!mounted) return;
      setState(() {
        _confirmando = false;
        _agendou = true;
      });
      messenger.showSnackBar(
        SnackBar(
          backgroundColor: kGreen,
          content: Text(
            'Aula de ${_aula.rotuloCategoria} às ${_aula.horarioInicio} confirmada!',
          ),
        ),
      );
    } catch (erro) {
      if (!mounted) return;
      setState(() => _confirmando = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            erro is ApiException ? mensagemDoErro(erro) : mensagemErroGeral,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _voltar();
      },
      child: Scaffold(
        backgroundColor: kBackground,
        body: SafeArea(
          child: Column(
            children: [
              _buildCabecalho(),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildCardResumo(),
                      const SizedBox(height: 20),
                      const Text(
                        'Vagas',
                        style: TextStyle(fontSize: 13, color: Colors.black54),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_aula.vagasOcupadas} ocupadas de ${_aula.vagasTotais}',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildGradeVagas(),
                      const SizedBox(height: 12),
                      _buildLegenda(),
                    ],
                  ),
                ),
              ),
              _buildRodape(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCabecalho() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 4),
      child: Row(
        children: [
          IconButton(
            onPressed: _voltar,
            icon: const Icon(Icons.chevron_left, size: 30, color: kGreen),
            tooltip: 'Voltar',
          ),
          const Text(
            'Detalhe da aula',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardResumo() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${_aula.horarioInicio} – ${_aula.horarioFim}',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(iconeDaModalidade(_aula.categoria), size: 15, color: Colors.black54),
              const SizedBox(width: 6),
              Text(
                _aula.rotuloCategoria,
                style: const TextStyle(fontSize: 13.5, color: Colors.black87),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDEDED),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  _aula.rotuloTipo,
                  style: const TextStyle(fontSize: 11.5, color: Colors.black54),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_aula.professor?.isNotEmpty ?? false) ...[
            Text(
              _aula.professor!,
              style: const TextStyle(fontSize: 14, color: Colors.black87),
            ),
            const SizedBox(height: 10),
          ],
          Text(
            Datas.porExtenso(_aula.data) ?? _aula.data,
            style: const TextStyle(fontSize: 14, color: Colors.black87),
          ),
          const SizedBox(height: 8),
          Text(
            '${_aula.vagasOcupadas} de ${_aula.vagasTotais} vagas',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  /// Grade com uma célula por vaga: ocupadas em cinza, livres em destaque.
  Widget _buildGradeVagas() {
    return GridView.count(
      crossAxisCount: 4,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      children: List.generate(_aula.vagasTotais, (index) {
        final ocupada = index < _aula.vagasOcupadas;
        return Container(
          decoration: BoxDecoration(
            color: ocupada ? const Color(0xFFE5E7EB) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: ocupada ? Colors.transparent : kGreen,
              width: 1.5,
            ),
          ),
          alignment: Alignment.center,
          child: ocupada
              ? const Icon(Icons.person, size: 22, color: Colors.black38)
              : Text(
                  '${index + 1}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: kGreen,
                  ),
                ),
        );
      }),
    );
  }

  Widget _buildLegenda() {
    Widget item(Color fundo, Color borda, String texto) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: fundo,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: borda, width: 1.5),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            texto,
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
        ],
      );
    }

    return Row(
      children: [
        item(Colors.white, kGreen, 'Livre'),
        const SizedBox(width: 16),
        item(const Color(0xFFE5E7EB), Colors.transparent, 'Ocupada'),
      ],
    );
  }

  Widget _buildRodape() {
    final horas = antecedenciaCancelamento.inHours;
    final motivo = _motivoIndisponivel;
    final rotuloBotao = _agendou
        ? 'Já agendada'
        : switch (_aula.status) {
            StatusAula.lotada => 'Aula lotada',
            StatusAula.cancelada => 'Aula cancelada',
            StatusAula.disponivel => 'Agendar',
          };
    return Container(
      color: kBackground,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: (!_disponivel || _confirmando) ? null : _confirmar,
              style: ElevatedButton.styleFrom(
                backgroundColor: kGreen,
                foregroundColor: Colors.white,
                disabledBackgroundColor: Colors.black12,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _confirmando
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      rotuloBotao,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 8),
          if (motivo != null) ...[
            Text(
              motivo,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12.5, color: Colors.black54),
            ),
            const SizedBox(height: 4),
          ],
          Text(
            'Cancelamento permitido até $horas ${horas == 1 ? 'hora' : 'horas'} antes da aula',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11.5, color: Colors.black45),
          ),
        ],
      ),
    );
  }
}
