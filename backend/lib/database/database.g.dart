// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $AdminTable extends Admin with TableInfo<$AdminTable, AdminData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AdminTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idAdminMeta = const VerificationMeta(
    'idAdmin',
  );
  @override
  late final GeneratedColumn<int> idAdmin = GeneratedColumn<int>(
    'id_admin',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _cpfMeta = const VerificationMeta('cpf');
  @override
  late final GeneratedColumn<String> cpf = GeneratedColumn<String>(
    'cpf',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 11,
      maxTextLength: 11,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _senhaHashMeta = const VerificationMeta(
    'senhaHash',
  );
  @override
  late final GeneratedColumn<String> senhaHash = GeneratedColumn<String>(
    'senha_hash',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nomeMeta = const VerificationMeta('nome');
  @override
  late final GeneratedColumn<String> nome = GeneratedColumn<String>(
    'nome',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 150,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _emailMeta = const VerificationMeta('email');
  @override
  late final GeneratedColumn<String> email = GeneratedColumn<String>(
    'email',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _telefoneMeta = const VerificationMeta(
    'telefone',
  );
  @override
  late final GeneratedColumn<String> telefone = GeneratedColumn<String>(
    'telefone',
    aliasedName,
    true,
    additionalChecks: GeneratedColumn.checkTextLength(maxTextLength: 20),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    idAdmin,
    cpf,
    senhaHash,
    nome,
    email,
    telefone,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'admin';
  @override
  VerificationContext validateIntegrity(
    Insertable<AdminData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id_admin')) {
      context.handle(
        _idAdminMeta,
        idAdmin.isAcceptableOrUnknown(data['id_admin']!, _idAdminMeta),
      );
    }
    if (data.containsKey('cpf')) {
      context.handle(
        _cpfMeta,
        cpf.isAcceptableOrUnknown(data['cpf']!, _cpfMeta),
      );
    } else if (isInserting) {
      context.missing(_cpfMeta);
    }
    if (data.containsKey('senha_hash')) {
      context.handle(
        _senhaHashMeta,
        senhaHash.isAcceptableOrUnknown(data['senha_hash']!, _senhaHashMeta),
      );
    } else if (isInserting) {
      context.missing(_senhaHashMeta);
    }
    if (data.containsKey('nome')) {
      context.handle(
        _nomeMeta,
        nome.isAcceptableOrUnknown(data['nome']!, _nomeMeta),
      );
    } else if (isInserting) {
      context.missing(_nomeMeta);
    }
    if (data.containsKey('email')) {
      context.handle(
        _emailMeta,
        email.isAcceptableOrUnknown(data['email']!, _emailMeta),
      );
    } else if (isInserting) {
      context.missing(_emailMeta);
    }
    if (data.containsKey('telefone')) {
      context.handle(
        _telefoneMeta,
        telefone.isAcceptableOrUnknown(data['telefone']!, _telefoneMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {idAdmin};
  @override
  AdminData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AdminData(
      idAdmin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id_admin'],
      )!,
      cpf: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cpf'],
      )!,
      senhaHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}senha_hash'],
      )!,
      nome: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nome'],
      )!,
      email: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}email'],
      )!,
      telefone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}telefone'],
      ),
    );
  }

  @override
  $AdminTable createAlias(String alias) {
    return $AdminTable(attachedDatabase, alias);
  }
}

