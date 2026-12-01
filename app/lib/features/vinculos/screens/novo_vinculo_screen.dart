// Novo vínculo: escolhe um aluno sem professor (busca no servidor) e, para o
// admin, um professor ativo. O professor vincula a si mesmo.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/dtos/vinculo_dto.dart';
import 'package:shared/erros/codigo_erro.dart';

import '../../../core/design_system/components/app_bar_interna.dart';
import '../../../core/design_system/components/botao_primario.dart';
import '../../../core/design_system/components/campo_busca.dart';
import '../../../core/design_system/components/cartao_lista.dart';
import '../../../core/design_system/components/dialogo_confirmacao.dart';
import '../../../core/design_system/components/entrada_cascata.dart';
import '../../../core/design_system/components/texto_apoio.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/mensagem_erro.dart';
import '../../../core/state/busca_com_debounce.dart';
import '../../../core/state/estado_async.dart';
import '../../aulas/data/aula_avulsa_admin_data.dart';
import '../data/vinculos_repository.dart';
import '../state/vinculos_providers.dart';
import '../widgets/estilo_vinculos.dart';

class NovoVinculoScreen extends ConsumerStatefulWidget {
  const NovoVinculoScreen({super.key, this.escolherProfessor = false});

  /// Admin escolhe o professor; o professor logado não envia.
  final bool escolherProfessor;

  @override
  ConsumerState<NovoVinculoScreen> createState() => _NovoVinculoScreenState();
}

class _NovoVinculoScreenState extends ConsumerState<NovoVinculoScreen> {
  final _buscaController = BuscaComDebounce();
  String _termo = '';
  AlunoDisponivelDto? _aluno;
  ProfessorAulaAvulsaOpcao? _professor;
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    _buscaController.termo.addListener(_aoBuscar);
  }

  void _aoBuscar() => setState(() => _termo = _buscaController.termo.value);

  @override
  void dispose() {
    _buscaController.termo.removeListener(_aoBuscar);
    _buscaController.dispose();
    super.dispose();
  }

  bool get _podeVincular =>
      !_salvando &&
      _aluno != null &&
      (!widget.escolherProfessor || _professor != null);

  @override
  Widget build(BuildContext context) {
    final disponiveis = ref.watch(alunosDisponiveisProvider(_termo));

    return Scaffold(
      appBar: appBarInterna(
        context,
        widget.escolherProfessor ? 'Novo vínculo' : 'Vincular aluno',
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            const TextoApoio('Alunos ativos sem professor vinculado'),
            const SizedBox(height: 12),
            CampoBusca(controller: _buscaController, hint: 'Buscar aluno'),
            const SizedBox(height: 12),
            SizedBox(
              height: 280,
              child: EstadoAsync<PaginaVinculos<AlunoDisponivelDto>>(
                valor: disponiveis,
                aoTentarNovamente: () =>
                    ref.invalidate(alunosDisponiveisProvider(_termo)),
                vazio: (p) => p.itens.isEmpty,
                textoVazio: _termo.isEmpty
                    ? 'Nenhum aluno sem professor vinculado.'
                    : 'Nenhum aluno encontrado.',
                dados: _listaAlunos,
              ),
            ),
            if (widget.escolherProfessor) ...[
              const SizedBox(height: 24),
              const Text(
                'Professor',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: corMarcaVinculos,
                ),
              ),
              const SizedBox(height: 10),
              _listaProfessores(),
            ],
          ],
        ),
      ),
      bottomNavigationBar: BarraAcaoInferior(
        texto: 'Vincular',
        onPressed: _podeVincular ? _vincular : null,
      ),
    );
  }

  Widget _listaAlunos(PaginaVinculos<AlunoDisponivelDto> pagina) {
    final itens = pagina.itens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          // Cascata ao abrir e a cada busca; escolher um
          // aluno não repete a animação.
          child: EntradaCascata(
            chave: _termo,
            child: CartaoListaVirtualizado(
              quantidade: itens.length,
              construirItem: (context, i) => ItemCascata(
                indice: i,
                child: LinhaSelecaoVinculo(
                  titulo: itens[i].nome,
                  selecionada: _aluno?.idAluno == itens[i].idAluno,
                  onTap: () => setState(
                    () => _aluno = _aluno?.idAluno == itens[i].idAluno
                        ? null
                        : itens[i],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (pagina.total > itens.length) ...[
          const SizedBox(height: 8),
          const TextoApoio('Digite parte do nome para ver outros alunos.'),
        ],
      ],
    );
  }

  Widget _listaProfessores() {
    final professores = ref.watch(professoresAtivosVinculoProvider);
    return SizedBox(
      height: 200,
      child: EstadoAsync<List<ProfessorAulaAvulsaOpcao>>(
        valor: professores,
        aoTentarNovamente: () =>
            ref.invalidate(professoresAtivosVinculoProvider),
        textoVazio: 'Nenhum professor ativo.',
        dados: (lista) => CartaoListaVirtualizado(
          quantidade: lista.length,
          construirItem: (context, i) => LinhaSelecaoVinculo(
            titulo: lista[i].nome,
            selecionada: _professor?.id == lista[i].id,
            onTap: () => setState(
              () =>
                  _professor = _professor?.id == lista[i].id ? null : lista[i],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _vincular() async {
    final aluno = _aluno;
    final professor = _professor;
    if (aluno == null) return;
    final confirmou = await mostrarDialogoConfirmacao(
      context,
      titulo: widget.escolherProfessor ? 'Criar o vínculo?' : 'Vincular aluno?',
      texto: widget.escolherProfessor
          ? '${aluno.nome} passa a ter ${professor?.nome} como professor.'
          : 'Você passa a acompanhar ${aluno.nome}.',
      acao: 'Vincular',
    );
    if (!confirmou || !mounted) return;

    setState(() => _salvando = true);
    try {
      await ref
          .read(vinculosRepositoryProvider)
          .criar(
            idAluno: aluno.idAluno,
            idProfessor: widget.escolherProfessor ? professor?.id : null,
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _salvando = false;
        // Aluno já vinculado ou inativo sai da lista.
        if (e.codigoErro == CodigoErro.vinculoJaAtivo ||
            e.codigoErro == CodigoErro.registroNaoEncontrado) {
          _aluno = null;
          ref.invalidate(alunosDisponiveisProvider);
        }
        if (e.codigoErro == CodigoErro.professorNaoEncontrado) {
          _professor = null;
          ref.invalidate(professoresAtivosVinculoProvider);
        }
      });
      _avisar(mensagemDoErroVinculo(e));
    } catch (_) {
      if (!mounted) return;
      setState(() => _salvando = false);
      _avisar(mensagemErroGeral);
    }
  }

  void _avisar(String texto) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }
}
