// app/lib/features/agendamentos/screens/chamada_screen.dart
//
// Chamada (professor): marca Presente ou Faltou por aluno e encerra com a lista
// completa. Depois de encerrada, cada marcação pode ser corrigida.
// Alunos de `detalheAulaProvider(idAula)`.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/repositorios.dart';
import '../../../core/design_system/components/app_bar_interna.dart';
import '../../../core/design_system/components/cartao_lista.dart';
import '../../../core/design_system/components/entrada_cascata.dart';
import '../../../core/design_system/tokens/cores_provisorias.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/mensagem_erro.dart';
import '../../../core/state/estado_async.dart';
import '../../../core/utils/datas.dart';
import '../../aulas/data/aulas_professor_repository.dart';
import '../../aulas/state/aulas_providers.dart';

// Cores e fonte do frame "Chamada" (Figma 08 — Prototypes).
const _fonte = 'Barlow';
const _corFundoTela = Color(0xFFEBE9E8);
const _corTexto = Color(0xFF28312F);
const _corTextoSecundario = Color(0xFF3D4947);
const _corTextoApoio = Color(0xFF6C7977);
const _corBorda = Color(0xFFC0CBC8);
const _corDesabilitadoFundo = Color(0xFFEDF1F0);
const _corDesabilitadoTexto = Color(0xFF8A9795);

class ChamadaScreen extends ConsumerWidget {
  const ChamadaScreen({super.key, required this.idAula});

  final int idAula;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detalhe = ref.watch(detalheAulaProvider(idAula));
    final d = detalhe.valueOrNull;
    if (d != null) return _ChamadaConteudo(detalhe: d);

    return Scaffold(
      appBar: appBarInterna(context, 'Chamada'),
      body: SafeArea(
        child: EstadoAsync<AulaProfessorDetalhe>(
          valor: detalhe,
          aoTentarNovamente: () => ref.invalidate(detalheAulaProvider(idAula)),
          vazio: (_) => false,
          dados: (_) => const SizedBox.shrink(),
        ),
      ),
    );
  }
}

class _ChamadaConteudo extends ConsumerStatefulWidget {
  const _ChamadaConteudo({required this.detalhe});

  final AulaProfessorDetalhe detalhe;

  @override
  ConsumerState<_ChamadaConteudo> createState() => _ChamadaConteudoState();
}

class _ChamadaConteudoState extends ConsumerState<_ChamadaConteudo> {
  List<AlunoNaAula> get _alunos => widget.detalhe.alunos;

  /// Uma posição por aluno: true = Presente, false = Faltou, null = sem marcar.
  late final List<bool?> _marcacoes = [for (final a in _alunos) a.presenca];

  /// Chamada já encerrada (todos marcados). Marcar de novo corrige a presença.
  late bool _encerrada =
      _alunos.isNotEmpty && _marcacoes.every((m) => m != null);
  bool _enviando = false;

  int get _presentes => _marcacoes.where((m) => m == true).length;
  int get _faltas => _marcacoes.where((m) => m == false).length;
  int get _marcados => _presentes + _faltas;

  // TODO(produto): regra para aluno sem marcação; por ora só encerra com todos marcados.
  /// Lista lida inteira: bate com o total informado pelo servidor.
  bool get _listaCompleta => _alunos.length == widget.detalhe.totalAlunos;

  bool get _podeEncerrar =>
      !_encerrada &&
      !_enviando &&
      _alunos.isNotEmpty &&
      _listaCompleta &&
      _marcados == _alunos.length;

  String _plural(int n, String singular, String plural) =>
      '$n ${n == 1 ? singular : plural}';