class AdminData extends DataClass implements Insertable<AdminData> {
  final int idAdmin;
  final String cpf;
  final String senhaHash;
  final String nome;
  final String email;
  final String? telefone;
  const AdminData({
    required this.idAdmin,
    required this.cpf,
    required this.senhaHash,
    required this.nome,
    required this.email,
    this.telefone,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id_admin'] = Variable<int>(idAdmin);
    map['cpf'] = Variable<String>(cpf);
    map['senha_hash'] = Variable<String>(senhaHash);
    map['nome'] = Variable<String>(nome);
    map['email'] = Variable<String>(email);
    if (!nullToAbsent || telefone != null) {
      map['telefone'] = Variable<String>(telefone);
    }
    return map;
  }

  AdminCompanion toCompanion(bool nullToAbsent) {
    return AdminCompanion(
      idAdmin: Value(idAdmin),
      cpf: Value(cpf),
      senhaHash: Value(senhaHash),
      nome: Value(nome),
      email: Value(email),
      telefone: telefone == null && nullToAbsent
          ? const Value.absent()
          : Value(telefone),
    );
  }

  factory AdminData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AdminData(
      idAdmin: serializer.fromJson<int>(json['idAdmin']),
      cpf: serializer.fromJson<String>(json['cpf']),
      senhaHash: serializer.fromJson<String>(json['senhaHash']),
      nome: serializer.fromJson<String>(json['nome']),
      email: serializer.fromJson<String>(json['email']),
      telefone: serializer.fromJson<String?>(json['telefone']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'idAdmin': serializer.toJson<int>(idAdmin),
      'cpf': serializer.toJson<String>(cpf),
      'senhaHash': serializer.toJson<String>(senhaHash),
      'nome': serializer.toJson<String>(nome),
      'email': serializer.toJson<String>(email),
      'telefone': serializer.toJson<String?>(telefone),
    };
  }

  AdminData copyWith({
    int? idAdmin,
    String? cpf,
    String? senhaHash,
    String? nome,
    String? email,
    Value<String?> telefone = const Value.absent(),
  }) => AdminData(
    idAdmin: idAdmin ?? this.idAdmin,
    cpf: cpf ?? this.cpf,
    senhaHash: senhaHash ?? this.senhaHash,
    nome: nome ?? this.nome,
    email: email ?? this.email,
    telefone: telefone.present ? telefone.value : this.telefone,
  );
  AdminData copyWithCompanion(AdminCompanion data) {
    return AdminData(
      idAdmin: data.idAdmin.present ? data.idAdmin.value : this.idAdmin,
      cpf: data.cpf.present ? data.cpf.value : this.cpf,
      senhaHash: data.senhaHash.present ? data.senhaHash.value : this.senhaHash,
      nome: data.nome.present ? data.nome.value : this.nome,
      email: data.email.present ? data.email.value : this.email,
      telefone: data.telefone.present ? data.telefone.value : this.telefone,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AdminData(')
          ..write('idAdmin: $idAdmin, ')
          ..write('cpf: $cpf, ')
          ..write('senhaHash: $senhaHash, ')
          ..write('nome: $nome, ')
          ..write('email: $email, ')
          ..write('telefone: $telefone')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(idAdmin, cpf, senhaHash, nome, email, telefone);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AdminData &&
          other.idAdmin == this.idAdmin &&
          other.cpf == this.cpf &&
          other.senhaHash == this.senhaHash &&
          other.nome == this.nome &&
          other.email == this.email &&
          other.telefone == this.telefone);
}

class AdminCompanion extends UpdateCompanion<AdminData> {
  final Value<int> idAdmin;
  final Value<String> cpf;
  final Value<String> senhaHash;
  final Value<String> nome;
  final Value<String> email;
  final Value<String?> telefone;
  const AdminCompanion({
    this.idAdmin = const Value.absent(),
    this.cpf = const Value.absent(),
    this.senhaHash = const Value.absent(),
    this.nome = const Value.absent(),
    this.email = const Value.absent(),
    this.telefone = const Value.absent(),
  });
  AdminCompanion.insert({
    this.idAdmin = const Value.absent(),
    required String cpf,
    required String senhaHash,
    required String nome,
    required String email,
    this.telefone = const Value.absent(),
  }) : cpf = Value(cpf),
       senhaHash = Value(senhaHash),
       nome = Value(nome),
       email = Value(email);
  static Insertable<AdminData> custom({
    Expression<int>? idAdmin,
    Expression<String>? cpf,
    Expression<String>? senhaHash,
    Expression<String>? nome,
    Expression<String>? email,
    Expression<String>? telefone,
  }) {
    return RawValuesInsertable({
      if (idAdmin != null) 'id_admin': idAdmin,
      if (cpf != null) 'cpf': cpf,
      if (senhaHash != null) 'senha_hash': senhaHash,
      if (nome != null) 'nome': nome,
      if (email != null) 'email': email,
      if (telefone != null) 'telefone': telefone,
    });
  }

  AdminCompanion copyWith({
    Value<int>? idAdmin,
    Value<String>? cpf,
    Value<String>? senhaHash,
    Value<String>? nome,
    Value<String>? email,
    Value<String?>? telefone,
  }) {
    return AdminCompanion(
      idAdmin: idAdmin ?? this.idAdmin,
      cpf: cpf ?? this.cpf,
      senhaHash: senhaHash ?? this.senhaHash,
      nome: nome ?? this.nome,
      email: email ?? this.email,
      telefone: telefone ?? this.telefone,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (idAdmin.present) {
      map['id_admin'] = Variable<int>(idAdmin.value);
    }
    if (cpf.present) {
      map['cpf'] = Variable<String>(cpf.value);
    }
    if (senhaHash.present) {
      map['senha_hash'] = Variable<String>(senhaHash.value);
    }
    if (nome.present) {
      map['nome'] = Variable<String>(nome.value);
    }
    if (email.present) {
      map['email'] = Variable<String>(email.value);
    }
    if (telefone.present) {
      map['telefone'] = Variable<String>(telefone.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AdminCompanion(')
          ..write('idAdmin: $idAdmin, ')
          ..write('cpf: $cpf, ')
          ..write('senhaHash: $senhaHash, ')
          ..write('nome: $nome, ')
          ..write('email: $email, ')
          ..write('telefone: $telefone')
          ..write(')'))
        .toString();
  }
}

class $AlunoTable extends Aluno with TableInfo<$AlunoTable, AlunoData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AlunoTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idAlunoMeta = const VerificationMeta(
    'idAluno',
  );
  @override
  late final GeneratedColumn<int> idAluno = GeneratedColumn<int>(
    'id_aluno',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _idAdminCriadorMeta = const VerificationMeta(
    'idAdminCriador',
  );
  @override
  late final GeneratedColumn<int> idAdminCriador = GeneratedColumn<int>(
    'id_admin_criador',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _idEnderecoMeta = const VerificationMeta(
    'idEndereco',
  );
  @override
  late final GeneratedColumn<int> idEndereco = GeneratedColumn<int>(
    'id_endereco',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _cpfMeta = const VerificationMeta('cpf');
  @override
  late final GeneratedColumn<String> cpf = GeneratedColumn<String>(
    'cpf',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 11,
      maxTextLength: 11,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _senhaHashMeta = const VerificationMeta(
    'senhaHash',
  );
  @override
  late final GeneratedColumn<String> senhaHash = GeneratedColumn<String>(
    'senha_hash',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(maxTextLength: 255),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nomeMeta = const VerificationMeta('nome');
  @override
  late final GeneratedColumn<String> nome = GeneratedColumn<String>(
    'nome',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 150,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dataNascimentoMeta = const VerificationMeta(
    'dataNascimento',
  );
  @override
  late final GeneratedColumn<PgDate> dataNascimento = GeneratedColumn<PgDate>(
    'data_nascimento',
    aliasedName,
    false,
    type: PgTypes.date,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _telefoneMeta = const VerificationMeta(
    'telefone',
  );
  @override
  late final GeneratedColumn<String> telefone = GeneratedColumn<String>(
    'telefone',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(maxTextLength: 20),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _emailMeta = const VerificationMeta('email');
  @override
  late final GeneratedColumn<String> email = GeneratedColumn<String>(
    'email',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(maxTextLength: 255),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _restricaoMedicaMeta = const VerificationMeta(
    'restricaoMedica',
  );
  @override
  late final GeneratedColumn<String> restricaoMedica = GeneratedColumn<String>(
    'restricao_medica',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _observacaoSaudeMeta = const VerificationMeta(
    'observacaoSaude',
  );
  @override
  late final GeneratedColumn<String> observacaoSaude = GeneratedColumn<String>(
    'observacao_saude',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<bool> status = GeneratedColumn<bool>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("status" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _dataCadastroMeta = const VerificationMeta(
    'dataCadastro',
  );
  @override
  late final GeneratedColumn<PgDate> dataCadastro = GeneratedColumn<PgDate>(
    'data_cadastro',
    aliasedName,
    false,
    type: PgTypes.date,
    requiredDuringInsert: false,
    defaultValue: const CustomExpression<PgDate>('CURRENT_DATE'),
  );
  static const VerificationMeta _dataUltimoAcessoMeta = const VerificationMeta(
    'dataUltimoAcesso',
  );
  @override
  late final GeneratedColumn<PgDateTime> dataUltimoAcesso =
      GeneratedColumn<PgDateTime>(
        'data_ultimo_acesso',
        aliasedName,
        true,
        type: PgTypes.timestampWithTimezone,
        requiredDuringInsert: false,
      );
  @override
  List<GeneratedColumn> get $columns => [
    idAluno,
    idAdminCriador,
    idEndereco,
    cpf,
    senhaHash,
    nome,
    dataNascimento,
    telefone,
    email,
    restricaoMedica,
    observacaoSaude,
    status,
    dataCadastro,
    dataUltimoAcesso,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'aluno';
  @override
  VerificationContext validateIntegrity(
    Insertable<AlunoData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id_aluno')) {
      context.handle(
        _idAlunoMeta,
        idAluno.isAcceptableOrUnknown(data['id_aluno']!, _idAlunoMeta),
      );
    }
    if (data.containsKey('id_admin_criador')) {
      context.handle(
        _idAdminCriadorMeta,
        idAdminCriador.isAcceptableOrUnknown(
          data['id_admin_criador']!,
          _idAdminCriadorMeta,
        ),
      );
    }
    if (data.containsKey('id_endereco')) {
      context.handle(
        _idEnderecoMeta,
        idEndereco.isAcceptableOrUnknown(data['id_endereco']!, _idEnderecoMeta),
      );
    }
    if (data.containsKey('cpf')) {
      context.handle(
        _cpfMeta,
        cpf.isAcceptableOrUnknown(data['cpf']!, _cpfMeta),
      );
    } else if (isInserting) {
      context.missing(_cpfMeta);
    }
    if (data.containsKey('senha_hash')) {
      context.handle(
        _senhaHashMeta,
        senhaHash.isAcceptableOrUnknown(data['senha_hash']!, _senhaHashMeta),
      );
    } else if (isInserting) {
      context.missing(_senhaHashMeta);
    }
    if (data.containsKey('nome')) {
      context.handle(
        _nomeMeta,
        nome.isAcceptableOrUnknown(data['nome']!, _nomeMeta),
      );
    } else if (isInserting) {
      context.missing(_nomeMeta);
    }
    if (data.containsKey('data_nascimento')) {
      context.handle(
        _dataNascimentoMeta,
        dataNascimento.isAcceptableOrUnknown(
          data['data_nascimento']!,
          _dataNascimentoMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_dataNascimentoMeta);
    }
    if (data.containsKey('telefone')) {
      context.handle(
        _telefoneMeta,
        telefone.isAcceptableOrUnknown(data['telefone']!, _telefoneMeta),
      );
    } else if (isInserting) {
      context.missing(_telefoneMeta);
    }
    if (data.containsKey('email')) {
      context.handle(
        _emailMeta,
        email.isAcceptableOrUnknown(data['email']!, _emailMeta),
      );
    } else if (isInserting) {
      context.missing(_emailMeta);
    }
    if (data.containsKey('restricao_medica')) {
      context.handle(
        _restricaoMedicaMeta,
        restricaoMedica.isAcceptableOrUnknown(
          data['restricao_medica']!,
          _restricaoMedicaMeta,
        ),
      );
    }
    if (data.containsKey('observacao_saude')) {
      context.handle(
        _observacaoSaudeMeta,
        observacaoSaude.isAcceptableOrUnknown(
          data['observacao_saude']!,
          _observacaoSaudeMeta,
        ),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('data_cadastro')) {
      context.handle(
        _dataCadastroMeta,
        dataCadastro.isAcceptableOrUnknown(
          data['data_cadastro']!,
          _dataCadastroMeta,
        ),
      );
    }
    if (data.containsKey('data_ultimo_acesso')) {
      context.handle(
        _dataUltimoAcessoMeta,
        dataUltimoAcesso.isAcceptableOrUnknown(
          data['data_ultimo_acesso']!,
          _dataUltimoAcessoMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {idAluno};
  @override
  AlunoData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AlunoData(
      idAluno: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id_aluno'],
      )!,
      idAdminCriador: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id_admin_criador'],
      ),
      idEndereco: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id_endereco'],
      ),
      cpf: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cpf'],
      )!,
      senhaHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}senha_hash'],
      )!,
      nome: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nome'],
      )!,
      dataNascimento: attachedDatabase.typeMapping.read(
        PgTypes.date,
        data['${effectivePrefix}data_nascimento'],
      )!,
      telefone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}telefone'],
      )!,
      email: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}email'],
      )!,
      restricaoMedica: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}restricao_medica'],
      ),
      observacaoSaude: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}observacao_saude'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}status'],
      )!,
      dataCadastro: attachedDatabase.typeMapping.read(
        PgTypes.date,
        data['${effectivePrefix}data_cadastro'],
      )!,
      dataUltimoAcesso: attachedDatabase.typeMapping.read(
        PgTypes.timestampWithTimezone,
        data['${effectivePrefix}data_ultimo_acesso'],
      ),
    );
  }

  @override
  $AlunoTable createAlias(String alias) {
    return $AlunoTable(attachedDatabase, alias);
  }
}

class AlunoData extends DataClass implements Insertable<AlunoData> {
  final int idAluno;
  final int? idAdminCriador;
  final int? idEndereco;
  final String cpf;
  final String senhaHash;
  final String nome;
  final PgDate dataNascimento;
  final String telefone;
  final String email;
  final String? restricaoMedica;
  final String? observacaoSaude;
  final bool status;
  final PgDate dataCadastro;
  final PgDateTime? dataUltimoAcesso;
  const AlunoData({
    required this.idAluno,
    this.idAdminCriador,
    this.idEndereco,
    required this.cpf,
    required this.senhaHash,
    required this.nome,
    required this.dataNascimento,
    required this.telefone,
    required this.email,
    this.restricaoMedica,
    this.observacaoSaude,
    required this.status,
    required this.dataCadastro,
    this.dataUltimoAcesso,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id_aluno'] = Variable<int>(idAluno);
    if (!nullToAbsent || idAdminCriador != null) {
      map['id_admin_criador'] = Variable<int>(idAdminCriador);
    }
    if (!nullToAbsent || idEndereco != null) {
      map['id_endereco'] = Variable<int>(idEndereco);
    }
    map['cpf'] = Variable<String>(cpf);
    map['senha_hash'] = Variable<String>(senhaHash);
    map['nome'] = Variable<String>(nome);
    map['data_nascimento'] = Variable<PgDate>(dataNascimento, PgTypes.date);
    map['telefone'] = Variable<String>(telefone);
    map['email'] = Variable<String>(email);
    if (!nullToAbsent || restricaoMedica != null) {
      map['restricao_medica'] = Variable<String>(restricaoMedica);
    }
    if (!nullToAbsent || observacaoSaude != null) {
      map['observacao_saude'] = Variable<String>(observacaoSaude);
    }
    map['status'] = Variable<bool>(status);
    map['data_cadastro'] = Variable<PgDate>(dataCadastro, PgTypes.date);
    if (!nullToAbsent || dataUltimoAcesso != null) {
      map['data_ultimo_acesso'] = Variable<PgDateTime>(
        dataUltimoAcesso,
        PgTypes.timestampWithTimezone,
      );
    }
    return map;
  }

  AlunoCompanion toCompanion(bool nullToAbsent) {
    return AlunoCompanion(
      idAluno: Value(idAluno),
      idAdminCriador: idAdminCriador == null && nullToAbsent
          ? const Value.absent()
          : Value(idAdminCriador),
      idEndereco: idEndereco == null && nullToAbsent
          ? const Value.absent()
          : Value(idEndereco),
      cpf: Value(cpf),
      senhaHash: Value(senhaHash),
      nome: Value(nome),
      dataNascimento: Value(dataNascimento),
      telefone: Value(telefone),
      email: Value(email),
      restricaoMedica: restricaoMedica == null && nullToAbsent
          ? const Value.absent()
          : Value(restricaoMedica),
      observacaoSaude: observacaoSaude == null && nullToAbsent
          ? const Value.absent()
          : Value(observacaoSaude),
      status: Value(status),
      dataCadastro: Value(dataCadastro),
      dataUltimoAcesso: dataUltimoAcesso == null && nullToAbsent
          ? const Value.absent()
          : Value(dataUltimoAcesso),
    );
  }

  factory AlunoData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AlunoData(
      idAluno: serializer.fromJson<int>(json['idAluno']),
      idAdminCriador: serializer.fromJson<int?>(json['idAdminCriador']),
      idEndereco: serializer.fromJson<int?>(json['idEndereco']),
      cpf: serializer.fromJson<String>(json['cpf']),
      senhaHash: serializer.fromJson<String>(json['senhaHash']),
      nome: serializer.fromJson<String>(json['nome']),
      dataNascimento: serializer.fromJson<PgDate>(json['dataNascimento']),
      telefone: serializer.fromJson<String>(json['telefone']),
      email: serializer.fromJson<String>(json['email']),
      restricaoMedica: serializer.fromJson<String?>(json['restricaoMedica']),
      observacaoSaude: serializer.fromJson<String?>(json['observacaoSaude']),
      status: serializer.fromJson<bool>(json['status']),
      dataCadastro: serializer.fromJson<PgDate>(json['dataCadastro']),
      dataUltimoAcesso: serializer.fromJson<PgDateTime?>(
        json['dataUltimoAcesso'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'idAluno': serializer.toJson<int>(idAluno),
      'idAdminCriador': serializer.toJson<int?>(idAdminCriador),
      'idEndereco': serializer.toJson<int?>(idEndereco),
      'cpf': serializer.toJson<String>(cpf),
      'senhaHash': serializer.toJson<String>(senhaHash),
      'nome': serializer.toJson<String>(nome),
      'dataNascimento': serializer.toJson<PgDate>(dataNascimento),
      'telefone': serializer.toJson<String>(telefone),
      'email': serializer.toJson<String>(email),
      'restricaoMedica': serializer.toJson<String?>(restricaoMedica),
      'observacaoSaude': serializer.toJson<String?>(observacaoSaude),
      'status': serializer.toJson<bool>(status),
      'dataCadastro': serializer.toJson<PgDate>(dataCadastro),
      'dataUltimoAcesso': serializer.toJson<PgDateTime?>(dataUltimoAcesso),
    };
  }

  AlunoData copyWith({
    int? idAluno,
    Value<int?> idAdminCriador = const Value.absent(),
    Value<int?> idEndereco = const Value.absent(),
    String? cpf,
    String? senhaHash,
    String? nome,
    PgDate? dataNascimento,
    String? telefone,
    String? email,
    Value<String?> restricaoMedica = const Value.absent(),
    Value<String?> observacaoSaude = const Value.absent(),
    bool? status,
    PgDate? dataCadastro,
    Value<PgDateTime?> dataUltimoAcesso = const Value.absent(),
  }) => AlunoData(
    idAluno: idAluno ?? this.idAluno,
    idAdminCriador: idAdminCriador.present
        ? idAdminCriador.value
        : this.idAdminCriador,
    idEndereco: idEndereco.present ? idEndereco.value : this.idEndereco,
    cpf: cpf ?? this.cpf,
    senhaHash: senhaHash ?? this.senhaHash,
    nome: nome ?? this.nome,
    dataNascimento: dataNascimento ?? this.dataNascimento,
    telefone: telefone ?? this.telefone,
    email: email ?? this.email,
    restricaoMedica: restricaoMedica.present
        ? restricaoMedica.value
        : this.restricaoMedica,
    observacaoSaude: observacaoSaude.present
        ? observacaoSaude.value
        : this.observacaoSaude,
    status: status ?? this.status,
    dataCadastro: dataCadastro ?? this.dataCadastro,
    dataUltimoAcesso: dataUltimoAcesso.present
        ? dataUltimoAcesso.value
        : this.dataUltimoAcesso,
  );
  AlunoData copyWithCompanion(AlunoCompanion data) {
    return AlunoData(
      idAluno: data.idAluno.present ? data.idAluno.value : this.idAluno,
      idAdminCriador: data.idAdminCriador.present
          ? data.idAdminCriador.value
          : this.idAdminCriador,
      idEndereco: data.idEndereco.present
          ? data.idEndereco.value
          : this.idEndereco,
      cpf: data.cpf.present ? data.cpf.value : this.cpf,
      senhaHash: data.senhaHash.present ? data.senhaHash.value : this.senhaHash,
      nome: data.nome.present ? data.nome.value : this.nome,
      dataNascimento: data.dataNascimento.present
          ? data.dataNascimento.value
          : this.dataNascimento,
      telefone: data.telefone.present ? data.telefone.value : this.telefone,
      email: data.email.present ? data.email.value : this.email,
      restricaoMedica: data.restricaoMedica.present
          ? data.restricaoMedica.value
          : this.restricaoMedica,
      observacaoSaude: data.observacaoSaude.present
          ? data.observacaoSaude.value
          : this.observacaoSaude,
      status: data.status.present ? data.status.value : this.status,
      dataCadastro: data.dataCadastro.present
          ? data.dataCadastro.value
          : this.dataCadastro,
      dataUltimoAcesso: data.dataUltimoAcesso.present
          ? data.dataUltimoAcesso.value
          : this.dataUltimoAcesso,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AlunoData(')
          ..write('idAluno: $idAluno, ')
          ..write('idAdminCriador: $idAdminCriador, ')
          ..write('idEndereco: $idEndereco, ')
          ..write('cpf: $cpf, ')
          ..write('senhaHash: $senhaHash, ')
          ..write('nome: $nome, ')
          ..write('dataNascimento: $dataNascimento, ')
          ..write('telefone: $telefone, ')
          ..write('email: $email, ')
          ..write('restricaoMedica: $restricaoMedica, ')
          ..write('observacaoSaude: $observacaoSaude, ')
          ..write('status: $status, ')
          ..write('dataCadastro: $dataCadastro, ')
          ..write('dataUltimoAcesso: $dataUltimoAcesso')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    idAluno,
    idAdminCriador,
    idEndereco,
    cpf,
    senhaHash,
    nome,
    dataNascimento,
    telefone,
    email,
    restricaoMedica,
    observacaoSaude,
    status,
    dataCadastro,
    dataUltimoAcesso,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AlunoData &&
          other.idAluno == this.idAluno &&
          other.idAdminCriador == this.idAdminCriador &&
          other.idEndereco == this.idEndereco &&
          other.cpf == this.cpf &&
          other.senhaHash == this.senhaHash &&
          other.nome == this.nome &&
          other.dataNascimento == this.dataNascimento &&
          other.telefone == this.telefone &&
          other.email == this.email &&
          other.restricaoMedica == this.restricaoMedica &&
          other.observacaoSaude == this.observacaoSaude &&
          other.status == this.status &&
          other.dataCadastro == this.dataCadastro &&
          other.dataUltimoAcesso == this.dataUltimoAcesso);
}

class AlunoCompanion extends UpdateCompanion<AlunoData> {
  final Value<int> idAluno;
  final Value<int?> idAdminCriador;
  final Value<int?> idEndereco;
  final Value<String> cpf;
  final Value<String> senhaHash;
  final Value<String> nome;
  final Value<PgDate> dataNascimento;
  final Value<String> telefone;
  final Value<String> email;
  final Value<String?> restricaoMedica;
  final Value<String?> observacaoSaude;
  final Value<bool> status;
  final Value<PgDate> dataCadastro;
  final Value<PgDateTime?> dataUltimoAcesso;
  const AlunoCompanion({
    this.idAluno = const Value.absent(),
    this.idAdminCriador = const Value.absent(),
    this.idEndereco = const Value.absent(),
    this.cpf = const Value.absent(),
    this.senhaHash = const Value.absent(),
    this.nome = const Value.absent(),
    this.dataNascimento = const Value.absent(),
    this.telefone = const Value.absent(),
    this.email = const Value.absent(),
    this.restricaoMedica = const Value.absent(),
    this.observacaoSaude = const Value.absent(),
    this.status = const Value.absent(),
    this.dataCadastro = const Value.absent(),
    this.dataUltimoAcesso = const Value.absent(),
  });
  AlunoCompanion.insert({
    this.idAluno = const Value.absent(),
    this.idAdminCriador = const Value.absent(),
    this.idEndereco = const Value.absent(),
    required String cpf,
    required String senhaHash,
    required String nome,
    required PgDate dataNascimento,
    required String telefone,
    required String email,
    this.restricaoMedica = const Value.absent(),
    this.observacaoSaude = const Value.absent(),
    this.status = const Value.absent(),
    this.dataCadastro = const Value.absent(),
    this.dataUltimoAcesso = const Value.absent(),
  }) : cpf = Value(cpf),
       senhaHash = Value(senhaHash),
       nome = Value(nome),
       dataNascimento = Value(dataNascimento),
       telefone = Value(telefone),
       email = Value(email);
  static Insertable<AlunoData> custom({
    Expression<int>? idAluno,
    Expression<int>? idAdminCriador,
    Expression<int>? idEndereco,
    Expression<String>? cpf,
    Expression<String>? senhaHash,
    Expression<String>? nome,
    Expression<PgDate>? dataNascimento,
    Expression<String>? telefone,
    Expression<String>? email,
    Expression<String>? restricaoMedica,
    Expression<String>? observacaoSaude,
    Expression<bool>? status,
    Expression<PgDate>? dataCadastro,
    Expression<PgDateTime>? dataUltimoAcesso,
  }) {
    return RawValuesInsertable({
      if (idAluno != null) 'id_aluno': idAluno,
      if (idAdminCriador != null) 'id_admin_criador': idAdminCriador,
      if (idEndereco != null) 'id_endereco': idEndereco,
      if (cpf != null) 'cpf': cpf,
      if (senhaHash != null) 'senha_hash': senhaHash,
      if (nome != null) 'nome': nome,
      if (dataNascimento != null) 'data_nascimento': dataNascimento,
      if (telefone != null) 'telefone': telefone,
      if (email != null) 'email': email,
      if (restricaoMedica != null) 'restricao_medica': restricaoMedica,
      if (observacaoSaude != null) 'observacao_saude': observacaoSaude,
      if (status != null) 'status': status,
      if (dataCadastro != null) 'data_cadastro': dataCadastro,
      if (dataUltimoAcesso != null) 'data_ultimo_acesso': dataUltimoAcesso,
    });
  }

  AlunoCompanion copyWith({
    Value<int>? idAluno,
    Value<int?>? idAdminCriador,
    Value<int?>? idEndereco,
    Value<String>? cpf,
    Value<String>? senhaHash,
    Value<String>? nome,
    Value<PgDate>? dataNascimento,
    Value<String>? telefone,
    Value<String>? email,
    Value<String?>? restricaoMedica,
    Value<String?>? observacaoSaude,
    Value<bool>? status,
    Value<PgDate>? dataCadastro,
    Value<PgDateTime?>? dataUltimoAcesso,
  }) {
    return AlunoCompanion(
      idAluno: idAluno ?? this.idAluno,
      idAdminCriador: idAdminCriador ?? this.idAdminCriador,
      idEndereco: idEndereco ?? this.idEndereco,
      cpf: cpf ?? this.cpf,
      senhaHash: senhaHash ?? this.senhaHash,
      nome: nome ?? this.nome,
      dataNascimento: dataNascimento ?? this.dataNascimento,
      telefone: telefone ?? this.telefone,
      email: email ?? this.email,
      restricaoMedica: restricaoMedica ?? this.restricaoMedica,
      observacaoSaude: observacaoSaude ?? this.observacaoSaude,
      status: status ?? this.status,
      dataCadastro: dataCadastro ?? this.dataCadastro,
      dataUltimoAcesso: dataUltimoAcesso ?? this.dataUltimoAcesso,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (idAluno.present) {
      map['id_aluno'] = Variable<int>(idAluno.value);
    }
    if (idAdminCriador.present) {
      map['id_admin_criador'] = Variable<int>(idAdminCriador.value);
    }
    if (idEndereco.present) {
      map['id_endereco'] = Variable<int>(idEndereco.value);
    }
    if (cpf.present) {
      map['cpf'] = Variable<String>(cpf.value);
    }
    if (senhaHash.present) {
      map['senha_hash'] = Variable<String>(senhaHash.value);
    }
    if (nome.present) {
      map['nome'] = Variable<String>(nome.value);
    }
    if (dataNascimento.present) {
      map['data_nascimento'] = Variable<PgDate>(
        dataNascimento.value,
        PgTypes.date,
      );
    }
    if (telefone.present) {
      map['telefone'] = Variable<String>(telefone.value);
    }
    if (email.present) {
      map['email'] = Variable<String>(email.value);
    }
    if (restricaoMedica.present) {
      map['restricao_medica'] = Variable<String>(restricaoMedica.value);
    }
    if (observacaoSaude.present) {
      map['observacao_saude'] = Variable<String>(observacaoSaude.value);
    }
    if (status.present) {
      map['status'] = Variable<bool>(status.value);
    }
    if (dataCadastro.present) {
      map['data_cadastro'] = Variable<PgDate>(dataCadastro.value, PgTypes.date);
    }
    if (dataUltimoAcesso.present) {
      map['data_ultimo_acesso'] = Variable<PgDateTime>(
        dataUltimoAcesso.value,
        PgTypes.timestampWithTimezone,
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AlunoCompanion(')
          ..write('idAluno: $idAluno, ')
          ..write('idAdminCriador: $idAdminCriador, ')
          ..write('idEndereco: $idEndereco, ')
          ..write('cpf: $cpf, ')
          ..write('senhaHash: $senhaHash, ')
          ..write('nome: $nome, ')
          ..write('dataNascimento: $dataNascimento, ')
          ..write('telefone: $telefone, ')
          ..write('email: $email, ')
          ..write('restricaoMedica: $restricaoMedica, ')
          ..write('observacaoSaude: $observacaoSaude, ')
          ..write('status: $status, ')
          ..write('dataCadastro: $dataCadastro, ')
          ..write('dataUltimoAcesso: $dataUltimoAcesso')
          ..write(')'))
        .toString();
  }
}

class $ProfessorTable extends Professor
    with TableInfo<$ProfessorTable, ProfessorData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProfessorTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idProfessorMeta = const VerificationMeta(
    'idProfessor',
  );
  @override
  late final GeneratedColumn<int> idProfessor = GeneratedColumn<int>(
    'id_professor',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _idAdminCriadorMeta = const VerificationMeta(
    'idAdminCriador',
  );
  @override
  late final GeneratedColumn<int> idAdminCriador = GeneratedColumn<int>(
    'id_admin_criador',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _idEnderecoMeta = const VerificationMeta(
    'idEndereco',
  );
  @override
  late final GeneratedColumn<int> idEndereco = GeneratedColumn<int>(
    'id_endereco',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _cpfMeta = const VerificationMeta('cpf');
  @override
  late final GeneratedColumn<String> cpf = GeneratedColumn<String>(
    'cpf',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 11,
      maxTextLength: 11,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _senhaHashMeta = const VerificationMeta(
    'senhaHash',
  );
  @override
  late final GeneratedColumn<String> senhaHash = GeneratedColumn<String>(
    'senha_hash',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(maxTextLength: 255),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nomeMeta = const VerificationMeta('nome');
  @override
  late final GeneratedColumn<String> nome = GeneratedColumn<String>(
    'nome',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 150,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _telefoneMeta = const VerificationMeta(
    'telefone',
  );
  @override
  late final GeneratedColumn<String> telefone = GeneratedColumn<String>(
    'telefone',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(maxTextLength: 20),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _emailMeta = const VerificationMeta('email');
  @override
  late final GeneratedColumn<String> email = GeneratedColumn<String>(
    'email',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(maxTextLength: 255),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<bool> status = GeneratedColumn<bool>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("status" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _dataCadastroMeta = const VerificationMeta(
    'dataCadastro',
  );
  @override
  late final GeneratedColumn<PgDate> dataCadastro = GeneratedColumn<PgDate>(
    'data_cadastro',
    aliasedName,
    false,
    type: PgTypes.date,
    requiredDuringInsert: false,
    defaultValue: const CustomExpression<PgDate>('CURRENT_DATE'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    idProfessor,
    idAdminCriador,
    idEndereco,
    cpf,
    senhaHash,
    nome,
    telefone,
    email,
    status,
    dataCadastro,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'professor';
  @override
  VerificationContext validateIntegrity(
    Insertable<ProfessorData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id_professor')) {
      context.handle(
        _idProfessorMeta,
        idProfessor.isAcceptableOrUnknown(
          data['id_professor']!,
          _idProfessorMeta,
        ),
      );
    }
    if (data.containsKey('id_admin_criador')) {
      context.handle(
        _idAdminCriadorMeta,
        idAdminCriador.isAcceptableOrUnknown(
          data['id_admin_criador']!,
          _idAdminCriadorMeta,
        ),
      );
    }
    if (data.containsKey('id_endereco')) {
      context.handle(
        _idEnderecoMeta,
        idEndereco.isAcceptableOrUnknown(data['id_endereco']!, _idEnderecoMeta),
      );
    }
    if (data.containsKey('cpf')) {
      context.handle(
        _cpfMeta,
        cpf.isAcceptableOrUnknown(data['cpf']!, _cpfMeta),
      );
    } else if (isInserting) {
      context.missing(_cpfMeta);
    }
    if (data.containsKey('senha_hash')) {
      context.handle(
        _senhaHashMeta,
        senhaHash.isAcceptableOrUnknown(data['senha_hash']!, _senhaHashMeta),
      );
    } else if (isInserting) {
      context.missing(_senhaHashMeta);
    }
    if (data.containsKey('nome')) {
      context.handle(
        _nomeMeta,
        nome.isAcceptableOrUnknown(data['nome']!, _nomeMeta),
      );
    } else if (isInserting) {
      context.missing(_nomeMeta);
    }
    if (data.containsKey('telefone')) {
      context.handle(
        _telefoneMeta,
        telefone.isAcceptableOrUnknown(data['telefone']!, _telefoneMeta),
      );
    } else if (isInserting) {
      context.missing(_telefoneMeta);
    }
    if (data.containsKey('email')) {
      context.handle(
        _emailMeta,
        email.isAcceptableOrUnknown(data['email']!, _emailMeta),
      );
    } else if (isInserting) {
      context.missing(_emailMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('data_cadastro')) {
      context.handle(
        _dataCadastroMeta,
        dataCadastro.isAcceptableOrUnknown(
          data['data_cadastro']!,
          _dataCadastroMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {idProfessor};
  @override
  ProfessorData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProfessorData(
      idProfessor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id_professor'],
      )!,
      idAdminCriador: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id_admin_criador'],
      ),
      idEndereco: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id_endereco'],
      ),
      cpf: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cpf'],
      )!,
      senhaHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}senha_hash'],
      )!,
      nome: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nome'],
      )!,
      telefone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}telefone'],
      )!,
      email: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}email'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}status'],
      )!,
      dataCadastro: attachedDatabase.typeMapping.read(
        PgTypes.date,
        data['${effectivePrefix}data_cadastro'],
      )!,
    );
  }

  @override
  $ProfessorTable createAlias(String alias) {
    return $ProfessorTable(attachedDatabase, alias);
  }
}

class ProfessorData extends DataClass implements Insertable<ProfessorData> {
  final int idProfessor;
  final int? idAdminCriador;
  final int? idEndereco;
  final String cpf;
  final String senhaHash;
  final String nome;
  final String telefone;
  final String email;
  final bool status;
  final PgDate dataCadastro;
  const ProfessorData({
    required this.idProfessor,
    this.idAdminCriador,
    this.idEndereco,
    required this.cpf,
    required this.senhaHash,
    required this.nome,
    required this.telefone,
    required this.email,
    required this.status,
    required this.dataCadastro,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id_professor'] = Variable<int>(idProfessor);
    if (!nullToAbsent || idAdminCriador != null) {
      map['id_admin_criador'] = Variable<int>(idAdminCriador);
    }
    if (!nullToAbsent || idEndereco != null) {
      map['id_endereco'] = Variable<int>(idEndereco);
    }
    map['cpf'] = Variable<String>(cpf);
    map['senha_hash'] = Variable<String>(senhaHash);
    map['nome'] = Variable<String>(nome);
    map['telefone'] = Variable<String>(telefone);
    map['email'] = Variable<String>(email);
    map['status'] = Variable<bool>(status);
    map['data_cadastro'] = Variable<PgDate>(dataCadastro, PgTypes.date);
    return map;
  }

  ProfessorCompanion toCompanion(bool nullToAbsent) {
    return ProfessorCompanion(
      idProfessor: Value(idProfessor),
      idAdminCriador: idAdminCriador == null && nullToAbsent
          ? const Value.absent()
          : Value(idAdminCriador),
      idEndereco: idEndereco == null && nullToAbsent
          ? const Value.absent()
          : Value(idEndereco),
      cpf: Value(cpf),
      senhaHash: Value(senhaHash),
      nome: Value(nome),
      telefone: Value(telefone),
      email: Value(email),
      status: Value(status),
      dataCadastro: Value(dataCadastro),
    );
  }

  factory ProfessorData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProfessorData(
      idProfessor: serializer.fromJson<int>(json['idProfessor']),
      idAdminCriador: serializer.fromJson<int?>(json['idAdminCriador']),
      idEndereco: serializer.fromJson<int?>(json['idEndereco']),
      cpf: serializer.fromJson<String>(json['cpf']),
      senhaHash: serializer.fromJson<String>(json['senhaHash']),
      nome: serializer.fromJson<String>(json['nome']),
      telefone: serializer.fromJson<String>(json['telefone']),
      email: serializer.fromJson<String>(json['email']),
      status: serializer.fromJson<bool>(json['status']),
      dataCadastro: serializer.fromJson<PgDate>(json['dataCadastro']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'idProfessor': serializer.toJson<int>(idProfessor),
      'idAdminCriador': serializer.toJson<int?>(idAdminCriador),
      'idEndereco': serializer.toJson<int?>(idEndereco),
      'cpf': serializer.toJson<String>(cpf),
      'senhaHash': serializer.toJson<String>(senhaHash),
      'nome': serializer.toJson<String>(nome),
      'telefone': serializer.toJson<String>(telefone),
      'email': serializer.toJson<String>(email),
      'status': serializer.toJson<bool>(status),
      'dataCadastro': serializer.toJson<PgDate>(dataCadastro),
    };
  }

  ProfessorData copyWith({
    int? idProfessor,
    Value<int?> idAdminCriador = const Value.absent(),
    Value<int?> idEndereco = const Value.absent(),
    String? cpf,
    String? senhaHash,
    String? nome,
    String? telefone,
    String? email,
    bool? status,
    PgDate? dataCadastro,
  }) => ProfessorData(
    idProfessor: idProfessor ?? this.idProfessor,
    idAdminCriador: idAdminCriador.present
        ? idAdminCriador.value
        : this.idAdminCriador,
    idEndereco: idEndereco.present ? idEndereco.value : this.idEndereco,
    cpf: cpf ?? this.cpf,
    senhaHash: senhaHash ?? this.senhaHash,
    nome: nome ?? this.nome,
    telefone: telefone ?? this.telefone,
    email: email ?? this.email,
    status: status ?? this.status,
    dataCadastro: dataCadastro ?? this.dataCadastro,
  );
  ProfessorData copyWithCompanion(ProfessorCompanion data) {
    return ProfessorData(
      idProfessor: data.idProfessor.present
          ? data.idProfessor.value
          : this.idProfessor,
      idAdminCriador: data.idAdminCriador.present
          ? data.idAdminCriador.value
          : this.idAdminCriador,
      idEndereco: data.idEndereco.present
          ? data.idEndereco.value
          : this.idEndereco,
      cpf: data.cpf.present ? data.cpf.value : this.cpf,
      senhaHash: data.senhaHash.present ? data.senhaHash.value : this.senhaHash,
      nome: data.nome.present ? data.nome.value : this.nome,
      telefone: data.telefone.present ? data.telefone.value : this.telefone,
      email: data.email.present ? data.email.value : this.email,
      status: data.status.present ? data.status.value : this.status,
      dataCadastro: data.dataCadastro.present
          ? data.dataCadastro.value
          : this.dataCadastro,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProfessorData(')
          ..write('idProfessor: $idProfessor, ')
          ..write('idAdminCriador: $idAdminCriador, ')
          ..write('idEndereco: $idEndereco, ')
          ..write('cpf: $cpf, ')
          ..write('senhaHash: $senhaHash, ')
          ..write('nome: $nome, ')
          ..write('telefone: $telefone, ')
          ..write('email: $email, ')
          ..write('status: $status, ')
          ..write('dataCadastro: $dataCadastro')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    idProfessor,
    idAdminCriador,
    idEndereco,
    cpf,
    senhaHash,
    nome,
    telefone,
    email,
    status,
    dataCadastro,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProfessorData &&
          other.idProfessor == this.idProfessor &&
          other.idAdminCriador == this.idAdminCriador &&
          other.idEndereco == this.idEndereco &&
          other.cpf == this.cpf &&
          other.senhaHash == this.senhaHash &&
          other.nome == this.nome &&
          other.telefone == this.telefone &&
          other.email == this.email &&
          other.status == this.status &&
          other.dataCadastro == this.dataCadastro);
}

class ProfessorCompanion extends UpdateCompanion<ProfessorData> {
  final Value<int> idProfessor;
  final Value<int?> idAdminCriador;
  final Value<int?> idEndereco;
  final Value<String> cpf;
  final Value<String> senhaHash;
  final Value<String> nome;
  final Value<String> telefone;
  final Value<String> email;
  final Value<bool> status;
  final Value<PgDate> dataCadastro;
  const ProfessorCompanion({
    this.idProfessor = const Value.absent(),
    this.idAdminCriador = const Value.absent(),
    this.idEndereco = const Value.absent(),
    this.cpf = const Value.absent(),
    this.senhaHash = const Value.absent(),
    this.nome = const Value.absent(),
    this.telefone = const Value.absent(),
    this.email = const Value.absent(),
    this.status = const Value.absent(),
    this.dataCadastro = const Value.absent(),
  });
  ProfessorCompanion.insert({
    this.idProfessor = const Value.absent(),
    this.idAdminCriador = const Value.absent(),
    this.idEndereco = const Value.absent(),
    required String cpf,
    required String senhaHash,
    required String nome,
    required String telefone,
    required String email,
    this.status = const Value.absent(),
    this.dataCadastro = const Value.absent(),
  }) : cpf = Value(cpf),
       senhaHash = Value(senhaHash),
       nome = Value(nome),
       telefone = Value(telefone),
       email = Value(email);
  static Insertable<ProfessorData> custom({
    Expression<int>? idProfessor,
    Expression<int>? idAdminCriador,
    Expression<int>? idEndereco,
    Expression<String>? cpf,
    Expression<String>? senhaHash,
    Expression<String>? nome,
    Expression<String>? telefone,
    Expression<String>? email,
    Expression<bool>? status,
    Expression<PgDate>? dataCadastro,
  }) {
    return RawValuesInsertable({
      if (idProfessor != null) 'id_professor': idProfessor,
      if (idAdminCriador != null) 'id_admin_criador': idAdminCriador,
      if (idEndereco != null) 'id_endereco': idEndereco,
      if (cpf != null) 'cpf': cpf,
      if (senhaHash != null) 'senha_hash': senhaHash,
      if (nome != null) 'nome': nome,
      if (telefone != null) 'telefone': telefone,
      if (email != null) 'email': email,
      if (status != null) 'status': status,
      if (dataCadastro != null) 'data_cadastro': dataCadastro,
    });
  }

  ProfessorCompanion copyWith({
    Value<int>? idProfessor,
    Value<int?>? idAdminCriador,
    Value<int?>? idEndereco,
    Value<String>? cpf,
    Value<String>? senhaHash,
    Value<String>? nome,
    Value<String>? telefone,
    Value<String>? email,
    Value<bool>? status,
    Value<PgDate>? dataCadastro,
  }) {
    return ProfessorCompanion(
      idProfessor: idProfessor ?? this.idProfessor,
      idAdminCriador: idAdminCriador ?? this.idAdminCriador,
      idEndereco: idEndereco ?? this.idEndereco,
      cpf: cpf ?? this.cpf,
      senhaHash: senhaHash ?? this.senhaHash,
      nome: nome ?? this.nome,
      telefone: telefone ?? this.telefone,
      email: email ?? this.email,
      status: status ?? this.status,
      dataCadastro: dataCadastro ?? this.dataCadastro,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (idProfessor.present) {
      map['id_professor'] = Variable<int>(idProfessor.value);
    }
    if (idAdminCriador.present) {
      map['id_admin_criador'] = Variable<int>(idAdminCriador.value);
    }
    if (idEndereco.present) {
      map['id_endereco'] = Variable<int>(idEndereco.value);
    }
    if (cpf.present) {
      map['cpf'] = Variable<String>(cpf.value);
    }
    if (senhaHash.present) {
      map['senha_hash'] = Variable<String>(senhaHash.value);
    }
    if (nome.present) {
      map['nome'] = Variable<String>(nome.value);
    }
    if (telefone.present) {
      map['telefone'] = Variable<String>(telefone.value);
    }
    if (email.present) {
      map['email'] = Variable<String>(email.value);
    }
    if (status.present) {
      map['status'] = Variable<bool>(status.value);
    }
    if (dataCadastro.present) {
      map['data_cadastro'] = Variable<PgDate>(dataCadastro.value, PgTypes.date);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProfessorCompanion(')
          ..write('idProfessor: $idProfessor, ')
          ..write('idAdminCriador: $idAdminCriador, ')
          ..write('idEndereco: $idEndereco, ')
          ..write('cpf: $cpf, ')
          ..write('senhaHash: $senhaHash, ')
          ..write('nome: $nome, ')
          ..write('telefone: $telefone, ')
          ..write('email: $email, ')
          ..write('status: $status, ')
          ..write('dataCadastro: $dataCadastro')
          ..write(')'))
        .toString();
  }
}

class $EnderecoTable extends Endereco
    with TableInfo<$EnderecoTable, EnderecoData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EnderecoTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idEnderecoMeta = const VerificationMeta(
    'idEndereco',
  );
  @override
  late final GeneratedColumn<int> idEndereco = GeneratedColumn<int>(
    'id_endereco',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _ruaMeta = const VerificationMeta('rua');
  @override
  late final GeneratedColumn<String> rua = GeneratedColumn<String>(
    'rua',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 150,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _numeroMeta = const VerificationMeta('numero');
  @override
  late final GeneratedColumn<String> numero = GeneratedColumn<String>(
    'numero',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 10,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _complementoMeta = const VerificationMeta(
    'complemento',
  );
  @override
  late final GeneratedColumn<String> complemento = GeneratedColumn<String>(
    'complemento',
    aliasedName,
    true,
    additionalChecks: GeneratedColumn.checkTextLength(maxTextLength: 60),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bairroMeta = const VerificationMeta('bairro');
  @override
  late final GeneratedColumn<String> bairro = GeneratedColumn<String>(
    'bairro',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 100,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cidadeMeta = const VerificationMeta('cidade');
  @override
  late final GeneratedColumn<String> cidade = GeneratedColumn<String>(
    'cidade',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 100,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ufMeta = const VerificationMeta('uf');
  @override
  late final GeneratedColumn<String> uf = GeneratedColumn<String>(
    'uf',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 2,
      maxTextLength: 2,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cepMeta = const VerificationMeta('cep');
  @override
  late final GeneratedColumn<String> cep = GeneratedColumn<String>(
    'cep',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 8,
      maxTextLength: 8,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _paisMeta = const VerificationMeta('pais');
  @override
  late final GeneratedColumn<String> pais = GeneratedColumn<String>(
    'pais',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(maxTextLength: 60),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('Brasil'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    idEndereco,
    rua,
    numero,
    complemento,
    bairro,
    cidade,
    uf,
    cep,
    pais,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'endereco';
  @override
  VerificationContext validateIntegrity(
    Insertable<EnderecoData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id_endereco')) {
      context.handle(
        _idEnderecoMeta,
        idEndereco.isAcceptableOrUnknown(data['id_endereco']!, _idEnderecoMeta),
      );
    }
    if (data.containsKey('rua')) {
      context.handle(
        _ruaMeta,
        rua.isAcceptableOrUnknown(data['rua']!, _ruaMeta),
      );
    } else if (isInserting) {
      context.missing(_ruaMeta);
    }
    if (data.containsKey('numero')) {
      context.handle(
        _numeroMeta,
        numero.isAcceptableOrUnknown(data['numero']!, _numeroMeta),
      );
    } else if (isInserting) {
      context.missing(_numeroMeta);
    }
    if (data.containsKey('complemento')) {
      context.handle(
        _complementoMeta,
        complemento.isAcceptableOrUnknown(
          data['complemento']!,
          _complementoMeta,
        ),
      );
    }
    if (data.containsKey('bairro')) {
      context.handle(
        _bairroMeta,
        bairro.isAcceptableOrUnknown(data['bairro']!, _bairroMeta),
      );
    } else if (isInserting) {
      context.missing(_bairroMeta);
    }
    if (data.containsKey('cidade')) {
      context.handle(
        _cidadeMeta,
        cidade.isAcceptableOrUnknown(data['cidade']!, _cidadeMeta),
      );
    } else if (isInserting) {
      context.missing(_cidadeMeta);
    }
    if (data.containsKey('uf')) {
      context.handle(_ufMeta, uf.isAcceptableOrUnknown(data['uf']!, _ufMeta));
    } else if (isInserting) {
      context.missing(_ufMeta);
    }
    if (data.containsKey('cep')) {
      context.handle(
        _cepMeta,
        cep.isAcceptableOrUnknown(data['cep']!, _cepMeta),
      );
    } else if (isInserting) {
      context.missing(_cepMeta);
    }
    if (data.containsKey('pais')) {
      context.handle(
        _paisMeta,
        pais.isAcceptableOrUnknown(data['pais']!, _paisMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {idEndereco};
  @override
  EnderecoData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EnderecoData(
      idEndereco: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id_endereco'],
      )!,
      rua: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rua'],
      )!,
      numero: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}numero'],
      )!,
      complemento: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}complemento'],
      ),
      bairro: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bairro'],
      )!,
      cidade: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cidade'],
      )!,
      uf: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}uf'],
      )!,
      cep: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cep'],
      )!,
      pais: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pais'],
      )!,
    );
  }

  @override
  $EnderecoTable createAlias(String alias) {
    return $EnderecoTable(attachedDatabase, alias);
  }
}

class EnderecoData extends DataClass implements Insertable<EnderecoData> {
  final int idEndereco;
  final String rua;
  final String numero;
  final String? complemento;
  final String bairro;
  final String cidade;
  final String uf;
  final String cep;
  final String pais;
  const EnderecoData({
    required this.idEndereco,
    required this.rua,
    required this.numero,
    this.complemento,
    required this.bairro,
    required this.cidade,
    required this.uf,
    required this.cep,
    required this.pais,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id_endereco'] = Variable<int>(idEndereco);
    map['rua'] = Variable<String>(rua);
    map['numero'] = Variable<String>(numero);
    if (!nullToAbsent || complemento != null) {
      map['complemento'] = Variable<String>(complemento);
    }
    map['bairro'] = Variable<String>(bairro);
    map['cidade'] = Variable<String>(cidade);
    map['uf'] = Variable<String>(uf);
    map['cep'] = Variable<String>(cep);
    map['pais'] = Variable<String>(pais);
    return map;
  }

  EnderecoCompanion toCompanion(bool nullToAbsent) {
    return EnderecoCompanion(
      idEndereco: Value(idEndereco),
      rua: Value(rua),
      numero: Value(numero),
      complemento: complemento == null && nullToAbsent
          ? const Value.absent()
          : Value(complemento),
      bairro: Value(bairro),
      cidade: Value(cidade),
      uf: Value(uf),
      cep: Value(cep),
      pais: Value(pais),
    );
  }

  factory EnderecoData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EnderecoData(
      idEndereco: serializer.fromJson<int>(json['idEndereco']),
      rua: serializer.fromJson<String>(json['rua']),
      numero: serializer.fromJson<String>(json['numero']),
      complemento: serializer.fromJson<String?>(json['complemento']),
      bairro: serializer.fromJson<String>(json['bairro']),
      cidade: serializer.fromJson<String>(json['cidade']),
      uf: serializer.fromJson<String>(json['uf']),
      cep: serializer.fromJson<String>(json['cep']),
      pais: serializer.fromJson<String>(json['pais']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'idEndereco': serializer.toJson<int>(idEndereco),
      'rua': serializer.toJson<String>(rua),
      'numero': serializer.toJson<String>(numero),
      'complemento': serializer.toJson<String?>(complemento),
      'bairro': serializer.toJson<String>(bairro),
      'cidade': serializer.toJson<String>(cidade),
      'uf': serializer.toJson<String>(uf),
      'cep': serializer.toJson<String>(cep),
      'pais': serializer.toJson<String>(pais),
    };
  }

  EnderecoData copyWith({
    int? idEndereco,
    String? rua,
    String? numero,
    Value<String?> complemento = const Value.absent(),
    String? bairro,
    String? cidade,
    String? uf,
    String? cep,
    String? pais,
  }) => EnderecoData(
    idEndereco: idEndereco ?? this.idEndereco,
    rua: rua ?? this.rua,
    numero: numero ?? this.numero,
    complemento: complemento.present ? complemento.value : this.complemento,
    bairro: bairro ?? this.bairro,
    cidade: cidade ?? this.cidade,
    uf: uf ?? this.uf,
    cep: cep ?? this.cep,
    pais: pais ?? this.pais,
  );
  EnderecoData copyWithCompanion(EnderecoCompanion data) {
    return EnderecoData(
      idEndereco: data.idEndereco.present
          ? data.idEndereco.value
          : this.idEndereco,
      rua: data.rua.present ? data.rua.value : this.rua,
      numero: data.numero.present ? data.numero.value : this.numero,
      complemento: data.complemento.present
          ? data.complemento.value
          : this.complemento,
      bairro: data.bairro.present ? data.bairro.value : this.bairro,
      cidade: data.cidade.present ? data.cidade.value : this.cidade,
      uf: data.uf.present ? data.uf.value : this.uf,
      cep: data.cep.present ? data.cep.value : this.cep,
      pais: data.pais.present ? data.pais.value : this.pais,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EnderecoData(')
          ..write('idEndereco: $idEndereco, ')
          ..write('rua: $rua, ')
          ..write('numero: $numero, ')
          ..write('complemento: $complemento, ')
          ..write('bairro: $bairro, ')
          ..write('cidade: $cidade, ')
          ..write('uf: $uf, ')
          ..write('cep: $cep, ')
          ..write('pais: $pais')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    idEndereco,
    rua,
    numero,
    complemento,
    bairro,
    cidade,
    uf,
    cep,
    pais,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EnderecoData &&
          other.idEndereco == this.idEndereco &&
          other.rua == this.rua &&
          other.numero == this.numero &&
          other.complemento == this.complemento &&
          other.bairro == this.bairro &&
          other.cidade == this.cidade &&
          other.uf == this.uf &&
          other.cep == this.cep &&
          other.pais == this.pais);
}

class EnderecoCompanion extends UpdateCompanion<EnderecoData> {
  final Value<int> idEndereco;
  final Value<String> rua;
  final Value<String> numero;
  final Value<String?> complemento;
  final Value<String> bairro;
  final Value<String> cidade;
  final Value<String> uf;
  final Value<String> cep;
  final Value<String> pais;
  const EnderecoCompanion({
    this.idEndereco = const Value.absent(),
    this.rua = const Value.absent(),
    this.numero = const Value.absent(),
    this.complemento = const Value.absent(),
    this.bairro = const Value.absent(),
    this.cidade = const Value.absent(),
    this.uf = const Value.absent(),
    this.cep = const Value.absent(),
    this.pais = const Value.absent(),
  });
  EnderecoCompanion.insert({
    this.idEndereco = const Value.absent(),
    required String rua,
    required String numero,
    this.complemento = const Value.absent(),
    required String bairro,
    required String cidade,
    required String uf,
    required String cep,
    this.pais = const Value.absent(),
  }) : rua = Value(rua),
       numero = Value(numero),
       bairro = Value(bairro),
       cidade = Value(cidade),
       uf = Value(uf),
       cep = Value(cep);
  static Insertable<EnderecoData> custom({
    Expression<int>? idEndereco,
    Expression<String>? rua,
    Expression<String>? numero,
    Expression<String>? complemento,
    Expression<String>? bairro,
    Expression<String>? cidade,
    Expression<String>? uf,
    Expression<String>? cep,
    Expression<String>? pais,
  }) {
    return RawValuesInsertable({
      if (idEndereco != null) 'id_endereco': idEndereco,
      if (rua != null) 'rua': rua,
      if (numero != null) 'numero': numero,
      if (complemento != null) 'complemento': complemento,
      if (bairro != null) 'bairro': bairro,
      if (cidade != null) 'cidade': cidade,
      if (uf != null) 'uf': uf,
      if (cep != null) 'cep': cep,
      if (pais != null) 'pais': pais,
    });
  }

  EnderecoCompanion copyWith({
    Value<int>? idEndereco,
    Value<String>? rua,
    Value<String>? numero,
    Value<String?>? complemento,
    Value<String>? bairro,
    Value<String>? cidade,
    Value<String>? uf,
    Value<String>? cep,
    Value<String>? pais,
  }) {
    return EnderecoCompanion(
      idEndereco: idEndereco ?? this.idEndereco,
      rua: rua ?? this.rua,
      numero: numero ?? this.numero,
      complemento: complemento ?? this.complemento,
      bairro: bairro ?? this.bairro,
      cidade: cidade ?? this.cidade,
      uf: uf ?? this.uf,
      cep: cep ?? this.cep,
      pais: pais ?? this.pais,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (idEndereco.present) {
      map['id_endereco'] = Variable<int>(idEndereco.value);
    }
    if (rua.present) {
      map['rua'] = Variable<String>(rua.value);
    }
    if (numero.present) {
      map['numero'] = Variable<String>(numero.value);
    }
    if (complemento.present) {
      map['complemento'] = Variable<String>(complemento.value);
    }
    if (bairro.present) {
      map['bairro'] = Variable<String>(bairro.value);
    }
    if (cidade.present) {
      map['cidade'] = Variable<String>(cidade.value);
    }
    if (uf.present) {
      map['uf'] = Variable<String>(uf.value);
    }
    if (cep.present) {
      map['cep'] = Variable<String>(cep.value);
    }
    if (pais.present) {
      map['pais'] = Variable<String>(pais.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EnderecoCompanion(')
          ..write('idEndereco: $idEndereco, ')
          ..write('rua: $rua, ')
          ..write('numero: $numero, ')
          ..write('complemento: $complemento, ')
          ..write('bairro: $bairro, ')
          ..write('cidade: $cidade, ')
          ..write('uf: $uf, ')
          ..write('cep: $cep, ')
          ..write('pais: $pais')
          ..write(')'))
        .toString();
  }
}

class $AulaTable extends Aula with TableInfo<$AulaTable, AulaData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AulaTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idAulaMeta = const VerificationMeta('idAula');
  @override
  late final GeneratedColumn<int> idAula = GeneratedColumn<int>(
    'id_aula',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _idAdminCriadorMeta = const VerificationMeta(
    'idAdminCriador',
  );
  @override
  late final GeneratedColumn<int> idAdminCriador = GeneratedColumn<int>(
    'id_admin_criador',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _idProfessorMeta = const VerificationMeta(
    'idProfessor',
  );
  @override
  late final GeneratedColumn<int> idProfessor = GeneratedColumn<int>(
    'id_professor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idCronogramaMeta = const VerificationMeta(
    'idCronograma',
  );
  @override
  late final GeneratedColumn<int> idCronograma = GeneratedColumn<int>(
    'id_cronograma',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dataMeta = const VerificationMeta('data');
  @override
  late final GeneratedColumn<PgDate> data = GeneratedColumn<PgDate>(
    'data',
    aliasedName,
    false,
    type: PgTypes.date,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _horaInicioMeta = const VerificationMeta(
    'horaInicio',
  );
  @override
  late final GeneratedColumn<pg.Time> horaInicio = GeneratedColumn<pg.Time>(
    'hora_inicio',
    aliasedName,
    false,
    type: tipoHoraPg,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _horaFimMeta = const VerificationMeta(
    'horaFim',
  );
  @override
  late final GeneratedColumn<pg.Time> horaFim = GeneratedColumn<pg.Time>(
    'hora_fim',
    aliasedName,
    false,
    type: tipoHoraPg,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tipoMeta = const VerificationMeta('tipo');
  @override
  late final GeneratedColumn<String> tipo = GeneratedColumn<String>(
    'tipo',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(maxTextLength: 20),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoriaMeta = const VerificationMeta(
    'categoria',
  );
  @override
  late final GeneratedColumn<String> categoria = GeneratedColumn<String>(
    'categoria',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(maxTextLength: 40),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _vagasMaximaMeta = const VerificationMeta(
    'vagasMaxima',
  );
  @override
  late final GeneratedColumn<int> vagasMaxima = GeneratedColumn<int>(
    'vagas_maxima',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<bool> status = GeneratedColumn<bool>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("status" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _idProfessorCancelouMeta =
      const VerificationMeta('idProfessorCancelou');
  @override
  late final GeneratedColumn<int> idProfessorCancelou = GeneratedColumn<int>(
    'id_professor_cancelou',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _idAdminCancelouMeta = const VerificationMeta(
    'idAdminCancelou',
  );
  @override
  late final GeneratedColumn<int> idAdminCancelou = GeneratedColumn<int>(
    'id_admin_cancelou',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dataCancelamentoMeta = const VerificationMeta(
    'dataCancelamento',
  );
  @override
  late final GeneratedColumn<PgDateTime> dataCancelamento =
      GeneratedColumn<PgDateTime>(
        'data_cancelamento',
        aliasedName,
        true,
        type: PgTypes.timestampWithTimezone,
        requiredDuringInsert: false,
      );
  @override
  List<GeneratedColumn> get $columns => [
    idAula,
    idAdminCriador,
    idProfessor,
    idCronograma,
    data,
    horaInicio,
    horaFim,
    tipo,
    categoria,
    vagasMaxima,
    status,
    idProfessorCancelou,
    idAdminCancelou,
    dataCancelamento,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'aula';
  @override
  VerificationContext validateIntegrity(
    Insertable<AulaData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id_aula')) {
      context.handle(
        _idAulaMeta,
        idAula.isAcceptableOrUnknown(data['id_aula']!, _idAulaMeta),
      );
    }
    if (data.containsKey('id_admin_criador')) {
      context.handle(
        _idAdminCriadorMeta,
        idAdminCriador.isAcceptableOrUnknown(
          data['id_admin_criador']!,
          _idAdminCriadorMeta,
        ),
      );
    }
    if (data.containsKey('id_professor')) {
      context.handle(
        _idProfessorMeta,
        idProfessor.isAcceptableOrUnknown(
          data['id_professor']!,
          _idProfessorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_idProfessorMeta);
    }
    if (data.containsKey('id_cronograma')) {
      context.handle(
        _idCronogramaMeta,
        idCronograma.isAcceptableOrUnknown(
          data['id_cronograma']!,
          _idCronogramaMeta,
        ),
      );
    }
    if (data.containsKey('data')) {
      context.handle(
        _dataMeta,
        this.data.isAcceptableOrUnknown(data['data']!, _dataMeta),
      );
    } else if (isInserting) {
      context.missing(_dataMeta);
    }
    if (data.containsKey('hora_inicio')) {
      context.handle(
        _horaInicioMeta,
        horaInicio.isAcceptableOrUnknown(data['hora_inicio']!, _horaInicioMeta),
      );
    } else if (isInserting) {
      context.missing(_horaInicioMeta);
    }
    if (data.containsKey('hora_fim')) {
      context.handle(
        _horaFimMeta,
        horaFim.isAcceptableOrUnknown(data['hora_fim']!, _horaFimMeta),
      );
    } else if (isInserting) {
      context.missing(_horaFimMeta);
    }
    if (data.containsKey('tipo')) {
      context.handle(
        _tipoMeta,
        tipo.isAcceptableOrUnknown(data['tipo']!, _tipoMeta),
      );
    } else if (isInserting) {
      context.missing(_tipoMeta);
    }
    if (data.containsKey('categoria')) {
      context.handle(
        _categoriaMeta,
        categoria.isAcceptableOrUnknown(data['categoria']!, _categoriaMeta),
      );
    } else if (isInserting) {
      context.missing(_categoriaMeta);
    }
    if (data.containsKey('vagas_maxima')) {
      context.handle(
        _vagasMaximaMeta,
        vagasMaxima.isAcceptableOrUnknown(
          data['vagas_maxima']!,
          _vagasMaximaMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_vagasMaximaMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('id_professor_cancelou')) {
      context.handle(
        _idProfessorCancelouMeta,
        idProfessorCancelou.isAcceptableOrUnknown(
          data['id_professor_cancelou']!,
          _idProfessorCancelouMeta,
        ),
      );
    }
    if (data.containsKey('id_admin_cancelou')) {
      context.handle(
        _idAdminCancelouMeta,
        idAdminCancelou.isAcceptableOrUnknown(
          data['id_admin_cancelou']!,
          _idAdminCancelouMeta,
        ),
      );
    }
    if (data.containsKey('data_cancelamento')) {
      context.handle(
        _dataCancelamentoMeta,
        dataCancelamento.isAcceptableOrUnknown(
          data['data_cancelamento']!,
          _dataCancelamentoMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {idAula};
  @override
  AulaData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AulaData(
      idAula: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id_aula'],
      )!,
      idAdminCriador: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id_admin_criador'],
      ),
      idProfessor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id_professor'],
      )!,
      idCronograma: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id_cronograma'],
      ),
      data: attachedDatabase.typeMapping.read(
        PgTypes.date,
        data['${effectivePrefix}data'],
      )!,
      horaInicio: attachedDatabase.typeMapping.read(
        tipoHoraPg,
        data['${effectivePrefix}hora_inicio'],
      )!,
      horaFim: attachedDatabase.typeMapping.read(
        tipoHoraPg,
        data['${effectivePrefix}hora_fim'],
      )!,
      tipo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tipo'],
      )!,
      categoria: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}categoria'],
      )!,
      vagasMaxima: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}vagas_maxima'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}status'],
      )!,
      idProfessorCancelou: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id_professor_cancelou'],
      ),
      idAdminCancelou: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id_admin_cancelou'],
      ),
      dataCancelamento: attachedDatabase.typeMapping.read(
        PgTypes.timestampWithTimezone,
        data['${effectivePrefix}data_cancelamento'],
      ),
    );
  }

  @override
  $AulaTable createAlias(String alias) {
    return $AulaTable(attachedDatabase, alias);
  }
}

class AulaData extends DataClass implements Insertable<AulaData> {
  final int idAula;
  final int? idAdminCriador;
  final int idProfessor;

  /// Nulo = aula avulsa.
  final int? idCronograma;
  final PgDate data;
  final pg.Time horaInicio;
  final pg.Time horaFim;
  final String tipo;
  final String categoria;
  final int vagasMaxima;
  final bool status;
  final int? idProfessorCancelou;
  final int? idAdminCancelou;
  final PgDateTime? dataCancelamento;
  const AulaData({
    required this.idAula,
    this.idAdminCriador,
    required this.idProfessor,
    this.idCronograma,
    required this.data,
    required this.horaInicio,
    required this.horaFim,
    required this.tipo,
    required this.categoria,
    required this.vagasMaxima,
    required this.status,
    this.idProfessorCancelou,
    this.idAdminCancelou,
    this.dataCancelamento,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id_aula'] = Variable<int>(idAula);
    if (!nullToAbsent || idAdminCriador != null) {
      map['id_admin_criador'] = Variable<int>(idAdminCriador);
    }
    map['id_professor'] = Variable<int>(idProfessor);
    if (!nullToAbsent || idCronograma != null) {
      map['id_cronograma'] = Variable<int>(idCronograma);
    }
    map['data'] = Variable<PgDate>(data, PgTypes.date);
    map['hora_inicio'] = Variable<pg.Time>(horaInicio, tipoHoraPg);
    map['hora_fim'] = Variable<pg.Time>(horaFim, tipoHoraPg);
    map['tipo'] = Variable<String>(tipo);
    map['categoria'] = Variable<String>(categoria);
    map['vagas_maxima'] = Variable<int>(vagasMaxima);
    map['status'] = Variable<bool>(status);
    if (!nullToAbsent || idProfessorCancelou != null) {
      map['id_professor_cancelou'] = Variable<int>(idProfessorCancelou);
    }
    if (!nullToAbsent || idAdminCancelou != null) {
      map['id_admin_cancelou'] = Variable<int>(idAdminCancelou);
    }
    if (!nullToAbsent || dataCancelamento != null) {
      map['data_cancelamento'] = Variable<PgDateTime>(
        dataCancelamento,
        PgTypes.timestampWithTimezone,
      );
    }
    return map;
  }

  AulaCompanion toCompanion(bool nullToAbsent) {
    return AulaCompanion(
      idAula: Value(idAula),
      idAdminCriador: idAdminCriador == null && nullToAbsent
          ? const Value.absent()
          : Value(idAdminCriador),
      idProfessor: Value(idProfessor),
      idCronograma: idCronograma == null && nullToAbsent
          ? const Value.absent()
          : Value(idCronograma),
      data: Value(data),
      horaInicio: Value(horaInicio),
      horaFim: Value(horaFim),
      tipo: Value(tipo),
      categoria: Value(categoria),
      vagasMaxima: Value(vagasMaxima),
      status: Value(status),
      idProfessorCancelou: idProfessorCancelou == null && nullToAbsent
          ? const Value.absent()
          : Value(idProfessorCancelou),
      idAdminCancelou: idAdminCancelou == null && nullToAbsent
          ? const Value.absent()
          : Value(idAdminCancelou),
      dataCancelamento: dataCancelamento == null && nullToAbsent
          ? const Value.absent()
          : Value(dataCancelamento),
    );
  }

  factory AulaData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AulaData(
      idAula: serializer.fromJson<int>(json['idAula']),
      idAdminCriador: serializer.fromJson<int?>(json['idAdminCriador']),
      idProfessor: serializer.fromJson<int>(json['idProfessor']),
      idCronograma: serializer.fromJson<int?>(json['idCronograma']),
      data: serializer.fromJson<PgDate>(json['data']),
      horaInicio: serializer.fromJson<pg.Time>(json['horaInicio']),
      horaFim: serializer.fromJson<pg.Time>(json['horaFim']),
      tipo: serializer.fromJson<String>(json['tipo']),
      categoria: serializer.fromJson<String>(json['categoria']),
      vagasMaxima: serializer.fromJson<int>(json['vagasMaxima']),
      status: serializer.fromJson<bool>(json['status']),
      idProfessorCancelou: serializer.fromJson<int?>(
        json['idProfessorCancelou'],
      ),
      idAdminCancelou: serializer.fromJson<int?>(json['idAdminCancelou']),
      dataCancelamento: serializer.fromJson<PgDateTime?>(
        json['dataCancelamento'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'idAula': serializer.toJson<int>(idAula),
      'idAdminCriador': serializer.toJson<int?>(idAdminCriador),
      'idProfessor': serializer.toJson<int>(idProfessor),
      'idCronograma': serializer.toJson<int?>(idCronograma),
      'data': serializer.toJson<PgDate>(data),
      'horaInicio': serializer.toJson<pg.Time>(horaInicio),
      'horaFim': serializer.toJson<pg.Time>(horaFim),
      'tipo': serializer.toJson<String>(tipo),
      'categoria': serializer.toJson<String>(categoria),
      'vagasMaxima': serializer.toJson<int>(vagasMaxima),
      'status': serializer.toJson<bool>(status),
      'idProfessorCancelou': serializer.toJson<int?>(idProfessorCancelou),
      'idAdminCancelou': serializer.toJson<int?>(idAdminCancelou),
      'dataCancelamento': serializer.toJson<PgDateTime?>(dataCancelamento),
    };
  }

  AulaData copyWith({
    int? idAula,
    Value<int?> idAdminCriador = const Value.absent(),
    int? idProfessor,
    Value<int?> idCronograma = const Value.absent(),
    PgDate? data,
    pg.Time? horaInicio,
    pg.Time? horaFim,
    String? tipo,
    String? categoria,
    int? vagasMaxima,
    bool? status,
    Value<int?> idProfessorCancelou = const Value.absent(),
    Value<int?> idAdminCancelou = const Value.absent(),
    Value<PgDateTime?> dataCancelamento = const Value.absent(),
  }) => AulaData(
    idAula: idAula ?? this.idAula,
    idAdminCriador: idAdminCriador.present
        ? idAdminCriador.value
        : this.idAdminCriador,
    idProfessor: idProfessor ?? this.idProfessor,
    idCronograma: idCronograma.present ? idCronograma.value : this.idCronograma,
    data: data ?? this.data,
    horaInicio: horaInicio ?? this.horaInicio,
    horaFim: horaFim ?? this.horaFim,
    tipo: tipo ?? this.tipo,
    categoria: categoria ?? this.categoria,
    vagasMaxima: vagasMaxima ?? this.vagasMaxima,
    status: status ?? this.status,
    idProfessorCancelou: idProfessorCancelou.present
        ? idProfessorCancelou.value
        : this.idProfessorCancelou,
    idAdminCancelou: idAdminCancelou.present
        ? idAdminCancelou.value
        : this.idAdminCancelou,
    dataCancelamento: dataCancelamento.present
        ? dataCancelamento.value
        : this.dataCancelamento,
  );
  AulaData copyWithCompanion(AulaCompanion data) {
    return AulaData(
      idAula: data.idAula.present ? data.idAula.value : this.idAula,
      idAdminCriador: data.idAdminCriador.present
          ? data.idAdminCriador.value
          : this.idAdminCriador,
      idProfessor: data.idProfessor.present
          ? data.idProfessor.value
          : this.idProfessor,
      idCronograma: data.idCronograma.present
          ? data.idCronograma.value
          : this.idCronograma,
      data: data.data.present ? data.data.value : this.data,
      horaInicio: data.horaInicio.present
          ? data.horaInicio.value
          : this.horaInicio,
      horaFim: data.horaFim.present ? data.horaFim.value : this.horaFim,
      tipo: data.tipo.present ? data.tipo.value : this.tipo,
      categoria: data.categoria.present ? data.categoria.value : this.categoria,
      vagasMaxima: data.vagasMaxima.present
          ? data.vagasMaxima.value
          : this.vagasMaxima,
      status: data.status.present ? data.status.value : this.status,
      idProfessorCancelou: data.idProfessorCancelou.present
          ? data.idProfessorCancelou.value
          : this.idProfessorCancelou,
      idAdminCancelou: data.idAdminCancelou.present
          ? data.idAdminCancelou.value
          : this.idAdminCancelou,
      dataCancelamento: data.dataCancelamento.present
          ? data.dataCancelamento.value
          : this.dataCancelamento,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AulaData(')
          ..write('idAula: $idAula, ')
          ..write('idAdminCriador: $idAdminCriador, ')
          ..write('idProfessor: $idProfessor, ')
          ..write('idCronograma: $idCronograma, ')
          ..write('data: $data, ')
          ..write('horaInicio: $horaInicio, ')
          ..write('horaFim: $horaFim, ')
          ..write('tipo: $tipo, ')
          ..write('categoria: $categoria, ')
          ..write('vagasMaxima: $vagasMaxima, ')
          ..write('status: $status, ')
          ..write('idProfessorCancelou: $idProfessorCancelou, ')
          ..write('idAdminCancelou: $idAdminCancelou, ')
          ..write('dataCancelamento: $dataCancelamento')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    idAula,
    idAdminCriador,
    idProfessor,
    idCronograma,
    data,
    horaInicio,
    horaFim,
    tipo,
    categoria,
    vagasMaxima,
    status,
    idProfessorCancelou,
    idAdminCancelou,
    dataCancelamento,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AulaData &&
          other.idAula == this.idAula &&
          other.idAdminCriador == this.idAdminCriador &&
          other.idProfessor == this.idProfessor &&
          other.idCronograma == this.idCronograma &&
          other.data == this.data &&
          other.horaInicio == this.horaInicio &&
          other.horaFim == this.horaFim &&
          other.tipo == this.tipo &&
          other.categoria == this.categoria &&
          other.vagasMaxima == this.vagasMaxima &&
          other.status == this.status &&
          other.idProfessorCancelou == this.idProfessorCancelou &&
          other.idAdminCancelou == this.idAdminCancelou &&
          other.dataCancelamento == this.dataCancelamento);
}

class AulaCompanion extends UpdateCompanion<AulaData> {
  final Value<int> idAula;
  final Value<int?> idAdminCriador;
  final Value<int> idProfessor;
  final Value<int?> idCronograma;
  final Value<PgDate> data;
  final Value<pg.Time> horaInicio;
  final Value<pg.Time> horaFim;
  final Value<String> tipo;
  final Value<String> categoria;
  final Value<int> vagasMaxima;
  final Value<bool> status;
  final Value<int?> idProfessorCancelou;
  final Value<int?> idAdminCancelou;
  final Value<PgDateTime?> dataCancelamento;
  const AulaCompanion({
    this.idAula = const Value.absent(),
    this.idAdminCriador = const Value.absent(),
    this.idProfessor = const Value.absent(),
    this.idCronograma = const Value.absent(),
    this.data = const Value.absent(),
    this.horaInicio = const Value.absent(),
    this.horaFim = const Value.absent(),
    this.tipo = const Value.absent(),
    this.categoria = const Value.absent(),
    this.vagasMaxima = const Value.absent(),
    this.status = const Value.absent(),
    this.idProfessorCancelou = const Value.absent(),
    this.idAdminCancelou = const Value.absent(),
    this.dataCancelamento = const Value.absent(),
  });
  AulaCompanion.insert({
    this.idAula = const Value.absent(),
    this.idAdminCriador = const Value.absent(),
    required int idProfessor,
    this.idCronograma = const Value.absent(),
    required PgDate data,
    required pg.Time horaInicio,
    required pg.Time horaFim,
    required String tipo,
    required String categoria,
    required int vagasMaxima,
    this.status = const Value.absent(),
    this.idProfessorCancelou = const Value.absent(),
    this.idAdminCancelou = const Value.absent(),
    this.dataCancelamento = const Value.absent(),
  }) : idProfessor = Value(idProfessor),
       data = Value(data),
       horaInicio = Value(horaInicio),
       horaFim = Value(horaFim),
       tipo = Value(tipo),
       categoria = Value(categoria),
       vagasMaxima = Value(vagasMaxima);
  static Insertable<AulaData> custom({
    Expression<int>? idAula,
    Expression<int>? idAdminCriador,
    Expression<int>? idProfessor,
    Expression<int>? idCronograma,
    Expression<PgDate>? data,
    Expression<pg.Time>? horaInicio,
    Expression<pg.Time>? horaFim,
    Expression<String>? tipo,
    Expression<String>? categoria,
    Expression<int>? vagasMaxima,
    Expression<bool>? status,
    Expression<int>? idProfessorCancelou,
    Expression<int>? idAdminCancelou,
    Expression<PgDateTime>? dataCancelamento,
  }) {
    return RawValuesInsertable({
      if (idAula != null) 'id_aula': idAula,
      if (idAdminCriador != null) 'id_admin_criador': idAdminCriador,
      if (idProfessor != null) 'id_professor': idProfessor,
      if (idCronograma != null) 'id_cronograma': idCronograma,
      if (data != null) 'data': data,
      if (horaInicio != null) 'hora_inicio': horaInicio,
      if (horaFim != null) 'hora_fim': horaFim,
      if (tipo != null) 'tipo': tipo,
      if (categoria != null) 'categoria': categoria,
      if (vagasMaxima != null) 'vagas_maxima': vagasMaxima,
      if (status != null) 'status': status,
      if (idProfessorCancelou != null)
        'id_professor_cancelou': idProfessorCancelou,
      if (idAdminCancelou != null) 'id_admin_cancelou': idAdminCancelou,
      if (dataCancelamento != null) 'data_cancelamento': dataCancelamento,
    });
  }

  AulaCompanion copyWith({
    Value<int>? idAula,
    Value<int?>? idAdminCriador,
    Value<int>? idProfessor,
    Value<int?>? idCronograma,
    Value<PgDate>? data,
    Value<pg.Time>? horaInicio,
    Value<pg.Time>? horaFim,
    Value<String>? tipo,
    Value<String>? categoria,
    Value<int>? vagasMaxima,
    Value<bool>? status,
    Value<int?>? idProfessorCancelou,
    Value<int?>? idAdminCancelou,
    Value<PgDateTime?>? dataCancelamento,
  }) {
    return AulaCompanion(
      idAula: idAula ?? this.idAula,
      idAdminCriador: idAdminCriador ?? this.idAdminCriador,
      idProfessor: idProfessor ?? this.idProfessor,
      idCronograma: idCronograma ?? this.idCronograma,
      data: data ?? this.data,
      horaInicio: horaInicio ?? this.horaInicio,
      horaFim: horaFim ?? this.horaFim,
      tipo: tipo ?? this.tipo,
      categoria: categoria ?? this.categoria,
      vagasMaxima: vagasMaxima ?? this.vagasMaxima,
      status: status ?? this.status,
      idProfessorCancelou: idProfessorCancelou ?? this.idProfessorCancelou,
      idAdminCancelou: idAdminCancelou ?? this.idAdminCancelou,
      dataCancelamento: dataCancelamento ?? this.dataCancelamento,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (idAula.present) {
      map['id_aula'] = Variable<int>(idAula.value);
    }
    if (idAdminCriador.present) {
      map['id_admin_criador'] = Variable<int>(idAdminCriador.value);
    }
    if (idProfessor.present) {
      map['id_professor'] = Variable<int>(idProfessor.value);
    }
    if (idCronograma.present) {
      map['id_cronograma'] = Variable<int>(idCronograma.value);
    }
    if (data.present) {
      map['data'] = Variable<PgDate>(data.value, PgTypes.date);
    }
    if (horaInicio.present) {
      map['hora_inicio'] = Variable<pg.Time>(horaInicio.value, tipoHoraPg);
    }
    if (horaFim.present) {
      map['hora_fim'] = Variable<pg.Time>(horaFim.value, tipoHoraPg);
    }
    if (tipo.present) {
      map['tipo'] = Variable<String>(tipo.value);
    }
    if (categoria.present) {
      map['categoria'] = Variable<String>(categoria.value);
    }
    if (vagasMaxima.present) {
      map['vagas_maxima'] = Variable<int>(vagasMaxima.value);
    }
    if (status.present) {
      map['status'] = Variable<bool>(status.value);
    }
    if (idProfessorCancelou.present) {
      map['id_professor_cancelou'] = Variable<int>(idProfessorCancelou.value);
    }
    if (idAdminCancelou.present) {
      map['id_admin_cancelou'] = Variable<int>(idAdminCancelou.value);
    }
    if (dataCancelamento.present) {
      map['data_cancelamento'] = Variable<PgDateTime>(
        dataCancelamento.value,
        PgTypes.timestampWithTimezone,
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AulaCompanion(')
          ..write('idAula: $idAula, ')
          ..write('idAdminCriador: $idAdminCriador, ')
          ..write('idProfessor: $idProfessor, ')
          ..write('idCronograma: $idCronograma, ')
          ..write('data: $data, ')
          ..write('horaInicio: $horaInicio, ')
          ..write('horaFim: $horaFim, ')
          ..write('tipo: $tipo, ')
          ..write('categoria: $categoria, ')
          ..write('vagasMaxima: $vagasMaxima, ')
          ..write('status: $status, ')
          ..write('idProfessorCancelou: $idProfessorCancelou, ')
          ..write('idAdminCancelou: $idAdminCancelou, ')
          ..write('dataCancelamento: $dataCancelamento')
          ..write(')'))
        .toString();
  }
}

class $AgendamentoTable extends Agendamento
    with TableInfo<$AgendamentoTable, AgendamentoData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AgendamentoTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idAgendamentoMeta = const VerificationMeta(
    'idAgendamento',
  );
  @override
  late final GeneratedColumn<int> idAgendamento = GeneratedColumn<int>(
    'id_agendamento',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _idAlunoMeta = const VerificationMeta(
    'idAluno',
  );
  @override
  late final GeneratedColumn<int> idAluno = GeneratedColumn<int>(
    'id_aluno',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idAulaMeta = const VerificationMeta('idAula');
  @override
  late final GeneratedColumn<int> idAula = GeneratedColumn<int>(
    'id_aula',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dataAgendamentoMeta = const VerificationMeta(
    'dataAgendamento',
  );
  @override
  late final GeneratedColumn<PgDate> dataAgendamento = GeneratedColumn<PgDate>(
    'data_agendamento',
    aliasedName,
    false,
    type: PgTypes.date,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(maxTextLength: 15),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('agendado'),
  );
  static const VerificationMeta _dataPresencaMeta = const VerificationMeta(
    'dataPresenca',
  );
  @override
  late final GeneratedColumn<PgDateTime> dataPresenca =
      GeneratedColumn<PgDateTime>(
        'data_presenca',
        aliasedName,
        true,
        type: PgTypes.timestampWithTimezone,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _dataCancelamentoMeta = const VerificationMeta(
    'dataCancelamento',
  );
  @override
  late final GeneratedColumn<PgDateTime> dataCancelamento =
      GeneratedColumn<PgDateTime>(
        'data_cancelamento',
        aliasedName,
        true,
        type: PgTypes.timestampWithTimezone,
        requiredDuringInsert: false,
      );
  @override
  List<GeneratedColumn> get $columns => [
    idAgendamento,
    idAluno,
    idAula,
    dataAgendamento,
    status,
    dataPresenca,
    dataCancelamento,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'agendamento';
  @override
  VerificationContext validateIntegrity(
    Insertable<AgendamentoData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id_agendamento')) {
      context.handle(
        _idAgendamentoMeta,
        idAgendamento.isAcceptableOrUnknown(
          data['id_agendamento']!,
          _idAgendamentoMeta,
        ),
      );
    }
    if (data.containsKey('id_aluno')) {
      context.handle(
        _idAlunoMeta,
        idAluno.isAcceptableOrUnknown(data['id_aluno']!, _idAlunoMeta),
      );
    } else if (isInserting) {
      context.missing(_idAlunoMeta);
    }
    if (data.containsKey('id_aula')) {
      context.handle(
        _idAulaMeta,
        idAula.isAcceptableOrUnknown(data['id_aula']!, _idAulaMeta),
      );
    } else if (isInserting) {
      context.missing(_idAulaMeta);
    }
    if (data.containsKey('data_agendamento')) {
      context.handle(
        _dataAgendamentoMeta,
        dataAgendamento.isAcceptableOrUnknown(
          data['data_agendamento']!,
          _dataAgendamentoMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_dataAgendamentoMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('data_presenca')) {
      context.handle(
        _dataPresencaMeta,
        dataPresenca.isAcceptableOrUnknown(
          data['data_presenca']!,
          _dataPresencaMeta,
        ),
      );
    }
    if (data.containsKey('data_cancelamento')) {
      context.handle(
        _dataCancelamentoMeta,
        dataCancelamento.isAcceptableOrUnknown(
          data['data_cancelamento']!,
          _dataCancelamentoMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {idAgendamento};
  @override
  AgendamentoData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AgendamentoData(
      idAgendamento: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id_agendamento'],
      )!,
      idAluno: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id_aluno'],
      )!,
      idAula: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id_aula'],
      )!,
      dataAgendamento: attachedDatabase.typeMapping.read(
        PgTypes.date,
        data['${effectivePrefix}data_agendamento'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      dataPresenca: attachedDatabase.typeMapping.read(
        PgTypes.timestampWithTimezone,
        data['${effectivePrefix}data_presenca'],
      ),
      dataCancelamento: attachedDatabase.typeMapping.read(
        PgTypes.timestampWithTimezone,
        data['${effectivePrefix}data_cancelamento'],
      ),
    );
  }

  @override
  $AgendamentoTable createAlias(String alias) {
    return $AgendamentoTable(attachedDatabase, alias);
  }
}

class AgendamentoData extends DataClass implements Insertable<AgendamentoData> {
  final int idAgendamento;
  final int idAluno;
  final int idAula;
  final PgDate dataAgendamento;
  final String status;
  final PgDateTime? dataPresenca;
  final PgDateTime? dataCancelamento;
  const AgendamentoData({
    required this.idAgendamento,
    required this.idAluno,
    required this.idAula,
    required this.dataAgendamento,
    required this.status,
    this.dataPresenca,
    this.dataCancelamento,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id_agendamento'] = Variable<int>(idAgendamento);
    map['id_aluno'] = Variable<int>(idAluno);
    map['id_aula'] = Variable<int>(idAula);
    map['data_agendamento'] = Variable<PgDate>(dataAgendamento, PgTypes.date);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || dataPresenca != null) {
      map['data_presenca'] = Variable<PgDateTime>(
        dataPresenca,
        PgTypes.timestampWithTimezone,
      );
    }
    if (!nullToAbsent || dataCancelamento != null) {
      map['data_cancelamento'] = Variable<PgDateTime>(
        dataCancelamento,
        PgTypes.timestampWithTimezone,
      );
    }
    return map;
  }

  AgendamentoCompanion toCompanion(bool nullToAbsent) {
    return AgendamentoCompanion(
      idAgendamento: Value(idAgendamento),
      idAluno: Value(idAluno),
      idAula: Value(idAula),
      dataAgendamento: Value(dataAgendamento),
      status: Value(status),
      dataPresenca: dataPresenca == null && nullToAbsent
          ? const Value.absent()
          : Value(dataPresenca),
      dataCancelamento: dataCancelamento == null && nullToAbsent
          ? const Value.absent()
          : Value(dataCancelamento),
    );
  }

  factory AgendamentoData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AgendamentoData(
      idAgendamento: serializer.fromJson<int>(json['idAgendamento']),
      idAluno: serializer.fromJson<int>(json['idAluno']),
      idAula: serializer.fromJson<int>(json['idAula']),
      dataAgendamento: serializer.fromJson<PgDate>(json['dataAgendamento']),
      status: serializer.fromJson<String>(json['status']),
      dataPresenca: serializer.fromJson<PgDateTime?>(json['dataPresenca']),
      dataCancelamento: serializer.fromJson<PgDateTime?>(
        json['dataCancelamento'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'idAgendamento': serializer.toJson<int>(idAgendamento),
      'idAluno': serializer.toJson<int>(idAluno),
      'idAula': serializer.toJson<int>(idAula),
      'dataAgendamento': serializer.toJson<PgDate>(dataAgendamento),
      'status': serializer.toJson<String>(status),
      'dataPresenca': serializer.toJson<PgDateTime?>(dataPresenca),
      'dataCancelamento': serializer.toJson<PgDateTime?>(dataCancelamento),
    };
  }

  AgendamentoData copyWith({
    int? idAgendamento,
    int? idAluno,
    int? idAula,
    PgDate? dataAgendamento,
    String? status,
    Value<PgDateTime?> dataPresenca = const Value.absent(),
    Value<PgDateTime?> dataCancelamento = const Value.absent(),
  }) => AgendamentoData(
    idAgendamento: idAgendamento ?? this.idAgendamento,
    idAluno: idAluno ?? this.idAluno,
    idAula: idAula ?? this.idAula,
    dataAgendamento: dataAgendamento ?? this.dataAgendamento,
    status: status ?? this.status,
    dataPresenca: dataPresenca.present ? dataPresenca.value : this.dataPresenca,
    dataCancelamento: dataCancelamento.present
        ? dataCancelamento.value
        : this.dataCancelamento,
  );
  AgendamentoData copyWithCompanion(AgendamentoCompanion data) {
    return AgendamentoData(
      idAgendamento: data.idAgendamento.present
          ? data.idAgendamento.value
          : this.idAgendamento,
      idAluno: data.idAluno.present ? data.idAluno.value : this.idAluno,
      idAula: data.idAula.present ? data.idAula.value : this.idAula,
      dataAgendamento: data.dataAgendamento.present
          ? data.dataAgendamento.value
          : this.dataAgendamento,
      status: data.status.present ? data.status.value : this.status,
      dataPresenca: data.dataPresenca.present
          ? data.dataPresenca.value
          : this.dataPresenca,
      dataCancelamento: data.dataCancelamento.present
          ? data.dataCancelamento.value
          : this.dataCancelamento,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AgendamentoData(')
          ..write('idAgendamento: $idAgendamento, ')
          ..write('idAluno: $idAluno, ')
          ..write('idAula: $idAula, ')
          ..write('dataAgendamento: $dataAgendamento, ')
          ..write('status: $status, ')
          ..write('dataPresenca: $dataPresenca, ')
          ..write('dataCancelamento: $dataCancelamento')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    idAgendamento,
    idAluno,
    idAula,
    dataAgendamento,
    status,
    dataPresenca,
    dataCancelamento,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AgendamentoData &&
          other.idAgendamento == this.idAgendamento &&
          other.idAluno == this.idAluno &&
          other.idAula == this.idAula &&
          other.dataAgendamento == this.dataAgendamento &&
          other.status == this.status &&
          other.dataPresenca == this.dataPresenca &&
          other.dataCancelamento == this.dataCancelamento);
}

class AgendamentoCompanion extends UpdateCompanion<AgendamentoData> {
  final Value<int> idAgendamento;
  final Value<int> idAluno;
  final Value<int> idAula;
  final Value<PgDate> dataAgendamento;
  final Value<String> status;
  final Value<PgDateTime?> dataPresenca;
  final Value<PgDateTime?> dataCancelamento;
  const AgendamentoCompanion({
    this.idAgendamento = const Value.absent(),
    this.idAluno = const Value.absent(),
    this.idAula = const Value.absent(),
    this.dataAgendamento = const Value.absent(),
    this.status = const Value.absent(),
    this.dataPresenca = const Value.absent(),
    this.dataCancelamento = const Value.absent(),
  });
  AgendamentoCompanion.insert({
    this.idAgendamento = const Value.absent(),
    required int idAluno,
    required int idAula,
    required PgDate dataAgendamento,
    this.status = const Value.absent(),
    this.dataPresenca = const Value.absent(),
    this.dataCancelamento = const Value.absent(),
  }) : idAluno = Value(idAluno),
       idAula = Value(idAula),
       dataAgendamento = Value(dataAgendamento);
  static Insertable<AgendamentoData> custom({
    Expression<int>? idAgendamento,
    Expression<int>? idAluno,
    Expression<int>? idAula,
    Expression<PgDate>? dataAgendamento,
    Expression<String>? status,
    Expression<PgDateTime>? dataPresenca,
    Expression<PgDateTime>? dataCancelamento,
  }) {
    return RawValuesInsertable({
      if (idAgendamento != null) 'id_agendamento': idAgendamento,
      if (idAluno != null) 'id_aluno': idAluno,
      if (idAula != null) 'id_aula': idAula,
      if (dataAgendamento != null) 'data_agendamento': dataAgendamento,
      if (status != null) 'status': status,
      if (dataPresenca != null) 'data_presenca': dataPresenca,
      if (dataCancelamento != null) 'data_cancelamento': dataCancelamento,
    });
  }

  AgendamentoCompanion copyWith({
    Value<int>? idAgendamento,
    Value<int>? idAluno,
    Value<int>? idAula,
    Value<PgDate>? dataAgendamento,
    Value<String>? status,
    Value<PgDateTime?>? dataPresenca,
    Value<PgDateTime?>? dataCancelamento,
  }) {
    return AgendamentoCompanion(
      idAgendamento: idAgendamento ?? this.idAgendamento,
      idAluno: idAluno ?? this.idAluno,
      idAula: idAula ?? this.idAula,
      dataAgendamento: dataAgendamento ?? this.dataAgendamento,
      status: status ?? this.status,
      dataPresenca: dataPresenca ?? this.dataPresenca,
      dataCancelamento: dataCancelamento ?? this.dataCancelamento,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (idAgendamento.present) {
      map['id_agendamento'] = Variable<int>(idAgendamento.value);
    }
    if (idAluno.present) {
      map['id_aluno'] = Variable<int>(idAluno.value);
    }
    if (idAula.present) {
      map['id_aula'] = Variable<int>(idAula.value);
    }
    if (dataAgendamento.present) {
      map['data_agendamento'] = Variable<PgDate>(
        dataAgendamento.value,
        PgTypes.date,
      );
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (dataPresenca.present) {
      map['data_presenca'] = Variable<PgDateTime>(
        dataPresenca.value,
        PgTypes.timestampWithTimezone,
      );
    }
    if (dataCancelamento.present) {
      map['data_cancelamento'] = Variable<PgDateTime>(
        dataCancelamento.value,
        PgTypes.timestampWithTimezone,
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AgendamentoCompanion(')
          ..write('idAgendamento: $idAgendamento, ')
          ..write('idAluno: $idAluno, ')
          ..write('idAula: $idAula, ')
          ..write('dataAgendamento: $dataAgendamento, ')
          ..write('status: $status, ')
          ..write('dataPresenca: $dataPresenca, ')
          ..write('dataCancelamento: $dataCancelamento')
          ..write(')'))
        .toString();
  }
}

class $ExercicioTable extends Exercicio
    with TableInfo<$ExercicioTable, ExercicioData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ExercicioTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idExercicioMeta = const VerificationMeta(
    'idExercicio',
  );
  @override
  late final GeneratedColumn<int> idExercicio = GeneratedColumn<int>(
    'id_exercicio',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _idAdminCriadorMeta = const VerificationMeta(
    'idAdminCriador',
  );
  @override
  late final GeneratedColumn<int> idAdminCriador = GeneratedColumn<int>(
    'id_admin_criador',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nomeMeta = const VerificationMeta('nome');
  @override
  late final GeneratedColumn<String> nome = GeneratedColumn<String>(
    'nome',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 120,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _instrucoesMeta = const VerificationMeta(
    'instrucoes',
  );
  @override
  late final GeneratedColumn<String> instrucoes = GeneratedColumn<String>(
    'instrucoes',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descricaoMeta = const VerificationMeta(
    'descricao',
  );
  @override
  late final GeneratedColumn<String> descricao = GeneratedColumn<String>(
    'descricao',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dificuldadeMeta = const VerificationMeta(
    'dificuldade',
  );
  @override
  late final GeneratedColumn<String> dificuldade = GeneratedColumn<String>(
    'dificuldade',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(maxTextLength: 15),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('iniciante'),
  );
  static const VerificationMeta _tipoMeta = const VerificationMeta('tipo');
  @override
  late final GeneratedColumn<String> tipo = GeneratedColumn<String>(
    'tipo',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(maxTextLength: 15),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('musculacao'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    idExercicio,
    idAdminCriador,
    nome,
    instrucoes,
    descricao,
    dificuldade,
    tipo,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'exercicio';
  @override
  VerificationContext validateIntegrity(
    Insertable<ExercicioData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id_exercicio')) {
      context.handle(
        _idExercicioMeta,
        idExercicio.isAcceptableOrUnknown(
          data['id_exercicio']!,
          _idExercicioMeta,
        ),
      );
    }
    if (data.containsKey('id_admin_criador')) {
      context.handle(
        _idAdminCriadorMeta,
        idAdminCriador.isAcceptableOrUnknown(
          data['id_admin_criador']!,
          _idAdminCriadorMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_idAdminCriadorMeta);
    }
    if (data.containsKey('nome')) {
      context.handle(
        _nomeMeta,
        nome.isAcceptableOrUnknown(data['nome']!, _nomeMeta),
      );
    } else if (isInserting) {
      context.missing(_nomeMeta);
    }
    if (data.containsKey('instrucoes')) {
      context.handle(
        _instrucoesMeta,
        instrucoes.isAcceptableOrUnknown(data['instrucoes']!, _instrucoesMeta),
      );
    } else if (isInserting) {
      context.missing(_instrucoesMeta);
    }
    if (data.containsKey('descricao')) {
      context.handle(
        _descricaoMeta,
        descricao.isAcceptableOrUnknown(data['descricao']!, _descricaoMeta),
      );
    }
    if (data.containsKey('dificuldade')) {
      context.handle(
        _dificuldadeMeta,
        dificuldade.isAcceptableOrUnknown(
          data['dificuldade']!,
          _dificuldadeMeta,
        ),
      );
    }
    if (data.containsKey('tipo')) {
      context.handle(
        _tipoMeta,
        tipo.isAcceptableOrUnknown(data['tipo']!, _tipoMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {idExercicio};
  @override
  ExercicioData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ExercicioData(
      idExercicio: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id_exercicio'],
      )!,
      idAdminCriador: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id_admin_criador'],
      )!,
      nome: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nome'],
      )!,
      instrucoes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}instrucoes'],
      )!,
      descricao: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}descricao'],
      ),
      dificuldade: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dificuldade'],
      )!,
      tipo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tipo'],
      )!,
    );
  }

  @override
  $ExercicioTable createAlias(String alias) {
    return $ExercicioTable(attachedDatabase, alias);
  }
}

class ExercicioData extends DataClass implements Insertable<ExercicioData> {
  final int idExercicio;
  final int idAdminCriador;
  final String nome;
  final String instrucoes;
  final String? descricao;
  final String dificuldade;
  final String tipo;
  const ExercicioData({
    required this.idExercicio,
    required this.idAdminCriador,
    required this.nome,
    required this.instrucoes,
    this.descricao,
    required this.dificuldade,
    required this.tipo,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id_exercicio'] = Variable<int>(idExercicio);
    map['id_admin_criador'] = Variable<int>(idAdminCriador);
    map['nome'] = Variable<String>(nome);
    map['instrucoes'] = Variable<String>(instrucoes);
    if (!nullToAbsent || descricao != null) {
      map['descricao'] = Variable<String>(descricao);
    }
    map['dificuldade'] = Variable<String>(dificuldade);
    map['tipo'] = Variable<String>(tipo);
    return map;
  }

  ExercicioCompanion toCompanion(bool nullToAbsent) {
    return ExercicioCompanion(
      idExercicio: Value(idExercicio),
      idAdminCriador: Value(idAdminCriador),
      nome: Value(nome),
      instrucoes: Value(instrucoes),
      descricao: descricao == null && nullToAbsent
          ? const Value.absent()
          : Value(descricao),
      dificuldade: Value(dificuldade),
      tipo: Value(tipo),
    );
  }

  factory ExercicioData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ExercicioData(
      idExercicio: serializer.fromJson<int>(json['idExercicio']),
      idAdminCriador: serializer.fromJson<int>(json['idAdminCriador']),
      nome: serializer.fromJson<String>(json['nome']),
      instrucoes: serializer.fromJson<String>(json['instrucoes']),
      descricao: serializer.fromJson<String?>(json['descricao']),
      dificuldade: serializer.fromJson<String>(json['dificuldade']),
      tipo: serializer.fromJson<String>(json['tipo']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'idExercicio': serializer.toJson<int>(idExercicio),
      'idAdminCriador': serializer.toJson<int>(idAdminCriador),
      'nome': serializer.toJson<String>(nome),
      'instrucoes': serializer.toJson<String>(instrucoes),
      'descricao': serializer.toJson<String?>(descricao),
      'dificuldade': serializer.toJson<String>(dificuldade),
      'tipo': serializer.toJson<String>(tipo),
    };
  }

  ExercicioData copyWith({
    int? idExercicio,
    int? idAdminCriador,
    String? nome,
    String? instrucoes,
    Value<String?> descricao = const Value.absent(),
    String? dificuldade,
    String? tipo,
  }) => ExercicioData(
    idExercicio: idExercicio ?? this.idExercicio,
    idAdminCriador: idAdminCriador ?? this.idAdminCriador,
    nome: nome ?? this.nome,
    instrucoes: instrucoes ?? this.instrucoes,
    descricao: descricao.present ? descricao.value : this.descricao,
    dificuldade: dificuldade ?? this.dificuldade,
    tipo: tipo ?? this.tipo,
  );
  ExercicioData copyWithCompanion(ExercicioCompanion data) {
    return ExercicioData(
      idExercicio: data.idExercicio.present
          ? data.idExercicio.value
          : this.idExercicio,
      idAdminCriador: data.idAdminCriador.present
          ? data.idAdminCriador.value
          : this.idAdminCriador,
      nome: data.nome.present ? data.nome.value : this.nome,
      instrucoes: data.instrucoes.present
          ? data.instrucoes.value
          : this.instrucoes,
      descricao: data.descricao.present ? data.descricao.value : this.descricao,
      dificuldade: data.dificuldade.present
          ? data.dificuldade.value
          : this.dificuldade,
      tipo: data.tipo.present ? data.tipo.value : this.tipo,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ExercicioData(')
          ..write('idExercicio: $idExercicio, ')
          ..write('idAdminCriador: $idAdminCriador, ')
          ..write('nome: $nome, ')
          ..write('instrucoes: $instrucoes, ')
          ..write('descricao: $descricao, ')
          ..write('dificuldade: $dificuldade, ')
          ..write('tipo: $tipo')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    idExercicio,
    idAdminCriador,
    nome,
    instrucoes,
    descricao,
    dificuldade,
    tipo,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ExercicioData &&
          other.idExercicio == this.idExercicio &&
          other.idAdminCriador == this.idAdminCriador &&
          other.nome == this.nome &&
          other.instrucoes == this.instrucoes &&
          other.descricao == this.descricao &&
          other.dificuldade == this.dificuldade &&
          other.tipo == this.tipo);
}

class ExercicioCompanion extends UpdateCompanion<ExercicioData> {
  final Value<int> idExercicio;
  final Value<int> idAdminCriador;
  final Value<String> nome;
  final Value<String> instrucoes;
  final Value<String?> descricao;
  final Value<String> dificuldade;
  final Value<String> tipo;
  const ExercicioCompanion({
    this.idExercicio = const Value.absent(),
    this.idAdminCriador = const Value.absent(),
    this.nome = const Value.absent(),
    this.instrucoes = const Value.absent(),
    this.descricao = const Value.absent(),
    this.dificuldade = const Value.absent(),
    this.tipo = const Value.absent(),
  });
  ExercicioCompanion.insert({
    this.idExercicio = const Value.absent(),
    required int idAdminCriador,
    required String nome,
    required String instrucoes,
    this.descricao = const Value.absent(),
    this.dificuldade = const Value.absent(),
    this.tipo = const Value.absent(),
  }) : idAdminCriador = Value(idAdminCriador),
       nome = Value(nome),
       instrucoes = Value(instrucoes);
  static Insertable<ExercicioData> custom({
    Expression<int>? idExercicio,
    Expression<int>? idAdminCriador,
    Expression<String>? nome,
    Expression<String>? instrucoes,
    Expression<String>? descricao,
    Expression<String>? dificuldade,
    Expression<String>? tipo,
  }) {
    return RawValuesInsertable({
      if (idExercicio != null) 'id_exercicio': idExercicio,
      if (idAdminCriador != null) 'id_admin_criador': idAdminCriador,
      if (nome != null) 'nome': nome,
      if (instrucoes != null) 'instrucoes': instrucoes,
      if (descricao != null) 'descricao': descricao,
      if (dificuldade != null) 'dificuldade': dificuldade,
      if (tipo != null) 'tipo': tipo,
    });
  }

  ExercicioCompanion copyWith({
    Value<int>? idExercicio,
    Value<int>? idAdminCriador,
    Value<String>? nome,
    Value<String>? instrucoes,
    Value<String?>? descricao,
    Value<String>? dificuldade,
    Value<String>? tipo,
  }) {
    return ExercicioCompanion(
      idExercicio: idExercicio ?? this.idExercicio,
      idAdminCriador: idAdminCriador ?? this.idAdminCriador,
      nome: nome ?? this.nome,
      instrucoes: instrucoes ?? this.instrucoes,
      descricao: descricao ?? this.descricao,
      dificuldade: dificuldade ?? this.dificuldade,
      tipo: tipo ?? this.tipo,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (idExercicio.present) {
      map['id_exercicio'] = Variable<int>(idExercicio.value);
    }
    if (idAdminCriador.present) {
      map['id_admin_criador'] = Variable<int>(idAdminCriador.value);
    }
    if (nome.present) {
      map['nome'] = Variable<String>(nome.value);
    }
    if (instrucoes.present) {
      map['instrucoes'] = Variable<String>(instrucoes.value);
    }
    if (descricao.present) {
      map['descricao'] = Variable<String>(descricao.value);
    }
    if (dificuldade.present) {
      map['dificuldade'] = Variable<String>(dificuldade.value);
    }
    if (tipo.present) {
      map['tipo'] = Variable<String>(tipo.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ExercicioCompanion(')
          ..write('idExercicio: $idExercicio, ')
          ..write('idAdminCriador: $idAdminCriador, ')
          ..write('nome: $nome, ')
          ..write('instrucoes: $instrucoes, ')
          ..write('descricao: $descricao, ')
          ..write('dificuldade: $dificuldade, ')
          ..write('tipo: $tipo')
          ..write(')'))
        .toString();
  }
}

abstract class _$GraziDatabase extends GeneratedDatabase {
  _$GraziDatabase(QueryExecutor e) : super(e);
  $GraziDatabaseManager get managers => $GraziDatabaseManager(this);
  late final $AdminTable admin = $AdminTable(this);
  late final $AlunoTable aluno = $AlunoTable(this);
  late final $ProfessorTable professor = $ProfessorTable(this);
  late final $EnderecoTable endereco = $EnderecoTable(this);
  late final $AulaTable aula = $AulaTable(this);
  late final $AgendamentoTable agendamento = $AgendamentoTable(this);
  late final $ExercicioTable exercicio = $ExercicioTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    admin,
    aluno,
    professor,
    endereco,
    aula,
    agendamento,
    exercicio,
  ];
}

typedef $$AdminTableCreateCompanionBuilder = AdminCompanion Function({
  Value<int> idAdmin,
  required String cpf,
  required String senhaHash,
  required String nome,
  required String email,
  Value<String?> telefone,
});
typedef $$AdminTableUpdateCompanionBuilder = AdminCompanion Function({
  Value<int> idAdmin,
  Value<String> cpf,
  Value<String> senhaHash,
  Value<String> nome,
  Value<String> email,
  Value<String?> telefone,
});

class $$AdminTableFilterComposer
    extends Composer<_$GraziDatabase, $AdminTable> {
  $$AdminTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get idAdmin => $composableBuilder(
    column: $table.idAdmin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cpf => $composableBuilder(
    column: $table.cpf,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get senhaHash => $composableBuilder(
    column: $table.senhaHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nome => $composableBuilder(
    column: $table.nome,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get telefone => $composableBuilder(
    column: $table.telefone,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AdminTableOrderingComposer
    extends Composer<_$GraziDatabase, $AdminTable> {
  $$AdminTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get idAdmin => $composableBuilder(
    column: $table.idAdmin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cpf => $composableBuilder(
    column: $table.cpf,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get senhaHash => $composableBuilder(
    column: $table.senhaHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nome => $composableBuilder(
    column: $table.nome,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get telefone => $composableBuilder(
    column: $table.telefone,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AdminTableAnnotationComposer
    extends Composer<_$GraziDatabase, $AdminTable> {
  $$AdminTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get idAdmin =>
      $composableBuilder(column: $table.idAdmin, builder: (column) => column);

  GeneratedColumn<String> get cpf =>
      $composableBuilder(column: $table.cpf, builder: (column) => column);

  GeneratedColumn<String> get senhaHash =>
      $composableBuilder(column: $table.senhaHash, builder: (column) => column);

  GeneratedColumn<String> get nome =>
      $composableBuilder(column: $table.nome, builder: (column) => column);

  GeneratedColumn<String> get email =>
      $composableBuilder(column: $table.email, builder: (column) => column);

  GeneratedColumn<String> get telefone =>
      $composableBuilder(column: $table.telefone, builder: (column) => column);
}

class $$AdminTableTableManager
    extends
        RootTableManager<
          _$GraziDatabase,
          $AdminTable,
          AdminData,
          $$AdminTableFilterComposer,
          $$AdminTableOrderingComposer,
          $$AdminTableAnnotationComposer,
          $$AdminTableCreateCompanionBuilder,
          $$AdminTableUpdateCompanionBuilder,
          (AdminData, BaseReferences<_$GraziDatabase, $AdminTable, AdminData>),
          AdminData,
          PrefetchHooks Function()
        > {
  $$AdminTableTableManager(_$GraziDatabase db, $AdminTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AdminTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AdminTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AdminTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> idAdmin = const Value.absent(),
                Value<String> cpf = const Value.absent(),
                Value<String> senhaHash = const Value.absent(),
                Value<String> nome = const Value.absent(),
                Value<String> email = const Value.absent(),
                Value<String?> telefone = const Value.absent(),
              }) => AdminCompanion(
                idAdmin: idAdmin,
                cpf: cpf,
                senhaHash: senhaHash,
                nome: nome,
                email: email,
                telefone: telefone,
              ),
          createCompanionCallback:
              ({
                Value<int> idAdmin = const Value.absent(),
                required String cpf,
                required String senhaHash,
                required String nome,
                required String email,
                Value<String?> telefone = const Value.absent(),
              }) => AdminCompanion.insert(
                idAdmin: idAdmin,
                cpf: cpf,
                senhaHash: senhaHash,
                nome: nome,
                email: email,
                telefone: telefone,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AdminTable, AdminData>(table),
                  BaseReferences<_$GraziDatabase, $AdminTable, AdminData>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AdminTableProcessedTableManager =
    ProcessedTableManager<
      _$GraziDatabase,
      $AdminTable,
      AdminData,
      $$AdminTableFilterComposer,
      $$AdminTableOrderingComposer,
      $$AdminTableAnnotationComposer,
      $$AdminTableCreateCompanionBuilder,
      $$AdminTableUpdateCompanionBuilder,
      (AdminData, BaseReferences<_$GraziDatabase, $AdminTable, AdminData>),
      AdminData,
      PrefetchHooks Function()
    >;
typedef $$AlunoTableCreateCompanionBuilder = AlunoCompanion Function({
  Value<int> idAluno,
  Value<int?> idAdminCriador,
  Value<int?> idEndereco,
  required String cpf,
  required String senhaHash,
  required String nome,
  required PgDate dataNascimento,
  required String telefone,
  required String email,
  Value<String?> restricaoMedica,
  Value<String?> observacaoSaude,
  Value<bool> status,
  Value<PgDate> dataCadastro,
  Value<PgDateTime?> dataUltimoAcesso,
});
typedef $$AlunoTableUpdateCompanionBuilder = AlunoCompanion Function({
  Value<int> idAluno,
  Value<int?> idAdminCriador,
  Value<int?> idEndereco,
  Value<String> cpf,
  Value<String> senhaHash,
  Value<String> nome,
  Value<PgDate> dataNascimento,
  Value<String> telefone,
  Value<String> email,
  Value<String?> restricaoMedica,
  Value<String?> observacaoSaude,
  Value<bool> status,
  Value<PgDate> dataCadastro,
  Value<PgDateTime?> dataUltimoAcesso,
});

class $$AlunoTableFilterComposer
    extends Composer<_$GraziDatabase, $AlunoTable> {
  $$AlunoTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get idAluno => $composableBuilder(
    column: $table.idAluno,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get idAdminCriador => $composableBuilder(
    column: $table.idAdminCriador,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get idEndereco => $composableBuilder(
    column: $table.idEndereco,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cpf => $composableBuilder(
    column: $table.cpf,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get senhaHash => $composableBuilder(
    column: $table.senhaHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nome => $composableBuilder(
    column: $table.nome,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<PgDate> get dataNascimento => $composableBuilder(
    column: $table.dataNascimento,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get telefone => $composableBuilder(
    column: $table.telefone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get restricaoMedica => $composableBuilder(
    column: $table.restricaoMedica,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get observacaoSaude => $composableBuilder(
    column: $table.observacaoSaude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<PgDate> get dataCadastro => $composableBuilder(
    column: $table.dataCadastro,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<PgDateTime> get dataUltimoAcesso => $composableBuilder(
    column: $table.dataUltimoAcesso,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AlunoTableOrderingComposer
    extends Composer<_$GraziDatabase, $AlunoTable> {
  $$AlunoTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get idAluno => $composableBuilder(
    column: $table.idAluno,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get idAdminCriador => $composableBuilder(
    column: $table.idAdminCriador,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get idEndereco => $composableBuilder(
    column: $table.idEndereco,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cpf => $composableBuilder(
    column: $table.cpf,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get senhaHash => $composableBuilder(
    column: $table.senhaHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nome => $composableBuilder(
    column: $table.nome,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<PgDate> get dataNascimento => $composableBuilder(
    column: $table.dataNascimento,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get telefone => $composableBuilder(
    column: $table.telefone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get restricaoMedica => $composableBuilder(
    column: $table.restricaoMedica,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get observacaoSaude => $composableBuilder(
    column: $table.observacaoSaude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<PgDate> get dataCadastro => $composableBuilder(
    column: $table.dataCadastro,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<PgDateTime> get dataUltimoAcesso => $composableBuilder(
    column: $table.dataUltimoAcesso,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AlunoTableAnnotationComposer
    extends Composer<_$GraziDatabase, $AlunoTable> {
  $$AlunoTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get idAluno =>
      $composableBuilder(column: $table.idAluno, builder: (column) => column);

  GeneratedColumn<int> get idAdminCriador => $composableBuilder(
    column: $table.idAdminCriador,
    builder: (column) => column,
  );

  GeneratedColumn<int> get idEndereco => $composableBuilder(
    column: $table.idEndereco,
    builder: (column) => column,
  );

  GeneratedColumn<String> get cpf =>
      $composableBuilder(column: $table.cpf, builder: (column) => column);

  GeneratedColumn<String> get senhaHash =>
      $composableBuilder(column: $table.senhaHash, builder: (column) => column);

  GeneratedColumn<String> get nome =>
      $composableBuilder(column: $table.nome, builder: (column) => column);

  GeneratedColumn<PgDate> get dataNascimento => $composableBuilder(
    column: $table.dataNascimento,
    builder: (column) => column,
  );

  GeneratedColumn<String> get telefone =>
      $composableBuilder(column: $table.telefone, builder: (column) => column);

  GeneratedColumn<String> get email =>
      $composableBuilder(column: $table.email, builder: (column) => column);

  GeneratedColumn<String> get restricaoMedica => $composableBuilder(
    column: $table.restricaoMedica,
    builder: (column) => column,
  );

  GeneratedColumn<String> get observacaoSaude => $composableBuilder(
    column: $table.observacaoSaude,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<PgDate> get dataCadastro => $composableBuilder(
    column: $table.dataCadastro,
    builder: (column) => column,
  );

  GeneratedColumn<PgDateTime> get dataUltimoAcesso => $composableBuilder(
    column: $table.dataUltimoAcesso,
    builder: (column) => column,
  );
}

class $$AlunoTableTableManager
    extends
        RootTableManager<
          _$GraziDatabase,
          $AlunoTable,
          AlunoData,
          $$AlunoTableFilterComposer,
          $$AlunoTableOrderingComposer,
          $$AlunoTableAnnotationComposer,
          $$AlunoTableCreateCompanionBuilder,
          $$AlunoTableUpdateCompanionBuilder,
          (AlunoData, BaseReferences<_$GraziDatabase, $AlunoTable, AlunoData>),
          AlunoData,
          PrefetchHooks Function()
        > {
  $$AlunoTableTableManager(_$GraziDatabase db, $AlunoTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AlunoTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AlunoTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AlunoTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> idAluno = const Value.absent(),
                Value<int?> idAdminCriador = const Value.absent(),
                Value<int?> idEndereco = const Value.absent(),
                Value<String> cpf = const Value.absent(),
                Value<String> senhaHash = const Value.absent(),
                Value<String> nome = const Value.absent(),
                Value<PgDate> dataNascimento = const Value.absent(),
                Value<String> telefone = const Value.absent(),
                Value<String> email = const Value.absent(),
                Value<String?> restricaoMedica = const Value.absent(),
                Value<String?> observacaoSaude = const Value.absent(),
                Value<bool> status = const Value.absent(),
                Value<PgDate> dataCadastro = const Value.absent(),
                Value<PgDateTime?> dataUltimoAcesso = const Value.absent(),
              }) => AlunoCompanion(
                idAluno: idAluno,
                idAdminCriador: idAdminCriador,
                idEndereco: idEndereco,
                cpf: cpf,
                senhaHash: senhaHash,
                nome: nome,
                dataNascimento: dataNascimento,
                telefone: telefone,
                email: email,
                restricaoMedica: restricaoMedica,
                observacaoSaude: observacaoSaude,
                status: status,
                dataCadastro: dataCadastro,
                dataUltimoAcesso: dataUltimoAcesso,
              ),
          createCompanionCallback:
              ({
                Value<int> idAluno = const Value.absent(),
                Value<int?> idAdminCriador = const Value.absent(),
                Value<int?> idEndereco = const Value.absent(),
                required String cpf,
                required String senhaHash,
                required String nome,
                required PgDate dataNascimento,
                required String telefone,
                required String email,
                Value<String?> restricaoMedica = const Value.absent(),
                Value<String?> observacaoSaude = const Value.absent(),
                Value<bool> status = const Value.absent(),
                Value<PgDate> dataCadastro = const Value.absent(),
                Value<PgDateTime?> dataUltimoAcesso = const Value.absent(),
              }) => AlunoCompanion.insert(
                idAluno: idAluno,
                idAdminCriador: idAdminCriador,
                idEndereco: idEndereco,
                cpf: cpf,
                senhaHash: senhaHash,
                nome: nome,
                dataNascimento: dataNascimento,
                telefone: telefone,
                email: email,
                restricaoMedica: restricaoMedica,
                observacaoSaude: observacaoSaude,
                status: status,
                dataCadastro: dataCadastro,
                dataUltimoAcesso: dataUltimoAcesso,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AlunoTable, AlunoData>(table),
                  BaseReferences<_$GraziDatabase, $AlunoTable, AlunoData>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AlunoTableProcessedTableManager =
    ProcessedTableManager<
      _$GraziDatabase,
      $AlunoTable,
      AlunoData,
      $$AlunoTableFilterComposer,
      $$AlunoTableOrderingComposer,
      $$AlunoTableAnnotationComposer,
      $$AlunoTableCreateCompanionBuilder,
      $$AlunoTableUpdateCompanionBuilder,
      (AlunoData, BaseReferences<_$GraziDatabase, $AlunoTable, AlunoData>),
      AlunoData,
      PrefetchHooks Function()
    >;
typedef $$ProfessorTableCreateCompanionBuilder = ProfessorCompanion Function({
  Value<int> idProfessor,
  Value<int?> idAdminCriador,
  Value<int?> idEndereco,
  required String cpf,
  required String senhaHash,
  required String nome,
  required String telefone,
  required String email,
  Value<bool> status,
  Value<PgDate> dataCadastro,
});
typedef $$ProfessorTableUpdateCompanionBuilder = ProfessorCompanion Function({
  Value<int> idProfessor,
  Value<int?> idAdminCriador,
  Value<int?> idEndereco,
  Value<String> cpf,
  Value<String> senhaHash,
  Value<String> nome,
  Value<String> telefone,
  Value<String> email,
  Value<bool> status,
  Value<PgDate> dataCadastro,
});

class $$ProfessorTableFilterComposer
    extends Composer<_$GraziDatabase, $ProfessorTable> {
  $$ProfessorTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get idProfessor => $composableBuilder(
    column: $table.idProfessor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get idAdminCriador => $composableBuilder(
    column: $table.idAdminCriador,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get idEndereco => $composableBuilder(
    column: $table.idEndereco,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cpf => $composableBuilder(
    column: $table.cpf,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get senhaHash => $composableBuilder(
    column: $table.senhaHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nome => $composableBuilder(
    column: $table.nome,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get telefone => $composableBuilder(
    column: $table.telefone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<PgDate> get dataCadastro => $composableBuilder(
    column: $table.dataCadastro,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ProfessorTableOrderingComposer
    extends Composer<_$GraziDatabase, $ProfessorTable> {
  $$ProfessorTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get idProfessor => $composableBuilder(
    column: $table.idProfessor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get idAdminCriador => $composableBuilder(
    column: $table.idAdminCriador,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get idEndereco => $composableBuilder(
    column: $table.idEndereco,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cpf => $composableBuilder(
    column: $table.cpf,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get senhaHash => $composableBuilder(
    column: $table.senhaHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nome => $composableBuilder(
    column: $table.nome,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get telefone => $composableBuilder(
    column: $table.telefone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<PgDate> get dataCadastro => $composableBuilder(
    column: $table.dataCadastro,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ProfessorTableAnnotationComposer
    extends Composer<_$GraziDatabase, $ProfessorTable> {
  $$ProfessorTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get idProfessor => $composableBuilder(
    column: $table.idProfessor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get idAdminCriador => $composableBuilder(
    column: $table.idAdminCriador,
    builder: (column) => column,
  );

  GeneratedColumn<int> get idEndereco => $composableBuilder(
    column: $table.idEndereco,
    builder: (column) => column,
  );

  GeneratedColumn<String> get cpf =>
      $composableBuilder(column: $table.cpf, builder: (column) => column);

  GeneratedColumn<String> get senhaHash =>
      $composableBuilder(column: $table.senhaHash, builder: (column) => column);

  GeneratedColumn<String> get nome =>
      $composableBuilder(column: $table.nome, builder: (column) => column);

  GeneratedColumn<String> get telefone =>
      $composableBuilder(column: $table.telefone, builder: (column) => column);

  GeneratedColumn<String> get email =>
      $composableBuilder(column: $table.email, builder: (column) => column);

  GeneratedColumn<bool> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<PgDate> get dataCadastro => $composableBuilder(
    column: $table.dataCadastro,
    builder: (column) => column,
  );
}

class $$ProfessorTableTableManager
    extends
        RootTableManager<
          _$GraziDatabase,
          $ProfessorTable,
          ProfessorData,
          $$ProfessorTableFilterComposer,
          $$ProfessorTableOrderingComposer,
          $$ProfessorTableAnnotationComposer,
          $$ProfessorTableCreateCompanionBuilder,
          $$ProfessorTableUpdateCompanionBuilder,
          (
            ProfessorData,
            BaseReferences<_$GraziDatabase, $ProfessorTable, ProfessorData>,
          ),
          ProfessorData,
          PrefetchHooks Function()
        > {
  $$ProfessorTableTableManager(_$GraziDatabase db, $ProfessorTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProfessorTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProfessorTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProfessorTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> idProfessor = const Value.absent(),
                Value<int?> idAdminCriador = const Value.absent(),
                Value<int?> idEndereco = const Value.absent(),
                Value<String> cpf = const Value.absent(),
                Value<String> senhaHash = const Value.absent(),
                Value<String> nome = const Value.absent(),
                Value<String> telefone = const Value.absent(),
                Value<String> email = const Value.absent(),
                Value<bool> status = const Value.absent(),
                Value<PgDate> dataCadastro = const Value.absent(),
              }) => ProfessorCompanion(
                idProfessor: idProfessor,
                idAdminCriador: idAdminCriador,
                idEndereco: idEndereco,
                cpf: cpf,
                senhaHash: senhaHash,
                nome: nome,
                telefone: telefone,
                email: email,
                status: status,
                dataCadastro: dataCadastro,
              ),
          createCompanionCallback:
              ({
                Value<int> idProfessor = const Value.absent(),
                Value<int?> idAdminCriador = const Value.absent(),
                Value<int?> idEndereco = const Value.absent(),
                required String cpf,
                required String senhaHash,
                required String nome,
                required String telefone,
                required String email,
                Value<bool> status = const Value.absent(),
                Value<PgDate> dataCadastro = const Value.absent(),
              }) => ProfessorCompanion.insert(
                idProfessor: idProfessor,
                idAdminCriador: idAdminCriador,
                idEndereco: idEndereco,
                cpf: cpf,
                senhaHash: senhaHash,
                nome: nome,
                telefone: telefone,
                email: email,
                status: status,
                dataCadastro: dataCadastro,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ProfessorTable, ProfessorData>(table),
                  BaseReferences<
                    _$GraziDatabase,
                    $ProfessorTable,
                    ProfessorData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ProfessorTableProcessedTableManager =
    ProcessedTableManager<
      _$GraziDatabase,
      $ProfessorTable,
      ProfessorData,
      $$ProfessorTableFilterComposer,
      $$ProfessorTableOrderingComposer,
      $$ProfessorTableAnnotationComposer,
      $$ProfessorTableCreateCompanionBuilder,
      $$ProfessorTableUpdateCompanionBuilder,
      (
        ProfessorData,
        BaseReferences<_$GraziDatabase, $ProfessorTable, ProfessorData>,
      ),
      ProfessorData,
      PrefetchHooks Function()
    >;
typedef $$EnderecoTableCreateCompanionBuilder = EnderecoCompanion Function({
  Value<int> idEndereco,
  required String rua,
  required String numero,
  Value<String?> complemento,
  required String bairro,
  required String cidade,
  required String uf,
  required String cep,
  Value<String> pais,
});
typedef $$EnderecoTableUpdateCompanionBuilder = EnderecoCompanion Function({
  Value<int> idEndereco,
  Value<String> rua,
  Value<String> numero,
  Value<String?> complemento,
  Value<String> bairro,
  Value<String> cidade,
  Value<String> uf,
  Value<String> cep,
  Value<String> pais,
});

class $$EnderecoTableFilterComposer
    extends Composer<_$GraziDatabase, $EnderecoTable> {
  $$EnderecoTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get idEndereco => $composableBuilder(
    column: $table.idEndereco,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rua => $composableBuilder(
    column: $table.rua,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get numero => $composableBuilder(
    column: $table.numero,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get complemento => $composableBuilder(
    column: $table.complemento,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bairro => $composableBuilder(
    column: $table.bairro,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cidade => $composableBuilder(
    column: $table.cidade,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get uf => $composableBuilder(
    column: $table.uf,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cep => $composableBuilder(
    column: $table.cep,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pais => $composableBuilder(
    column: $table.pais,
    builder: (column) => ColumnFilters(column),
  );
}

class $$EnderecoTableOrderingComposer
    extends Composer<_$GraziDatabase, $EnderecoTable> {
  $$EnderecoTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get idEndereco => $composableBuilder(
    column: $table.idEndereco,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rua => $composableBuilder(
    column: $table.rua,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get numero => $composableBuilder(
    column: $table.numero,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get complemento => $composableBuilder(
    column: $table.complemento,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bairro => $composableBuilder(
    column: $table.bairro,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cidade => $composableBuilder(
    column: $table.cidade,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get uf => $composableBuilder(
    column: $table.uf,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cep => $composableBuilder(
    column: $table.cep,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pais => $composableBuilder(
    column: $table.pais,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$EnderecoTableAnnotationComposer
    extends Composer<_$GraziDatabase, $EnderecoTable> {
  $$EnderecoTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get idEndereco => $composableBuilder(
    column: $table.idEndereco,
    builder: (column) => column,
  );

  GeneratedColumn<String> get rua =>
      $composableBuilder(column: $table.rua, builder: (column) => column);

  GeneratedColumn<String> get numero =>
      $composableBuilder(column: $table.numero, builder: (column) => column);

  GeneratedColumn<String> get complemento => $composableBuilder(
    column: $table.complemento,
    builder: (column) => column,
  );

  GeneratedColumn<String> get bairro =>
      $composableBuilder(column: $table.bairro, builder: (column) => column);

  GeneratedColumn<String> get cidade =>
      $composableBuilder(column: $table.cidade, builder: (column) => column);

  GeneratedColumn<String> get uf =>
      $composableBuilder(column: $table.uf, builder: (column) => column);

  GeneratedColumn<String> get cep =>
      $composableBuilder(column: $table.cep, builder: (column) => column);

  GeneratedColumn<String> get pais =>
      $composableBuilder(column: $table.pais, builder: (column) => column);
}

class $$EnderecoTableTableManager
    extends
        RootTableManager<
          _$GraziDatabase,
          $EnderecoTable,
          EnderecoData,
          $$EnderecoTableFilterComposer,
          $$EnderecoTableOrderingComposer,
          $$EnderecoTableAnnotationComposer,
          $$EnderecoTableCreateCompanionBuilder,
          $$EnderecoTableUpdateCompanionBuilder,
          (
            EnderecoData,
            BaseReferences<_$GraziDatabase, $EnderecoTable, EnderecoData>,
          ),
          EnderecoData,
          PrefetchHooks Function()
        > {
  $$EnderecoTableTableManager(_$GraziDatabase db, $EnderecoTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EnderecoTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EnderecoTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EnderecoTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> idEndereco = const Value.absent(),
                Value<String> rua = const Value.absent(),
                Value<String> numero = const Value.absent(),
                Value<String?> complemento = const Value.absent(),
                Value<String> bairro = const Value.absent(),
                Value<String> cidade = const Value.absent(),
                Value<String> uf = const Value.absent(),
                Value<String> cep = const Value.absent(),
                Value<String> pais = const Value.absent(),
              }) => EnderecoCompanion(
                idEndereco: idEndereco,
                rua: rua,
                numero: numero,
                complemento: complemento,
                bairro: bairro,
                cidade: cidade,
                uf: uf,
                cep: cep,
                pais: pais,
              ),
          createCompanionCallback:
              ({
                Value<int> idEndereco = const Value.absent(),
                required String rua,
                required String numero,
                Value<String?> complemento = const Value.absent(),
                required String bairro,
                required String cidade,
                required String uf,
                required String cep,
                Value<String> pais = const Value.absent(),
              }) => EnderecoCompanion.insert(
                idEndereco: idEndereco,
                rua: rua,
                numero: numero,
                complemento: complemento,
                bairro: bairro,
                cidade: cidade,
                uf: uf,
                cep: cep,
                pais: pais,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$EnderecoTable, EnderecoData>(table),
                  BaseReferences<_$GraziDatabase, $EnderecoTable, EnderecoData>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$EnderecoTableProcessedTableManager =
    ProcessedTableManager<
      _$GraziDatabase,
      $EnderecoTable,
      EnderecoData,
      $$EnderecoTableFilterComposer,
      $$EnderecoTableOrderingComposer,
      $$EnderecoTableAnnotationComposer,
      $$EnderecoTableCreateCompanionBuilder,
      $$EnderecoTableUpdateCompanionBuilder,
      (
        EnderecoData,
        BaseReferences<_$GraziDatabase, $EnderecoTable, EnderecoData>,
      ),
      EnderecoData,
      PrefetchHooks Function()
    >;
typedef $$AulaTableCreateCompanionBuilder = AulaCompanion Function({
  Value<int> idAula,
  Value<int?> idAdminCriador,
  required int idProfessor,
  Value<int?> idCronograma,
  required PgDate data,
  required pg.Time horaInicio,
  required pg.Time horaFim,
  required String tipo,
  required String categoria,
  required int vagasMaxima,
  Value<bool> status,
  Value<int?> idProfessorCancelou,
  Value<int?> idAdminCancelou,
  Value<PgDateTime?> dataCancelamento,
});
typedef $$AulaTableUpdateCompanionBuilder = AulaCompanion Function({
  Value<int> idAula,
  Value<int?> idAdminCriador,
  Value<int> idProfessor,
  Value<int?> idCronograma,
  Value<PgDate> data,
  Value<pg.Time> horaInicio,
  Value<pg.Time> horaFim,
  Value<String> tipo,
  Value<String> categoria,
  Value<int> vagasMaxima,
  Value<bool> status,
  Value<int?> idProfessorCancelou,
  Value<int?> idAdminCancelou,
  Value<PgDateTime?> dataCancelamento,
});

class $$AulaTableFilterComposer extends Composer<_$GraziDatabase, $AulaTable> {
  $$AulaTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get idAula => $composableBuilder(
    column: $table.idAula,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get idAdminCriador => $composableBuilder(
    column: $table.idAdminCriador,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get idProfessor => $composableBuilder(
    column: $table.idProfessor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get idCronograma => $composableBuilder(
    column: $table.idCronograma,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<PgDate> get data => $composableBuilder(
    column: $table.data,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<pg.Time> get horaInicio => $composableBuilder(
    column: $table.horaInicio,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<pg.Time> get horaFim => $composableBuilder(
    column: $table.horaFim,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tipo => $composableBuilder(
    column: $table.tipo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoria => $composableBuilder(
    column: $table.categoria,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get vagasMaxima => $composableBuilder(
    column: $table.vagasMaxima,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get idProfessorCancelou => $composableBuilder(
    column: $table.idProfessorCancelou,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get idAdminCancelou => $composableBuilder(
    column: $table.idAdminCancelou,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<PgDateTime> get dataCancelamento => $composableBuilder(
    column: $table.dataCancelamento,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AulaTableOrderingComposer
    extends Composer<_$GraziDatabase, $AulaTable> {
  $$AulaTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get idAula => $composableBuilder(
    column: $table.idAula,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get idAdminCriador => $composableBuilder(
    column: $table.idAdminCriador,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get idProfessor => $composableBuilder(
    column: $table.idProfessor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get idCronograma => $composableBuilder(
    column: $table.idCronograma,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<PgDate> get data => $composableBuilder(
    column: $table.data,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<pg.Time> get horaInicio => $composableBuilder(
    column: $table.horaInicio,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<pg.Time> get horaFim => $composableBuilder(
    column: $table.horaFim,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tipo => $composableBuilder(
    column: $table.tipo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoria => $composableBuilder(
    column: $table.categoria,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get vagasMaxima => $composableBuilder(
    column: $table.vagasMaxima,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get idProfessorCancelou => $composableBuilder(
    column: $table.idProfessorCancelou,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get idAdminCancelou => $composableBuilder(
    column: $table.idAdminCancelou,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<PgDateTime> get dataCancelamento => $composableBuilder(
    column: $table.dataCancelamento,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AulaTableAnnotationComposer
    extends Composer<_$GraziDatabase, $AulaTable> {
  $$AulaTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get idAula =>
      $composableBuilder(column: $table.idAula, builder: (column) => column);

  GeneratedColumn<int> get idAdminCriador => $composableBuilder(
    column: $table.idAdminCriador,
    builder: (column) => column,
  );

  GeneratedColumn<int> get idProfessor => $composableBuilder(
    column: $table.idProfessor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get idCronograma => $composableBuilder(
    column: $table.idCronograma,
    builder: (column) => column,
  );

  GeneratedColumn<PgDate> get data =>
      $composableBuilder(column: $table.data, builder: (column) => column);

  GeneratedColumn<pg.Time> get horaInicio => $composableBuilder(
    column: $table.horaInicio,
    builder: (column) => column,
  );

  GeneratedColumn<pg.Time> get horaFim =>
      $composableBuilder(column: $table.horaFim, builder: (column) => column);

  GeneratedColumn<String> get tipo =>
      $composableBuilder(column: $table.tipo, builder: (column) => column);

  GeneratedColumn<String> get categoria =>
      $composableBuilder(column: $table.categoria, builder: (column) => column);

  GeneratedColumn<int> get vagasMaxima => $composableBuilder(
    column: $table.vagasMaxima,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get idProfessorCancelou => $composableBuilder(
    column: $table.idProfessorCancelou,
    builder: (column) => column,
  );

  GeneratedColumn<int> get idAdminCancelou => $composableBuilder(
    column: $table.idAdminCancelou,
    builder: (column) => column,
  );

  GeneratedColumn<PgDateTime> get dataCancelamento => $composableBuilder(
    column: $table.dataCancelamento,
    builder: (column) => column,
  );
}

class $$AulaTableTableManager
    extends
        RootTableManager<
          _$GraziDatabase,
          $AulaTable,
          AulaData,
          $$AulaTableFilterComposer,
          $$AulaTableOrderingComposer,
          $$AulaTableAnnotationComposer,
          $$AulaTableCreateCompanionBuilder,
          $$AulaTableUpdateCompanionBuilder,
          (AulaData, BaseReferences<_$GraziDatabase, $AulaTable, AulaData>),
          AulaData,
          PrefetchHooks Function()
        > {
  $$AulaTableTableManager(_$GraziDatabase db, $AulaTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AulaTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AulaTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AulaTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> idAula = const Value.absent(),
                Value<int?> idAdminCriador = const Value.absent(),
                Value<int> idProfessor = const Value.absent(),
                Value<int?> idCronograma = const Value.absent(),
                Value<PgDate> data = const Value.absent(),
                Value<pg.Time> horaInicio = const Value.absent(),
                Value<pg.Time> horaFim = const Value.absent(),
                Value<String> tipo = const Value.absent(),
                Value<String> categoria = const Value.absent(),
                Value<int> vagasMaxima = const Value.absent(),
                Value<bool> status = const Value.absent(),
                Value<int?> idProfessorCancelou = const Value.absent(),
                Value<int?> idAdminCancelou = const Value.absent(),
                Value<PgDateTime?> dataCancelamento = const Value.absent(),
              }) => AulaCompanion(
                idAula: idAula,
                idAdminCriador: idAdminCriador,
                idProfessor: idProfessor,
                idCronograma: idCronograma,
                data: data,
                horaInicio: horaInicio,
                horaFim: horaFim,
                tipo: tipo,
                categoria: categoria,
                vagasMaxima: vagasMaxima,
                status: status,
                idProfessorCancelou: idProfessorCancelou,
                idAdminCancelou: idAdminCancelou,
                dataCancelamento: dataCancelamento,
              ),
          createCompanionCallback:
              ({
                Value<int> idAula = const Value.absent(),
                Value<int?> idAdminCriador = const Value.absent(),
                required int idProfessor,
                Value<int?> idCronograma = const Value.absent(),
                required PgDate data,
                required pg.Time horaInicio,
                required pg.Time horaFim,
                required String tipo,
                required String categoria,
                required int vagasMaxima,
                Value<bool> status = const Value.absent(),
                Value<int?> idProfessorCancelou = const Value.absent(),
                Value<int?> idAdminCancelou = const Value.absent(),
                Value<PgDateTime?> dataCancelamento = const Value.absent(),
              }) => AulaCompanion.insert(
                idAula: idAula,
                idAdminCriador: idAdminCriador,
                idProfessor: idProfessor,
                idCronograma: idCronograma,
                data: data,
                horaInicio: horaInicio,
                horaFim: horaFim,
                tipo: tipo,
                categoria: categoria,
                vagasMaxima: vagasMaxima,
                status: status,
                idProfessorCancelou: idProfessorCancelou,
                idAdminCancelou: idAdminCancelou,
                dataCancelamento: dataCancelamento,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AulaTable, AulaData>(table),
                  BaseReferences<_$GraziDatabase, $AulaTable, AulaData>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AulaTableProcessedTableManager =
    ProcessedTableManager<
      _$GraziDatabase,
      $AulaTable,
      AulaData,
      $$AulaTableFilterComposer,
      $$AulaTableOrderingComposer,
      $$AulaTableAnnotationComposer,
      $$AulaTableCreateCompanionBuilder,
      $$AulaTableUpdateCompanionBuilder,
      (AulaData, BaseReferences<_$GraziDatabase, $AulaTable, AulaData>),
      AulaData,
      PrefetchHooks Function()
    >;
typedef $$AgendamentoTableCreateCompanionBuilder =
    AgendamentoCompanion Function({
      Value<int> idAgendamento,
      required int idAluno,
      required int idAula,
      required PgDate dataAgendamento,
      Value<String> status,
      Value<PgDateTime?> dataPresenca,
      Value<PgDateTime?> dataCancelamento,
    });
typedef $$AgendamentoTableUpdateCompanionBuilder =
    AgendamentoCompanion Function({
      Value<int> idAgendamento,
      Value<int> idAluno,
      Value<int> idAula,
      Value<PgDate> dataAgendamento,
      Value<String> status,
      Value<PgDateTime?> dataPresenca,
      Value<PgDateTime?> dataCancelamento,
    });

class $$AgendamentoTableFilterComposer
    extends Composer<_$GraziDatabase, $AgendamentoTable> {
  $$AgendamentoTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get idAgendamento => $composableBuilder(
    column: $table.idAgendamento,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get idAluno => $composableBuilder(
    column: $table.idAluno,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get idAula => $composableBuilder(
    column: $table.idAula,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<PgDate> get dataAgendamento => $composableBuilder(
    column: $table.dataAgendamento,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<PgDateTime> get dataPresenca => $composableBuilder(
    column: $table.dataPresenca,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<PgDateTime> get dataCancelamento => $composableBuilder(
    column: $table.dataCancelamento,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AgendamentoTableOrderingComposer
    extends Composer<_$GraziDatabase, $AgendamentoTable> {
  $$AgendamentoTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get idAgendamento => $composableBuilder(
    column: $table.idAgendamento,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get idAluno => $composableBuilder(
    column: $table.idAluno,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get idAula => $composableBuilder(
    column: $table.idAula,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<PgDate> get dataAgendamento => $composableBuilder(
    column: $table.dataAgendamento,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<PgDateTime> get dataPresenca => $composableBuilder(
    column: $table.dataPresenca,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<PgDateTime> get dataCancelamento => $composableBuilder(
    column: $table.dataCancelamento,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AgendamentoTableAnnotationComposer
    extends Composer<_$GraziDatabase, $AgendamentoTable> {
  $$AgendamentoTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get idAgendamento => $composableBuilder(
    column: $table.idAgendamento,
    builder: (column) => column,
  );

  GeneratedColumn<int> get idAluno =>
      $composableBuilder(column: $table.idAluno, builder: (column) => column);

  GeneratedColumn<int> get idAula =>
      $composableBuilder(column: $table.idAula, builder: (column) => column);

  GeneratedColumn<PgDate> get dataAgendamento => $composableBuilder(
    column: $table.dataAgendamento,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<PgDateTime> get dataPresenca => $composableBuilder(
    column: $table.dataPresenca,
    builder: (column) => column,
  );

  GeneratedColumn<PgDateTime> get dataCancelamento => $composableBuilder(
    column: $table.dataCancelamento,
    builder: (column) => column,
  );
}

class $$AgendamentoTableTableManager
    extends
        RootTableManager<
          _$GraziDatabase,
          $AgendamentoTable,
          AgendamentoData,
          $$AgendamentoTableFilterComposer,
          $$AgendamentoTableOrderingComposer,
          $$AgendamentoTableAnnotationComposer,
          $$AgendamentoTableCreateCompanionBuilder,
          $$AgendamentoTableUpdateCompanionBuilder,
          (
            AgendamentoData,
            BaseReferences<_$GraziDatabase, $AgendamentoTable, AgendamentoData>,
          ),
          AgendamentoData,
          PrefetchHooks Function()
        > {
  $$AgendamentoTableTableManager(_$GraziDatabase db, $AgendamentoTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AgendamentoTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AgendamentoTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AgendamentoTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> idAgendamento = const Value.absent(),
                Value<int> idAluno = const Value.absent(),
                Value<int> idAula = const Value.absent(),
                Value<PgDate> dataAgendamento = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<PgDateTime?> dataPresenca = const Value.absent(),
                Value<PgDateTime?> dataCancelamento = const Value.absent(),
              }) => AgendamentoCompanion(
                idAgendamento: idAgendamento,
                idAluno: idAluno,
                idAula: idAula,
                dataAgendamento: dataAgendamento,
                status: status,
                dataPresenca: dataPresenca,
                dataCancelamento: dataCancelamento,
              ),
          createCompanionCallback:
              ({
                Value<int> idAgendamento = const Value.absent(),
                required int idAluno,
                required int idAula,
                required PgDate dataAgendamento,
                Value<String> status = const Value.absent(),
                Value<PgDateTime?> dataPresenca = const Value.absent(),
                Value<PgDateTime?> dataCancelamento = const Value.absent(),
              }) => AgendamentoCompanion.insert(
                idAgendamento: idAgendamento,
                idAluno: idAluno,
                idAula: idAula,
                dataAgendamento: dataAgendamento,
                status: status,
                dataPresenca: dataPresenca,
                dataCancelamento: dataCancelamento,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AgendamentoTable, AgendamentoData>(table),
                  BaseReferences<
                    _$GraziDatabase,
                    $AgendamentoTable,
                    AgendamentoData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AgendamentoTableProcessedTableManager =
    ProcessedTableManager<
      _$GraziDatabase,
      $AgendamentoTable,
      AgendamentoData,
      $$AgendamentoTableFilterComposer,
      $$AgendamentoTableOrderingComposer,
      $$AgendamentoTableAnnotationComposer,
      $$AgendamentoTableCreateCompanionBuilder,
      $$AgendamentoTableUpdateCompanionBuilder,
      (
        AgendamentoData,
        BaseReferences<_$GraziDatabase, $AgendamentoTable, AgendamentoData>,
      ),
      AgendamentoData,
      PrefetchHooks Function()
    >;
typedef $$ExercicioTableCreateCompanionBuilder = ExercicioCompanion Function({
  Value<int> idExercicio,
  required int idAdminCriador,
  required String nome,
  required String instrucoes,
  Value<String?> descricao,
  Value<String> dificuldade,
  Value<String> tipo,
});
typedef $$ExercicioTableUpdateCompanionBuilder = ExercicioCompanion Function({
  Value<int> idExercicio,
  Value<int> idAdminCriador,
  Value<String> nome,
  Value<String> instrucoes,
  Value<String?> descricao,
  Value<String> dificuldade,
  Value<String> tipo,
});

class $$ExercicioTableFilterComposer
    extends Composer<_$GraziDatabase, $ExercicioTable> {
  $$ExercicioTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get idExercicio => $composableBuilder(
    column: $table.idExercicio,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get idAdminCriador => $composableBuilder(
    column: $table.idAdminCriador,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nome => $composableBuilder(
    column: $table.nome,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get instrucoes => $composableBuilder(
    column: $table.instrucoes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get descricao => $composableBuilder(
    column: $table.descricao,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dificuldade => $composableBuilder(
    column: $table.dificuldade,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tipo => $composableBuilder(
    column: $table.tipo,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ExercicioTableOrderingComposer
    extends Composer<_$GraziDatabase, $ExercicioTable> {
  $$ExercicioTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get idExercicio => $composableBuilder(
    column: $table.idExercicio,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get idAdminCriador => $composableBuilder(
    column: $table.idAdminCriador,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nome => $composableBuilder(
    column: $table.nome,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get instrucoes => $composableBuilder(
    column: $table.instrucoes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get descricao => $composableBuilder(
    column: $table.descricao,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dificuldade => $composableBuilder(
    column: $table.dificuldade,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tipo => $composableBuilder(
    column: $table.tipo,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ExercicioTableAnnotationComposer
    extends Composer<_$GraziDatabase, $ExercicioTable> {
  $$ExercicioTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get idExercicio => $composableBuilder(
    column: $table.idExercicio,
    builder: (column) => column,
  );

  GeneratedColumn<int> get idAdminCriador => $composableBuilder(
    column: $table.idAdminCriador,
    builder: (column) => column,
  );

  GeneratedColumn<String> get nome =>
      $composableBuilder(column: $table.nome, builder: (column) => column);

  GeneratedColumn<String> get instrucoes => $composableBuilder(
    column: $table.instrucoes,
    builder: (column) => column,
  );

  GeneratedColumn<String> get descricao =>
      $composableBuilder(column: $table.descricao, builder: (column) => column);

  GeneratedColumn<String> get dificuldade => $composableBuilder(
    column: $table.dificuldade,
    builder: (column) => column,
  );

  GeneratedColumn<String> get tipo =>
      $composableBuilder(column: $table.tipo, builder: (column) => column);
}

class $$ExercicioTableTableManager
    extends
        RootTableManager<
          _$GraziDatabase,
          $ExercicioTable,
          ExercicioData,
          $$ExercicioTableFilterComposer,
          $$ExercicioTableOrderingComposer,
          $$ExercicioTableAnnotationComposer,
          $$ExercicioTableCreateCompanionBuilder,
          $$ExercicioTableUpdateCompanionBuilder,
          (
            ExercicioData,
            BaseReferences<_$GraziDatabase, $ExercicioTable, ExercicioData>,
          ),
          ExercicioData,
          PrefetchHooks Function()
        > {
  $$ExercicioTableTableManager(_$GraziDatabase db, $ExercicioTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ExercicioTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ExercicioTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ExercicioTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> idExercicio = const Value.absent(),
                Value<int> idAdminCriador = const Value.absent(),
                Value<String> nome = const Value.absent(),
                Value<String> instrucoes = const Value.absent(),
                Value<String?> descricao = const Value.absent(),
                Value<String> dificuldade = const Value.absent(),
                Value<String> tipo = const Value.absent(),
              }) => ExercicioCompanion(
                idExercicio: idExercicio,
                idAdminCriador: idAdminCriador,
                nome: nome,
                instrucoes: instrucoes,
                descricao: descricao,
                dificuldade: dificuldade,
                tipo: tipo,
              ),
          createCompanionCallback:
              ({
                Value<int> idExercicio = const Value.absent(),
                required int idAdminCriador,
                required String nome,
                required String instrucoes,
                Value<String?> descricao = const Value.absent(),
                Value<String> dificuldade = const Value.absent(),
                Value<String> tipo = const Value.absent(),
              }) => ExercicioCompanion.insert(
                idExercicio: idExercicio,
                idAdminCriador: idAdminCriador,
                nome: nome,
                instrucoes: instrucoes,
                descricao: descricao,
                dificuldade: dificuldade,
                tipo: tipo,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ExercicioTable, ExercicioData>(table),
                  BaseReferences<
                    _$GraziDatabase,
                    $ExercicioTable,
                    ExercicioData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ExercicioTableProcessedTableManager =
    ProcessedTableManager<
      _$GraziDatabase,
      $ExercicioTable,
      ExercicioData,
      $$ExercicioTableFilterComposer,
      $$ExercicioTableOrderingComposer,
      $$ExercicioTableAnnotationComposer,
      $$ExercicioTableCreateCompanionBuilder,
      $$ExercicioTableUpdateCompanionBuilder,
      (
        ExercicioData,
        BaseReferences<_$GraziDatabase, $ExercicioTable, ExercicioData>,
      ),
      ExercicioData,
      PrefetchHooks Function()
    >;

class $GraziDatabaseManager {
  final _$GraziDatabase _db;
  $GraziDatabaseManager(this._db);
  $$AdminTableTableManager get admin =>
      $$AdminTableTableManager(_db, _db.admin);
  $$AlunoTableTableManager get aluno =>
      $$AlunoTableTableManager(_db, _db.aluno);
  $$ProfessorTableTableManager get professor =>
      $$ProfessorTableTableManager(_db, _db.professor);
  $$EnderecoTableTableManager get endereco =>
      $$EnderecoTableTableManager(_db, _db.endereco);
  $$AulaTableTableManager get aula => $$AulaTableTableManager(_db, _db.aula);
  $$AgendamentoTableTableManager get agendamento =>
      $$AgendamentoTableTableManager(_db, _db.agendamento);
  $$ExercicioTableTableManager get exercicio =>
      $$ExercicioTableTableManager(_db, _db.exercicio);
}
