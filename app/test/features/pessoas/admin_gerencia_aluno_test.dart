import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grazifit_app/core/design_system/components/dialogo_confirmacao.dart';
import 'package:grazifit_app/core/network/api_exception.dart';
import 'package:grazifit_app/core/network/mensagem_erro.dart';
import 'package:grazifit_app/features/inicio/screens/paginas_admin.dart';
import 'package:grazifit_app/features/pessoas/data/aluno_cadastro.dart';
import 'package:grazifit_app/features/pessoas/data/aluno_repository.dart';
import 'package:grazifit_app/features/pessoas/data/usuarios_admin_data.dart';
import 'package:grazifit_app/features/pessoas/screens/criar_cadastro_aluno.dart';
import 'package:grazifit_app/features/pessoas/screens/tela_usuarios_admin.dart';
import 'package:shared/dtos/aluno_criacao_dto.dart';

const _endereco = {
  'rua': 'Rua das Flores',
  'numero': '100',
  'bairro': 'Centro',
  'cidade': 'Cascavel',
  'uf': 'PR',
  'cep': '85800000',
  'pais': 'Brasil',
};

const _ana = AlunoCadastro(
  id: 7,
  nome: 'Ana Souza',
  email: 'ana@exemplo.com',
  telefone: '45999990000',
  ativo: true,
  cpf: '52998224725',
  dataNascimento: '1995-03-20',
  endereco: _endereco,
);

/// Guarda o aluno em memória e registra cada chamada do admin.
class _AlunoFalso implements AlunoRepository {
  _AlunoFalso({
    this.erroBuscar,
    this.erroAtualizar,
    this.erroStatus,
    this.erroExcluir,
    this.erroSenha,
    this.ativo = true,
  });

  ApiException? erroBuscar;
  final ApiException? erroAtualizar;
  final ApiException? erroStatus;
  final ApiException? erroExcluir;
  final ApiException? erroSenha;

  bool ativo;
  bool excluido = false;
  int buscas = 0;
  final atualizacoes = <Map<String, Object?>>[];

  /// Pedido de remocao do endereco que chegou ao `atualizar`.
  bool? removerEnderecoRecebido;
  final status = <bool>[];
  final exclusoes = <int>[];
  final senhas = <String>[];

  /// Lista como a aba Usuários a recebe, já filtrada pela situação.
  UsuariosAdminData listaPara({required bool ativos}) => UsuariosAdminData(
        alunos: [
          if (!excluido && ativo == ativos)
            UsuarioAdminData(id: 7, nome: 'Ana Souza', ativo: ativo),
        ],
        professores: const [],
      );

  @override
  Future<int> criar(AlunoCriacaoDto aluno) async => 99;

  @override
  Future<AlunoCadastro> buscar(int idAluno) async {
    buscas++;
    final erro = erroBuscar;
    if (erro != null) throw erro;
    return AlunoCadastro(
      id: idAluno,
      nome: _ana.nome,
      email: _ana.email,
      telefone: _ana.telefone,
      ativo: ativo,
      cpf: _ana.cpf,
      dataNascimento: _ana.dataNascimento,
      endereco: _ana.endereco,
    );
  }

  @override
  Future<void> atualizar(
    int idAluno, {
    required String nome,
    required String cpf,
    required String email,
    required String telefone,
    required String dataNascimento,
    Map<String, dynamic>? endereco,
    bool removerEndereco = false,
  }) async {
    atualizacoes.add({
      'id': idAluno,
      'nome': nome,
      'cpf': cpf,
      'email': email,
      'telefone': telefone,
      'data_nascimento': dataNascimento,
      'endereco': endereco,
    });
    removerEnderecoRecebido = removerEndereco;
    if (erroAtualizar != null) throw erroAtualizar!;
  }

  @override
  Future<void> alterarStatus(int idAluno, {required bool ativo}) async {
    status.add(ativo);
    if (erroStatus != null) throw erroStatus!;
    this.ativo = ativo;
  }

  @override
  Future<void> excluir(int idAluno) async {
    exclusoes.add(idAluno);
    if (erroExcluir != null) throw erroExcluir!;
    excluido = true;
  }