  void _avisar(ApiException erro) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensagemDoErro(erro))));
  }

  Future<void> _marcar(int indice, bool presente) async {
    if (_enviando) return;
    if (!_encerrada) {
      // Tocar na opção já marcada desfaz a marcação (volta a não marcado).
      setState(() {
        _marcacoes[indice] = _marcacoes[indice] == presente ? null : presente;
      });
      return;
    }
    if (_marcacoes[indice] == presente) return;
    setState(() => _enviando = true);
    try {
      await Repositorios.aulasProfessor.corrigirPresenca(
        widget.detalhe.aula.idAula,
        _alunos[indice].idAgendamento,
        presente: presente,
      );
    } on ApiException catch (erro) {
      if (mounted) setState(() => _enviando = false);
      _avisar(erro);
      return;
    }
    if (mounted) {
      setState(() {
        _marcacoes[indice] = presente;
        _enviando = false;
      });
    }
  }

  Future<void> _encerrar() async {
    setState(() => _enviando = true);
    try {
      await Repositorios.aulasProfessor.encerrarChamada(
        widget.detalhe.aula.idAula,
        {
          for (var i = 0; i < _alunos.length; i++)
            _alunos[i].idAgendamento: _marcacoes[i] == true,
        },
      );
    } on ApiException catch (erro) {
      if (mounted) setState(() => _enviando = false);
      _avisar(erro);
      return;
    }
    if (mounted) {
      setState(() {
        _encerrada = true;
        _enviando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _corFundoTela,
      appBar: appBarInterna(context, 'Chamada'),
      body: SafeArea(
        child: EntradaCascata(
          chave: widget.detalhe.aula.idAula,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              Text(
                '${widget.detalhe.aula.modalidade} · ${widget.detalhe.aula.horario}',
                style: const TextStyle(
                  fontFamily: _fonte,
                  fontSize: 22,
                  height: 28 / 22,
                  fontWeight: FontWeight.w500,
                  color: _corTexto,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                Datas.porExtenso(widget.detalhe.data) ?? widget.detalhe.data,
                style: const TextStyle(
                  fontFamily: _fonte,
                  fontSize: 12,
                  height: 16 / 12,
                  color: _corTextoApoio,
                ),
              ),
              const SizedBox(height: 16),
              if (_encerrada) ...[
                _BannerEncerrada(
                  texto:
                      'Chamada encerrada · '
                      '${_plural(_presentes, 'presente', 'presentes')}, '
                      '${_plural(_faltas, 'falta', 'faltas')}',
                ),
                const SizedBox(height: 16),
              ],
              Text(
                '$_marcados de ${widget.detalhe.totalAlunos} marcados',
                style: const TextStyle(
                  fontFamily: _fonte,
                  fontSize: 14,
                  height: 20 / 14,
                  fontWeight: FontWeight.w500,
                  color: _corTextoApoio,
                ),
              ),
              const SizedBox(height: 16),
              CartaoLista(
                itens: [
                  // Alunos entram em cascata. A chave é a aula:
                  // marcar presença não repete a animação.
                  for (var i = 0; i < _alunos.length; i++)
                    ItemCascata(
                      indice: i,
                      child: _LinhaAluno(
                        nome: _alunos[i].nome,
                        marcacao: _marcacoes[i],
                        onPresente: () => _marcar(i, true),
                        onFaltou: () => _marcar(i, false),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _BotaoChamada(
        texto: _encerrada ? 'Chamada encerrada' : 'Encerrar chamada',
        onPressed: _podeEncerrar ? _encerrar : null,
      ),
    );
  }
}

class _BotaoChamada extends StatelessWidget {
  const _BotaoChamada({required this.texto, required this.onPressed});

  final String texto;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: SizedBox(
        height: 48,
        width: double.infinity,
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: corInstitucional,
            foregroundColor: Colors.white,
            disabledBackgroundColor: _corDesabilitadoFundo,
            disabledForegroundColor: _corDesabilitadoTexto,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            textStyle: const TextStyle(
              fontFamily: _fonte,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          onPressed: onPressed,
          child: Text(texto),
        ),
      ),
    );
  }
}

class _LinhaAluno extends StatelessWidget {
  const _LinhaAluno({
    required this.nome,
    required this.marcacao,
    required this.onPresente,
    required this.onFaltou,
  });

  final String nome;
  final bool? marcacao;
  final VoidCallback onPresente;
  final VoidCallback onFaltou;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Expanded(
              child: Text(
                nome,
                style: const TextStyle(
                  fontFamily: _fonte,
                  fontSize: 16,
                  height: 24 / 16,
                  color: _corTexto,
                ),
              ),
            ),
            _BotaoPresenca(
              texto: 'Presente',
              selecionado: marcacao == true,
              corSelecionado: corSucesso,
              onTap: onPresente,
            ),
            const SizedBox(width: 8),
            _BotaoPresenca(
              texto: 'Faltou',
              selecionado: marcacao == false,
              corSelecionado: corAlerta,
              onTap: onFaltou,
            ),
          ],
        ),
      ),
    );
  }
}

class _BotaoPresenca extends StatelessWidget {
  const _BotaoPresenca({
    required this.texto,
    required this.selecionado,
    required this.corSelecionado,
    required this.onTap,
  });

  final String texto;
  final bool selecionado;
  final Color corSelecionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selecionado ? corSelecionado : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(4),
        side: BorderSide(color: selecionado ? corSelecionado : _corBorda),
      ),
      child: InkWell(
        customBorder: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
        ),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Text(
            texto,
            style: TextStyle(
              fontFamily: _fonte,
              fontSize: 14,
              height: 20 / 14,
              fontWeight: FontWeight.w500,
              color: selecionado ? Colors.white : _corTextoSecundario,
            ),
          ),
        ),
      ),
    );
  }
}

class _BannerEncerrada extends StatelessWidget {
  const _BannerEncerrada({required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: corSucesso,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        children: [
          const Icon(Icons.check, size: 24, color: Colors.white),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              texto,
              style: const TextStyle(
                fontFamily: _fonte,
                fontSize: 16,
                height: 24 / 16,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
