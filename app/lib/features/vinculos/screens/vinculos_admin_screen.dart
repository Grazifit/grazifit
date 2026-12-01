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
import '../../../core/design_system/components/esqueleto_cards.dart';
import '../../../core/design_system/components/texto_apoio.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/mensagem_erro.dart';
import '../../../core/state/busca_com_debounce.dart';
import '../../../core/utils/datas.dart';
import '../../pessoas/data/usuarios_admin_data.dart';
import '../../pessoas/screens/tela_usuarios_admin.dart';
import '../data/vinculos_repository.dart';
import '../state/vinculos_providers.dart';
import '../widgets/estilo_vinculos.dart';
import 'novo_vinculo_screen.dart';

/// Lista administrativa de vínculos professor-aluno: filtro e busca no
/// servidor, paginação, novo vínculo e encerramento com confirmação.
class VinculosAdminScreen extends ConsumerStatefulWidget {
  const VinculosAdminScreen({super.key});

  @override
  ConsumerState<VinculosAdminScreen> createState() =>
      _VinculosAdminScreenState();
}

class _VinculosAdminScreenState extends ConsumerState<VinculosAdminScreen> {
  final _buscaController = BuscaComDebounce();
  StatusVinculo _filtro = StatusVinculo.ativo;
  String _termo = '';
  int _pagina = 1;

  @override
  void initState() {
    super.initState();
    _buscaController.termo.addListener(_aoBuscar);
  }

  void _aoBuscar() => setState(() {
    _termo = _buscaController.termo.value;
    _pagina = 1;
  });

  @override
  void dispose() {
    _buscaController.termo.removeListener(_aoBuscar);
    _buscaController.dispose();
    super.dispose();
  }

  ConsultaVinculosAdmin get _consulta =>
      (status: _filtro, busca: _termo, pagina: _pagina);

