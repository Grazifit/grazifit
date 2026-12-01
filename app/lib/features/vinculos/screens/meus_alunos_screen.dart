// app/lib/features/vinculos/screens/meus_alunos_screen.dart
//
// Meus alunos (professor): alunos com vínculo ativo, busca no servidor e
// "Vincular aluno". Dados de `meusAlunosProvider` (state/).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/dtos/vinculo_dto.dart';

import '../../../core/design_system/components/barra_navegacao.dart';
import '../../../core/design_system/components/botao_primario.dart';
import '../../../core/design_system/components/campo_busca.dart';
import '../../../core/design_system/components/cartao_lista.dart';
import '../../../core/design_system/components/chip_filtro.dart';
import '../../../core/design_system/components/entrada_cascata.dart';
import '../../../core/design_system/components/linha_marca_cabecalho.dart';
import '../../../core/design_system/components/texto_apoio.dart';
import '../../../core/state/busca_com_debounce.dart';
import '../../../core/state/estado_async.dart';
import '../../../core/utils/datas.dart';
import '../state/vinculos_providers.dart';
import '../widgets/esqueleto_meus_alunos.dart';
import 'aluno_detalhe_screen.dart';
import 'alunos_inativos_screen.dart';
import 'novo_vinculo_screen.dart';

class MeusAlunosScreen extends ConsumerStatefulWidget {
  const MeusAlunosScreen({super.key, this.mostrarNavegacaoInferior = true});

  final bool mostrarNavegacaoInferior;

  @override
  ConsumerState<MeusAlunosScreen> createState() => _MeusAlunosScreenState();
}

class _MeusAlunosScreenState extends ConsumerState<MeusAlunosScreen> {
  final _buscaController = BuscaComDebounce();
  String _termo = '';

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

  String _subtitulo(VinculoDto v) {
    final dia = Datas.diaMesAno(v.ultimaAvaliacao);
    return dia == null
        ? 'Sem avaliação registrada'
        : 'Última avaliação em $dia';
  }

  String _contagem(int n) =>
      n == 1 ? '1 aluno com vínculo ativo' : '$n alunos com vínculo ativo';

  Future<void> _vincularAluno() async {
    final vinculou = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const NovoVinculoScreen()));
    if (vinculou != true || !mounted) return;
    ref.invalidate(meusAlunosProvider);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Aluno vinculado.')));
  }

  @override
  Widget build(BuildContext context) {
    final alunos = ref.watch(meusAlunosProvider(_termo));

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            // Símbolo da marca no centro e Sair numa linha própria; o título
            // vem embaixo, em tamanho normal.
            const LinhaMarcaCabecalho(),
            const Text(
              'Meus alunos',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            // Resumo: total da lista já carregada, sem nova chamada. No
            // carregamento, ossos com a mesma altura.
            if (_termo.isEmpty && alunos.hasValue)
              TextoApoio(_contagem(alunos.value!.length))
            else if (_termo.isEmpty && alunos.isLoading)
              const EsqueletoContagemAlunos(),
            const SizedBox(height: 20),
            CampoBusca(controller: _buscaController, hint: 'Buscar aluno'),
            const SizedBox(height: 12),
            Row(
              children: [
                const ChipFiltro(rotulo: 'Ativos'),
                const SizedBox(width: 12),
                ChipFiltro(
                  rotulo: 'Inativos',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AlunosInativosScreen(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 320,
              child: EstadoAsync<List<VinculoDto>>(
                valor: alunos,
                aoTentarNovamente: () =>
                    ref.invalidate(meusAlunosProvider(_termo)),
                textoVazio: _termo.isEmpty
                    ? 'Você ainda não tem alunos vinculados.'
                    : 'Nenhum aluno encontrado',
                // Mesmo componente da lista, com dados fictícios.
                esqueleto: const EsqueletoListaMeusAlunos(),
                // Cascata ao abrir e a cada busca nova.
                dados: (lista) => EntradaCascata(
                  chave: _termo,
                  child: CartaoListaVirtualizado(
                    quantidade: lista.length,
                    construirItem: (context, index) {
                      final v = lista[index];
                      return ItemCascata(
                        indice: index,
                        child: ItemLista(
                          titulo: v.alunoNome,
                          subtitulo: _subtitulo(v),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  AlunoDetalheScreen(idAluno: v.idAluno),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            BotaoPrimario(texto: 'Vincular aluno', onPressed: _vincularAluno),
          ],
        ),
      ),
      bottomNavigationBar: widget.mostrarNavegacaoInferior
          ? const BarraNavegacao(indiceAtual: 1)
          : null,
    );
  }
}