  @override
  Future<void> redefinirSenha(int idAluno, String senha) async {
    senhas.add(senha);
    if (erroSenha != null) throw erroSenha!;
  }
}

void _telaAlta(WidgetTester tester) {
  tester.view.physicalSize = const Size(430, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Campo de texto logo abaixo do rótulo [rotulo].
Finder _campo(String rotulo) => find.descendant(
  of: find.ancestor(of: find.text(rotulo), matching: find.byType(Column)).first,
  matching: find.byType(TextFormField),
);

String _texto(WidgetTester tester, String rotulo) =>
    tester.widget<TextFormField>(_campo(rotulo)).controller!.text;

Future<void> _abrirEdicao(WidgetTester tester, _AlunoFalso repositorio) async {
  _telaAlta(tester);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [alunoRepositoryProvider.overrideWithValue(repositorio)],
      child: const MaterialApp(home: CriarCadastroAlunoScreen(idAluno: 7)),
    ),
  );
  await tester.pumpAndSettle();
}

/// Página real da aba Usuários, com a lista lida do [repositorio].
Future<void> _abrirPagina(WidgetTester tester, _AlunoFalso repositorio) async {
  _telaAlta(tester);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        usuariosAdminProvider.overrideWith((ref) async {
          final ativos = ref.watch(filtroUsuariosAdminProvider) ==
              FiltroUsuariosAdmin.ativos;
          return repositorio.listaPara(ativos: ativos);
        }),
        alunoRepositoryProvider.overrideWithValue(repositorio),
      ],
      child: const MaterialApp(home: PaginaUsuariosAdmin()),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _salvar(WidgetTester tester) async {
  await tester.tap(find.text('Salvar cadastro'));
  await tester.pumpAndSettle();
}

Finder _acaoDoDialogo(String acao) => find.descendant(
  of: find.byKey(chaveDialogoConfirmacao),
  matching: find.text(acao),
);

Future<void> _voltar(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.arrow_back));
  await tester.pumpAndSettle();
}

