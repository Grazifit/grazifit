import 'package:shared/dtos/endereco_dto.dart';
import 'package:shared/erros/codigo_erro.dart';
import 'package:test/test.dart';

Map<String, dynamic> _endereco(String uf) => {
  'rua': 'Rua das Flores',
  'numero': '100',
  'bairro': 'Centro',
  'cidade': 'Cascavel',
  'uf': uf,
  'cep': '85800000',
};

void main() {
  test('UF fora das 27 siglas (XX) -> CAMPO_INVALIDO endereco.uf', () {
    expect(
      () => EnderecoDto.fromJson(_endereco('XX')),
      throwsA(
        isA<EnderecoInvalido>()
            .having((e) => e.codigo, 'codigo', CodigoErro.campoInvalido)
            .having((e) => e.campo, 'campo', 'endereco.uf'),
      ),
    );
  });

  test('UF valida (PR) passa', () {
    expect(EnderecoDto.fromJson(_endereco('PR')).uf, 'PR');
  });

  test('lista de UFs tem as 27 siglas brasileiras', () {
    const esperadas = {
      'AC', 'AL', 'AP', 'AM', 'BA', 'CE', 'DF', 'ES', 'GO', 'MA', 'MT', 'MS',
      'MG', 'PA', 'PB', 'PR', 'PE', 'PI', 'RJ', 'RN', 'RS', 'RO', 'RR', 'SC',
      'SP', 'SE', 'TO',
    };
    expect(EnderecoDto.ufsBrasileiras, hasLength(27));
    expect(EnderecoDto.ufsBrasileiras, equals(esperadas));
  });

  for (final uf in const ['EX', 'SJ', 'ZZ']) {
    test('sigla inexistente "$uf" recusada', () {
      expect(
        () => EnderecoDto.fromJson(_endereco(uf)),
        throwsA(isA<EnderecoInvalido>()),
      );
    });
  }
}
