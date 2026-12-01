// app/lib/features/pessoas/screens/editar_perfil_professor_screen.dart
//
// Editar perfil do professor. Conforme o mockup:
// - Nome, telefone e endereço são editáveis.
// - E-mail e CPF aparecem preenchidos, mas só a academia altera
//   ("Alteração pela academia"), então ficam bloqueados.
// - Endereço é o sub-form opcional compartilhado (EnderecoOpcional, D18).
//
// Sem campo de senha: o mockup desta tela não tem.

import 'package:flutter/foundation.dart' show mapEquals;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design_system/components/app_bar_interna.dart';
import '../../../core/design_system/components/botao_primario.dart';
import '../../../core/design_system/components/campo_texto.dart';
import '../../../core/utils/formatadores.dart';
import '../../../core/utils/validadores.dart';
import '../widgets/endereco_opcional.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/mensagem_erro.dart';
import '../data/professor_repository.dart';
import '../state/perfil_professor_providers.dart';

class EditarPerfilProfessorScreen extends ConsumerStatefulWidget {
  const EditarPerfilProfessorScreen({super.key, required this.professor});

  /// Dados atuais (a rota recebe por `extra`).
  final Professor professor;

  @override
  ConsumerState<EditarPerfilProfessorScreen> createState() =>
      _EditarPerfilProfessorScreenState();
}

class _EditarPerfilProfessorScreenState
    extends ConsumerState<EditarPerfilProfessorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _endereco = EnderecoController();
  late final Map<String, dynamic>? _enderecoOriginal;
  bool _salvando = false;

  late final _nomeController = TextEditingController(
    text: widget.professor.nome,
  );
  late final _telefoneController = TextEditingController(
    text: Formatadores.telefone(widget.professor.telefone),
  );
  late final _emailController = TextEditingController(
    text: widget.professor.email,
  );
  late final _cpfController = TextEditingController(
    text: widget.professor.cpf == null
        ? ''
        : Formatadores.cpf(widget.professor.cpf!),
  );

  @override
  void initState() {
    super.initState();
    _endereco.preencherCom(widget.professor.endereco);
    _enderecoOriginal = _endereco.toJson();
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _telefoneController.dispose();
    _emailController.dispose();
    _cpfController.dispose();
    _endereco.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (_salvando || !(_formKey.currentState?.validate() ?? false)) return;
    final mensagem = ScaffoldMessenger.of(context);
    final endereco = _endereco.toJson();
    if (endereco == null && _enderecoOriginal != null) {
      mensagem.showSnackBar(
        const SnackBar(content: Text('Preencha o endereço para salvar.')),
      );
      return;
    }
    setState(() => _salvando = true);
    try {
      await ref
          .read(professorRepositoryProvider)
          .atualizar(
            widget.professor.idProfessor,
            nome: _nomeController.text,
            telefone: _telefoneController.text,
            endereco: mapEquals(endereco, _enderecoOriginal) ? null : endereco,
          );
      if (!mounted) return;
      ref.invalidate(perfilProfessorProvider);
      Navigator.of(context).pop();
    } on ApiException catch (erro) {
      if (!mounted) return;
      setState(() => _salvando = false);
      mensagem.showSnackBar(SnackBar(content: Text(mensagemDoErro(erro))));
    }
  }

  // TODO(specs): CampoTexto ainda não tem modo somente leitura. Enquanto isso,
  // o campo é desativado por fora. Ideal: variante "bloqueado" no componente
  // (alteração de design system: pede aprovação do time).
  Widget _bloqueado(Widget campo) => Opacity(
    opacity: 0.6,
    child: IgnorePointer(child: ExcludeFocus(child: campo)),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: appBarInterna(context, 'Editar perfil'),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              children: [
                CampoTexto(
                  label: 'Nome',
                  controller: _nomeController,
                  helper: 'Como aparece para os alunos',
                  textCapitalization: TextCapitalization.words,
                  validator: Validadores.nome,
                ),
                const SizedBox(height: 20),
                CampoTexto(
                  label: 'Telefone',
                  controller: _telefoneController,
                  helper: 'Somente números',
                  keyboardType: TextInputType.phone,
                  inputFormatters: [TelefoneInputFormatter()],
                  validator: Validadores.telefone,
                ),
                const SizedBox(height: 20),
                _bloqueado(
                  CampoTexto(
                    label: 'E-mail',
                    controller: _emailController,
                    helper:
                        'É sua credencial de acesso. Alteração pela academia',
                    keyboardType: TextInputType.emailAddress,
                  ),
                ),
                const SizedBox(height: 20),
                _bloqueado(
                  CampoTexto(
                    label: 'CPF',
                    controller: _cpfController,
                    hint: '—',
                    helper: 'Alteração pela academia',
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(height: 20),
                EnderecoOpcional(controller: _endereco),
              ],
            ),
          ),
        ),
        bottomNavigationBar: BarraAcaoInferior(
          texto: 'Salvar alterações',
          onPressed: _salvando ? null : _salvar,
        ),
      );
  }
}