Future<void> _abrirDialogoSenha(WidgetTester tester) async {
  await tester.tap(
    find.descendant(
      of: find.ancestor(
        of: find.text('Redefinir senha'),
        matching: find.byType(Row),
      ),
      matching: find.text('Abrir'),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _digitarSenhas(
  WidgetTester tester,
  String nova,
  String confirmacao,
) async {
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Nova senha'),
    nova,
  );
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Confirmar senha'),
    confirmacao,
  );
  await tester.tap(find.widgetWithText(FilledButton, 'Redefinir'));
  await tester.pumpAndSettle();
}

void main() {
  group('lista abre o aluno pelo id', () {
    testWidgets('toque no aluno com id chama onAbrirAluno', (tester) async {
      _telaAlta(tester);
      final abertos = <int>[];
      await tester.pumpWidget(
        MaterialApp(
          home: TelaUsuariosAdmin(
            dados: const UsuariosAdminData(
              alunos: [UsuarioAdminData(id: 7, nome: 'Ana Souza', ativo: true)],
              professores: [],
            ),
            estado: EstadoUsuariosAdmin.dados,
            onAbrirAluno: abertos.add,
          ),
        ),
      );

      await tester.tap(find.text('Ana Souza'));
      await tester.pumpAndSettle();

      expect(abertos, [7]);
    });

    testWidgets('aluno sem id continua abrindo o resumo', (tester) async {
      _telaAlta(tester);
      final abertos = <int>[];
      await tester.pumpWidget(
        MaterialApp(
          home: TelaUsuariosAdmin(
            dados: const UsuariosAdminData(
              alunos: [UsuarioAdminData(nome: 'Ana Souza', ativo: true)],
              professores: [],
            ),
            estado: EstadoUsuariosAdmin.dados,
            onAbrirAluno: abertos.add,
          ),
        ),
      );

      await tester.tap(find.text('Ana Souza'));
      await tester.pumpAndSettle();

      expect(abertos, isEmpty);
      expect(find.text('Situação'), findsOneWidget);
    });

    testWidgets('página abre o formulário em modo edição com o id', (
      tester,
    ) async {
      final repositorio = _AlunoFalso();
      await _abrirPagina(tester, repositorio);

      await tester.tap(find.text('Ana Souza'));
      await tester.pumpAndSettle();

      final tela = tester.widget<CriarCadastroAlunoScreen>(
        find.byType(CriarCadastroAlunoScreen),
      );
      expect(tela.criacao, isFalse);
      expect(tela.idAluno, 7);
      expect(repositorio.buscas, 1);
    });
  });

  group('formulário de edição preenchido pelo GET', () {
    testWidgets('mostra nome, CPF, e-mail, telefone, nascimento e endereço', (
      tester,
    ) async {
      await _abrirEdicao(tester, _AlunoFalso());

      expect(_texto(tester, 'Nome completo'), 'Ana Souza');
      expect(_texto(tester, 'CPF'), '529.982.247-25');
      expect(_texto(tester, 'E-mail'), 'ana@exemplo.com');
      expect(_texto(tester, 'Telefone'), '(45) 99999-0000');
      expect(_texto(tester, 'Nascimento'), '20/03/1995');
      expect(_texto(tester, 'CEP'), '85800-000');
      expect(_texto(tester, 'Rua'), 'Rua das Flores');
      expect(_texto(tester, 'Número'), '100');
      expect(_texto(tester, 'Bairro'), 'Centro');
      expect(_texto(tester, 'Cidade'), 'Cascavel');
      expect(_texto(tester, 'UF'), 'PR');
    });

    testWidgets('não mostra saúde nem o campo Senha', (tester) async {
      await _abrirEdicao(tester, _AlunoFalso());

      expect(find.textContaining('Restrição'), findsNothing);
      expect(find.textContaining('saúde'), findsNothing);
      expect(find.text('Senha'), findsNothing);
      expect(find.text('Digite uma senha'), findsNothing);
    });

    testWidgets('falha ao carregar mostra o texto do código e tenta de novo', (
      tester,
    ) async {
      const erro = ApiException(
        statusCode: 404,
        codigo: 'REGISTRO_NAO_ENCONTRADO',
        mensagem: 'aluno 7 nao existe',
      );
      final repositorio = _AlunoFalso(erroBuscar: erro);
      await _abrirEdicao(tester, repositorio);

      expect(find.text(mensagemDoErro(erro)), findsOneWidget);
      expect(find.text('aluno 7 nao existe'), findsNothing);
      expect(
        tester
            .widget<ElevatedButton>(
              find.widgetWithText(ElevatedButton, 'Salvar cadastro'),
            )
            .onPressed,
        isNull,
      );

      repositorio.erroBuscar = null;
      await tester.tap(find.text('Tentar novamente'));
      await tester.pumpAndSettle();

      expect(repositorio.buscas, 2);
      expect(_texto(tester, 'Nome completo'), 'Ana Souza');
    });
  });

  group('salvar na edição envia PATCH sem senha', () {
    testWidgets('CPF alterado vai no corpo, com os demais campos', (
      tester,
    ) async {
      final repositorio = _AlunoFalso();
      await _abrirEdicao(tester, repositorio);

      await tester.enterText(_campo('CPF'), '11144477735');
      await tester.enterText(_campo('Nome completo'), 'Ana Souza Lima');
      await tester.enterText(_campo('Nascimento'), '21041996');
      await _salvar(tester);

      expect(repositorio.atualizacoes.single, {
        'id': 7,
        'nome': 'Ana Souza Lima',
        'cpf': '11144477735',
        'email': 'ana@exemplo.com',
        'telefone': '(45) 99999-0000',
        'data_nascimento': '1996-04-21',
        'endereco': _endereco,
      });
      expect(repositorio.atualizacoes.single.containsKey('senha'), isFalse);
      expect(find.text('Cadastro salvo.'), findsOneWidget);
    });

    testWidgets('e-mail, telefone e endereço alterados vão no corpo', (
      tester,
    ) async {
      final repositorio = _AlunoFalso();
      await _abrirEdicao(tester, repositorio);

      await tester.enterText(_campo('E-mail'), 'ana.nova@exemplo.com');
      await tester.enterText(_campo('Telefone'), '4533334444');
      await tester.enterText(_campo('Rua'), 'Rua Nova');
      await tester.enterText(_campo('Complemento'), 'Ap 2');
      await _salvar(tester);

      final corpo = repositorio.atualizacoes.single;
      expect(corpo['email'], 'ana.nova@exemplo.com');
      expect(corpo['telefone'], '(45) 3333-4444');
      expect(corpo['endereco'], {
        ..._endereco,
        'rua': 'Rua Nova',
        'complemento': 'Ap 2',
      });
    });

    testWidgets('endereço apagado por completo vai como remoção', (
      tester,
    ) async {
      final repositorio = _AlunoFalso();
      await _abrirEdicao(tester, repositorio);

      for (final rotulo in const [
        'CEP',
        'Rua',
        'Número',
        'Bairro',
        'Cidade',
        'UF',
      ]) {
        await tester.enterText(_campo(rotulo), '');
      }
      await _salvar(tester);

      final corpo = repositorio.atualizacoes.single;
      expect(corpo['endereco'], isNull);
      expect(repositorio.removerEnderecoRecebido, isTrue);
    });

    testWidgets('campo inválido bloqueia o envio', (tester) async {
      final repositorio = _AlunoFalso();
      await _abrirEdicao(tester, repositorio);

      await tester.enterText(_campo('CPF'), '123');
      await _salvar(tester);

      expect(find.text('CPF deve ter 11 dígitos'), findsOneWidget);
      expect(repositorio.atualizacoes, isEmpty);
    });

    for (final erro in const [
      ApiException(statusCode: 400, codigo: 'CPF_INVALIDO', mensagem: 'cpf x'),
      ApiException(statusCode: 409, codigo: 'CPF_EM_USO', mensagem: 'uq_aluno'),
      ApiException(statusCode: 409, codigo: 'EMAIL_EM_USO', mensagem: 'uq_e'),
      ApiException(
        statusCode: 400,
        codigo: 'DATA_NASCIMENTO_INVALIDA',
        mensagem: 'data futura',
      ),
    ]) {
      testWidgets('${erro.codigo} mostra o texto do código', (tester) async {
        final repositorio = _AlunoFalso(erroAtualizar: erro);
        await _abrirEdicao(tester, repositorio);

        await _salvar(tester);

        expect(repositorio.atualizacoes, hasLength(1));
        expect(find.text(mensagemDoErro(erro)), findsOneWidget);
        expect(find.text(erro.mensagem!), findsNothing);
        expect(find.byType(CriarCadastroAlunoScreen), findsOneWidget);
      });
    }
  });

  group('atalhos do topo', () {
    testWidgets('edição mostra Redefinir senha, Inativar e Excluir', (
      tester,
    ) async {
      await _abrirEdicao(tester, _AlunoFalso());

      expect(find.text('Redefinir senha'), findsOneWidget);
      expect(find.text('Inativar'), findsOneWidget);
      expect(find.text('Excluir'), findsOneWidget);
      // Atalhos acima dos campos.
      expect(
        tester.getTopLeft(find.text('Redefinir senha')).dy,
        lessThan(tester.getTopLeft(find.text('Nome completo')).dy),
      );
    });

    testWidgets('aluno inativo mostra Reativar', (tester) async {
      await _abrirEdicao(tester, _AlunoFalso(ativo: false));

      expect(find.text('Reativar'), findsOneWidget);
      expect(find.text('Inativar'), findsNothing);
    });
  });

  group('redefinir senha', () {
    testWidgets('confirmação diferente bloqueia o envio', (tester) async {
      final repositorio = _AlunoFalso();
      await _abrirEdicao(tester, repositorio);
      await _abrirDialogoSenha(tester);

      await _digitarSenhas(tester, 'Novasenha1#', 'Novasenha2#');

      expect(find.text('As senhas não conferem.'), findsOneWidget);
      expect(repositorio.senhas, isEmpty);
    });

    for (final senha in ['Curta1#', 'Senhalonga12#']) {
      testWidgets('senha com ${senha.length} caracteres bloqueia o envio', (
        tester,
      ) async {
        final repositorio = _AlunoFalso();
        await _abrirEdicao(tester, repositorio);
        await _abrirDialogoSenha(tester);

        await _digitarSenhas(tester, senha, senha);

        expect(
          find.text('Senha deve ter de 8 a 12 caracteres.'),
          findsOneWidget,
        );
        expect(repositorio.senhas, isEmpty);
      });
    }

    testWidgets('senha válida e confirmada é enviada e mostra o aviso', (
      tester,
    ) async {
      final repositorio = _AlunoFalso();
      await _abrirEdicao(tester, repositorio);
      await _abrirDialogoSenha(tester);

      await _digitarSenhas(tester, 'Novasenha1#', 'Novasenha1#');

      expect(repositorio.senhas, ['Novasenha1#']);
      expect(find.text('Nova senha'), findsNothing);
      expect(find.text('Senha redefinida'), findsOneWidget);
      // A senha não aparece na tela depois do envio.
      expect(find.textContaining('Novasenha1#'), findsNothing);
    });

    testWidgets('Voltar fecha sem enviar', (tester) async {
      final repositorio = _AlunoFalso();
      await _abrirEdicao(tester, repositorio);
      await _abrirDialogoSenha(tester);

      await tester.tap(find.text('Voltar'));
      await tester.pumpAndSettle();

      expect(repositorio.senhas, isEmpty);
      expect(find.text('Nova senha'), findsNothing);
    });

    testWidgets('erro do backend mostra o texto do código', (tester) async {
      const erro = ApiException(
        statusCode: 400,
        codigo: 'CAMPO_INVALIDO',
        campo: 'senha',
      );
      final repositorio = _AlunoFalso(erroSenha: erro);
      await _abrirEdicao(tester, repositorio);
      await _abrirDialogoSenha(tester);

      await _digitarSenhas(tester, 'Novasenha1#', 'Novasenha1#');

      expect(find.text(mensagemDoErro(erro)), findsOneWidget);
      expect(find.text('Senha redefinida'), findsNothing);
    });
  });

  group('inativar e reativar', () {
    testWidgets('inativar move o aluno para Inativos ao voltar à lista', (
      tester,
    ) async {
      final repositorio = _AlunoFalso();
      await _abrirPagina(tester, repositorio);

      await tester.tap(find.text('Ana Souza'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Inativar'));
      await tester.pumpAndSettle();
      await tester.tap(_acaoDoDialogo('Inativar'));
      await tester.pumpAndSettle();

      expect(repositorio.status, [false]);
      expect(find.text('Aluno inativado.'), findsOneWidget);
      expect(find.text('Reativar'), findsOneWidget);

      await _voltar(tester);

      expect(find.text('Ana Souza'), findsNothing);
      expect(find.text('Nenhum aluno ativo.'), findsOneWidget);
      await tester.tap(find.text('Inativos'));
      await tester.pumpAndSettle();
      expect(find.text('Ana Souza'), findsOneWidget);
    });

    testWidgets('reativar devolve o aluno para Ativos', (tester) async {
      final repositorio = _AlunoFalso(ativo: false);
      await _abrirPagina(tester, repositorio);
      await tester.tap(find.text('Inativos'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ana Souza'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reativar'));
      await tester.pumpAndSettle();
      await tester.tap(_acaoDoDialogo('Reativar'));
      await tester.pumpAndSettle();
      expect(repositorio.status, [true]);

      await _voltar(tester);
      await tester.tap(find.text('Ativos'));
      await tester.pumpAndSettle();

      expect(find.text('Ana Souza'), findsOneWidget);
    });

    testWidgets('falha mantém a situação e mostra o texto do código', (
      tester,
    ) async {
      const erro = ApiException(statusCode: 403, codigo: 'ACESSO_NEGADO');
      final repositorio = _AlunoFalso(erroStatus: erro);
      await _abrirEdicao(tester, repositorio);

      await tester.tap(find.text('Inativar'));
      await tester.pumpAndSettle();
      await tester.tap(_acaoDoDialogo('Inativar'));
      await tester.pumpAndSettle();

      expect(find.text(mensagemDoErro(erro)), findsOneWidget);
      expect(find.text('Inativar'), findsOneWidget);
    });

    testWidgets('inativar pede confirmação com título e texto do aluno', (
      tester,
    ) async {
      final repositorio = _AlunoFalso();
      await _abrirEdicao(tester, repositorio);

      await tester.tap(find.text('Inativar'));
      await tester.pumpAndSettle();

      expect(find.byKey(chaveDialogoConfirmacao), findsOneWidget);
      expect(find.text('Inativar o aluno?'), findsOneWidget);
      expect(
        find.text('O aluno deixa de conseguir entrar no app.'),
        findsOneWidget,
      );
      expect(repositorio.status, isEmpty);
    });

    testWidgets('reativar pede confirmação com título e texto do aluno', (
      tester,
    ) async {
      final repositorio = _AlunoFalso(ativo: false);
      await _abrirEdicao(tester, repositorio);

      await tester.tap(find.text('Reativar'));
      await tester.pumpAndSettle();

      expect(find.byKey(chaveDialogoConfirmacao), findsOneWidget);
      expect(find.text('Reativar o aluno?'), findsOneWidget);
      expect(
        find.text('O aluno volta a conseguir entrar no app.'),
        findsOneWidget,
      );
      expect(repositorio.status, isEmpty);
    });

    testWidgets('Voltar no diálogo de inativar não chama a API', (
      tester,
    ) async {
      final repositorio = _AlunoFalso();
      await _abrirEdicao(tester, repositorio);

      await tester.tap(find.text('Inativar'));
      await tester.pumpAndSettle();
      await tester.tap(_acaoDoDialogo('Voltar'));
      await tester.pumpAndSettle();

      expect(repositorio.status, isEmpty);
      expect(find.text('Inativar'), findsOneWidget);
      expect(find.text('Aluno inativado.'), findsNothing);
    });

    testWidgets('toque fora do diálogo não chama a API', (tester) async {
      final repositorio = _AlunoFalso();
      await _abrirEdicao(tester, repositorio);

      await tester.tap(find.text('Inativar'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();

      expect(repositorio.status, isEmpty);
      expect(find.text('Inativar'), findsOneWidget);
    });
  });

  group('excluir', () {
    Future<void> confirmar(WidgetTester tester) async {
      await tester.tap(find.text('Excluir'));
      await tester.pumpAndSettle();
      expect(find.text('Excluir o aluno?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Excluir'));
      await tester.pumpAndSettle();
    }

    testWidgets('confirmado, tira o aluno da lista', (tester) async {
      final repositorio = _AlunoFalso();
      await _abrirPagina(tester, repositorio);
      await tester.tap(find.text('Ana Souza'));
      await tester.pumpAndSettle();

      await confirmar(tester);

      expect(repositorio.exclusoes, [7]);
      expect(find.byType(CriarCadastroAlunoScreen), findsNothing);
      expect(find.text('Aluno excluído.'), findsOneWidget);
      expect(find.text('Ana Souza'), findsNothing);
      await tester.tap(find.text('Inativos'));
      await tester.pumpAndSettle();
      expect(find.text('Ana Souza'), findsNothing);
    });

    testWidgets('Voltar no diálogo não exclui', (tester) async {
      final repositorio = _AlunoFalso();
      await _abrirEdicao(tester, repositorio);

      await tester.tap(find.text('Excluir'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Voltar'));
      await tester.pumpAndSettle();

      expect(repositorio.exclusoes, isEmpty);
      expect(find.byType(CriarCadastroAlunoScreen), findsOneWidget);
    });

    testWidgets('com histórico, avisa que não pode excluir e mantém o aluno', (
      tester,
    ) async {
      final repositorio = _AlunoFalso(
        erroExcluir: const ApiException(
          statusCode: 409,
          codigo: 'REGISTRO_EM_USO',
          mensagem: 'violates foreign key constraint',
        ),
      );
      await _abrirPagina(tester, repositorio);
      await tester.tap(find.text('Ana Souza'));
      await tester.pumpAndSettle();

      await confirmar(tester);

      expect(repositorio.exclusoes, [7]);
      expect(
        find.text(
          'Este aluno tem histórico na academia e não pode ser excluído. '
          'Você pode inativá-lo.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('foreign key'), findsNothing);
      expect(find.byType(CriarCadastroAlunoScreen), findsOneWidget);

      await _voltar(tester);
      expect(find.text('Ana Souza'), findsOneWidget);
    });
  });
}
