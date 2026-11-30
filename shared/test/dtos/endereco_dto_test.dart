import 'package:shared/dtos/aluno_criacao_dto.dart';
import 'package:shared/dtos/endereco_dto.dart';
import 'package:shared/erros/codigo_erro.dart';
import 'package:test/test.dart';

Map<String, dynamic> _endereco([Map<String, dynamic> troca = const {}]) => {
  'rua': 'Rua das Flores',
  'numero': '100',
  'bairro': 'Centro',
  'cidade': 'Cascavel',
  'uf': 'PR',
  'cep': '85800000',
  ...troca,
};

Matcher _recusa(CodigoErro codigo, String campo) => throwsA(
  isA<EnderecoInvalido>()
      .having((e) => e.codigo, 'codigo', codigo)
      .having((e) => e.campo, 'campo', campo),
);

void main() {
  group('EnderecoDto.fromJson', () {
    test('endereco completo passa, aparado, sem complemento e pais', () {
      final dto = EnderecoDto.fromJson(_endereco({'rua': '  Rua A  '}));

      expect(dto.rua, 'Rua A');
      expect(dto.complemento, isNull);
      expect(dto.pais, isNull);
      expect(dto.toJson().containsKey('complemento'), isFalse);
      expect(dto.toJson().containsKey('pais'), isFalse);
    });

    test('opcionais preenchidos seguem no toJson', () {
      final dto = EnderecoDto.fromJson(
        _endereco({'complemento': 'Sala 2', 'pais': 'Brasil'}),
      );

      expect(dto.toJson(), containsPair('complemento', 'Sala 2'));
      expect(dto.toJson(), containsPair('pais', 'Brasil'));
    });

    for (final cep in ['8580000', '858000000', '85800-000', 'abcdefgh']) {
      test('CEP "$cep" fora de 8 digitos -> CAMPO_INVALIDO endereco.cep', () {
        expect(
          () => EnderecoDto.fromJson(_endereco({'cep': cep})),
          _recusa(CodigoErro.campoInvalido, 'endereco.cep'),
        );
      });
    }

    for (final uf in ['pr', 'P', 'PRR', 'P1']) {
      test('UF "$uf" fora de 2 maiusculas -> CAMPO_INVALIDO endereco.uf', () {
        expect(
          () => EnderecoDto.fromJson(_endereco({'uf': uf})),
          _recusa(CodigoErro.campoInvalido, 'endereco.uf'),
        );
      });
    }

    for (final coluna in ['rua', 'numero', 'bairro', 'cidade', 'uf', 'cep']) {
      test('$coluna ausente -> CAMPO_OBRIGATORIO endereco.$coluna', () {
        expect(
          () => EnderecoDto.fromJson(_endereco()..remove(coluna)),
          _recusa(CodigoErro.campoObrigatorio, 'endereco.$coluna'),
        );
      });
    }

    test('valor que nao e texto -> CAMPO_INVALIDO', () {
      expect(
        () => EnderecoDto.fromJson(_endereco({'numero': 100})),
        _recusa(CodigoErro.campoInvalido, 'endereco.numero'),
      );
    });

    test('acima do tamanho da coluna -> CAMPO_INVALIDO', () {
      expect(
        () => EnderecoDto.fromJson(_endereco({'numero': '12345678901'})),
        _recusa(CodigoErro.campoInvalido, 'endereco.numero'),
      );
    });

    test('chave fora das colunas -> CAMPO_INVALIDO', () {
      expect(
        () => EnderecoDto.fromJson(_endereco({'id_endereco': 3})),
        _recusa(CodigoErro.campoInvalido, 'endereco.id_endereco'),
      );
    });
  });

  group('EnderecoDto.doCorpo', () {
    test('ausente ou null devolve null', () {
      expect(EnderecoDto.doCorpo(null), isNull);
    });

    test('valor que nao e objeto -> CAMPO_INVALIDO endereco', () {
      expect(
        () => EnderecoDto.doCorpo('Rua A, 100'),
        _recusa(CodigoErro.campoInvalido, 'endereco'),
      );
    });
  });

  group('AlunoCriacaoDto.toJson', () {
    const base = AlunoCriacaoDto(
      cpf: '52998224725',
      senha: 'senhaboa1',
      nome: 'Ana',
      telefone: '(45) 99999-0000',
      email: 'ana@exemplo.com',
      dataNascimento: '1995-03-20',
    );

    test('sem endereco nao envia a chave nem campo clinico', () {
      final json = base.toJson();

      expect(json.keys, [
        'cpf',
        'senha',
        'nome',
        'telefone',
        'email',
        'data_nascimento',
      ]);
    });

    test('com endereco envia o objeto', () {
      final json = AlunoCriacaoDto(
        cpf: base.cpf,
        senha: base.senha,
        nome: base.nome,
        telefone: base.telefone,
        email: base.email,
        dataNascimento: base.dataNascimento,
        endereco: EnderecoDto.fromJson(_endereco()),
      ).toJson();

      expect(json['endereco'], _endereco());
    });
  });
}
