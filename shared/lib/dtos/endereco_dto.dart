import '../erros/codigo_erro.dart';

/// Endereco no formato das colunas da tabela `endereco`.
///
/// `pais` nulo deixa o banco aplicar o padrao da coluna.
class EnderecoDto {
  const EnderecoDto({
    required this.rua,
    required this.numero,
    this.complemento,
    required this.bairro,
    required this.cidade,
    required this.uf,
    required this.cep,
    this.pais,
  });

  /// Chave do objeto no corpo das rotas de cadastro.
  static const chave = 'endereco';

  static const _colunas = {
    'rua': 150,
    'numero': 10,
    'complemento': 60,
    'bairro': 100,
    'cidade': 100,
    'uf': 2,
    'cep': 8,
    'pais': 60,
  };

  static const _opcionais = {'complemento', 'pais'};

  static final _formatoCep = RegExp(r'^\d{8}$');
  /// As 27 UFs brasileiras: 26 estados e o Distrito Federal.
  static const Set<String> ufsBrasileiras = {
    'AC', 'AL', 'AP', 'AM', 'BA', 'CE', 'DF', 'ES', 'GO', 'MA', 'MT', 'MS',
    'MG', 'PA', 'PB', 'PR', 'PE', 'PI', 'RJ', 'RN', 'RS', 'RO', 'RR', 'SC',
    'SP', 'SE', 'TO',
  };

  final String rua;
  final String numero;
  final String? complemento;
  final String bairro;
  final String cidade;
  final String uf;
  final String cep;
  final String? pais;

  /// Le o valor de [chave] no corpo: ausente ou `null` devolve `null`;
  /// objeto e validado por [EnderecoDto.fromJson]; outro tipo e recusado.
  static EnderecoDto? doCorpo(Object? bruto) {
    if (bruto == null) return null;
    if (bruto is! Map<String, dynamic>) {
      throw const EnderecoInvalido(
        CodigoErro.campoInvalido,
        chave,
        'Deve ser um objeto.',
      );
    }
    return EnderecoDto.fromJson(bruto);
  }

  /// Valida forma, tamanho, CEP (8 digitos) e UF (2 letras maiusculas),
  /// como as constraints da tabela, e UF dentro de [ufsBrasileiras]. Falha
  /// lanca [EnderecoInvalido] com o campo `endereco.<coluna>`.
  factory EnderecoDto.fromJson(Map<String, dynamic> json) {
    final desconhecida = json.keys
        .where((coluna) => !_colunas.containsKey(coluna))
        .firstOrNull;
    if (desconhecida != null) {
      throw EnderecoInvalido(
        CodigoErro.campoInvalido,
        '$chave.$desconhecida',
        'Nao faz parte do endereco. Aceitos: ${_colunas.keys.join(', ')}.',
      );
    }

    final valores = <String, String?>{};
    for (final MapEntry(key: coluna, value: maximo) in _colunas.entries) {
      final valor = json[coluna];
      final campo = '$chave.$coluna';
      if (valor == null || (valor is String && valor.trim().isEmpty)) {
        if (!_opcionais.contains(coluna)) {
          throw EnderecoInvalido(
            CodigoErro.campoObrigatorio,
            campo,
            'Campo obrigatorio ausente.',
          );
        }
        valores[coluna] = null;
        continue;
      }
      if (valor is! String) {
        throw EnderecoInvalido(
          CodigoErro.campoInvalido,
          campo,
          'Deve ser um texto.',
        );
      }
      final limpo = valor.trim();
      if (limpo.length > maximo) {
        throw EnderecoInvalido(
          CodigoErro.campoInvalido,
          campo,
          'Deve ter ate $maximo caracteres.',
        );
      }
      valores[coluna] = limpo;
    }

    if (!_formatoCep.hasMatch(valores['cep']!)) {
      throw const EnderecoInvalido(
        CodigoErro.campoInvalido,
        '$chave.cep',
        'Deve ter 8 digitos, sem mascara.',
      );
    }
    if (!ufsBrasileiras.contains(valores['uf'])) {
      throw const EnderecoInvalido(
        CodigoErro.campoInvalido,
        '$chave.uf',
        'Deve ser uma UF brasileira, em 2 letras maiusculas.',
      );
    }

    return EnderecoDto(
      rua: valores['rua']!,
      numero: valores['numero']!,
      complemento: valores['complemento'],
      bairro: valores['bairro']!,
      cidade: valores['cidade']!,
      uf: valores['uf']!,
      cep: valores['cep']!,
      pais: valores['pais'],
    );
  }

  Map<String, dynamic> toJson() => {
    'rua': rua,
    'numero': numero,
    'complemento': ?complemento,
    'bairro': bairro,
    'cidade': cidade,
    'uf': uf,
    'cep': cep,
    'pais': ?pais,
  };
}

/// Endereco recusado pela validacao. [campo] segue o corpo enviado
/// (`endereco` ou `endereco.<coluna>`).
class EnderecoInvalido implements Exception {
  const EnderecoInvalido(this.codigo, this.campo, this.mensagem);

  final CodigoErro codigo;
  final String campo;
  final String mensagem;

  @override
  String toString() => 'EnderecoInvalido(${codigo.valor}, campo: $campo)';
}