  @override
  Widget build(BuildContext context) {
    final valor = ref.watch(vinculosAdminProvider(_consulta));

    return Scaffold(
      appBar: appBarInterna(context, 'Vínculos'),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CampoBusca(
                    controller: _buscaController,
                    hint: 'Buscar aluno ou professor',
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _FiltroChip(
                        texto: 'Ativos',
                        selecionado: _filtro == StatusVinculo.ativo,
                        onTap: () => _selecionar(StatusVinculo.ativo),
                      ),
                      const SizedBox(width: 8),
                      _FiltroChip(
                        texto: 'Encerrados',
                        selecionado: _filtro == StatusVinculo.encerrado,
                        onTap: () => _selecionar(StatusVinculo.encerrado),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Expanded(child: _conteudo(valor)),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: TextoApoio(
                'Cada aluno pode ter no máximo um professor ativo.',
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BarraAcaoInferior(
        texto: 'Novo vínculo',
        onPressed: _abrirNovoVinculo,
      ),
    );
  }

  Widget _conteudo(AsyncValue<PaginaVinculos<VinculoDto>> valor) {
    if (valor.isLoading) {
      return const EsqueletoCards(rotulo: 'Carregando vínculos');
    }
    if (valor.hasError) {
      final erro = valor.error;
      final semRede = erro is ApiException && erro.semResposta;
      return semRede
          ? _estadoComAcao(
              Icons.cloud_off,
              'Sem conexão. Confira sua internet e tente novamente.',
            )
          : _estadoComAcao(
              Icons.error_outline,
              'Não foi possível carregar os vínculos.',
            );
    }
    final pagina = valor.requireValue;
    if (pagina.itens.isEmpty) {
      final mensagem = _termo.isNotEmpty
          ? 'Nenhum vínculo encontrado.'
          : _filtro == StatusVinculo.ativo
          ? 'Nenhum vínculo ativo.'
          : 'Nenhum vínculo encerrado.';
      return _EstadoListaVinculos(mensagem: mensagem);
    }
    final totalPaginas = (pagina.total / tamanhoPaginaUsuariosAdmin).ceil();

    // Filtro, busca e página passam pelo carregando; a chave cobre o resto.
    return EntradaCascata(
      chave: pagina,
      child: ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: [
        CartaoLista(
          itens: [
            for (final (i, v) in pagina.itens.indexed)
              ItemCascata(
                indice: i,
                child: ItemLista(
                  titulo: v.alunoNome,
                  subtitulo: _subtitulo(v),
                  trailing: v.status
                      ? TextButton(
                          onPressed: () => _encerrar(v, pagina.itens.length),
                          style: estiloBotaoTextoVinculos,
                          child: const Text('Encerrar'),
                        )
                      : null,
                ),
              ),
          ],
        ),
        if (totalPaginas > 1) ...[
          const SizedBox(height: 12),
          PaginacaoUsuariosAdmin(
            pagina: _pagina,
            totalPaginas: totalPaginas,
            onMudarPagina: (nova) => setState(() => _pagina = nova),
          ),
        ],
        const SizedBox(height: 12),
      ],
      ),
    );
  }

  String _subtitulo(VinculoDto v) {
    if (v.status) {
      final desde = Datas.diaMesAno(v.dataInicio);
      return desde == null
          ? v.professorNome
          : '${v.professorNome} · desde $desde';
    }
    final fim = Datas.diaMesAno(v.dataFim);
    return fim == null
        ? v.professorNome
        : '${v.professorNome} · encerrado em $fim';
  }

  Widget _estadoComAcao(IconData icone, String mensagem) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icone, size: 36, color: corMarcaVinculos),
            const SizedBox(height: 12),
            Text(mensagem, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => ref.invalidate(vinculosAdminProvider),
              style: estiloBotaoTextoVinculos,
              child: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _encerrar(VinculoDto vinculo, int itensNaPagina) async {
    final confirmou = await mostrarDialogoConfirmacao(
      context,
      titulo: 'Encerrar o vínculo?',
      texto:
          '${vinculo.alunoNome} deixa de ter ${vinculo.professorNome} '
          'como professor a partir de hoje.',
      acao: 'Encerrar',
      destrutivo: true,
    );
    if (!confirmou || !mounted) return;

    try {
      await ref.read(vinculosRepositoryProvider).encerrar(vinculo.idVinculo);
      if (!mounted) return;
      // O último item da página saiu: volta uma página.
      if (itensNaPagina == 1 && _pagina > 1) setState(() => _pagina--);
      ref.invalidate(vinculosAdminProvider);
      _avisar('Vínculo encerrado.');
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.codigoErro == CodigoErro.registroEmUso ||
          e.codigoErro == CodigoErro.registroNaoEncontrado) {
        ref.invalidate(vinculosAdminProvider);
      }
      _avisar(mensagemDoErroVinculo(e));
    } catch (_) {
      if (mounted) _avisar(mensagemErroGeral);
    }
  }

  Future<void> _abrirNovoVinculo() async {
    final criou = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => const NovoVinculoScreen(escolherProfessor: true),
      ),
    );
    if (criou != true || !mounted) return;
    ref.invalidate(vinculosAdminProvider);
    _avisar('Vínculo criado.');
  }

  void _avisar(String texto) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }

  void _selecionar(StatusVinculo filtro) {
    if (_filtro == filtro) return;
    setState(() {
      _filtro = filtro;
      _pagina = 1;
    });
  }
}

class _FiltroChip extends StatelessWidget {
  const _FiltroChip({
    required this.texto,
    required this.selecionado,
    required this.onTap,
  });

  final String texto;
  final bool selecionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selecionado,
      child: Material(
        color: selecionado ? corMarcaVinculos : const Color(0xFFEFF3F2),
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: onTap,
          overlayColor: overlayMarcaVinculos,
          splashColor: splashMarcaVinculos,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Text(
              texto,
              style: TextStyle(
                color: selecionado ? Colors.white : const Color(0xFF33413F),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EstadoListaVinculos extends StatelessWidget {
  const _EstadoListaVinculos({required this.mensagem});

  final String mensagem;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          mensagem,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Color(0xFF78827F), fontSize: 14),
        ),
      ),
    );
  }
}
