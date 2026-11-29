import 'package:flutter/material.dart';

import '../../agendamentos/screens/tela_agenda_aluno.dart';
import '../data/perfil_repository.dart';
import '../widgets/limite_saude.dart';

/// Tela de boas-vindas / anamnese rápida do aluno.
/// Exibida antes de iniciar o fluxo de treino, para coletar
/// restrições médicas e observações de saúde.
class TelaBoasVindasAluno extends StatefulWidget {
  final String nomeAluno;

  /// Envia a saúde no "Continuar". Sem ele, nada é enviado.
  final PerfilRepository? repository;

  /// Chamado depois de salvar, com o texto aparado. Opcional.
  final void Function(String restricaoMedica, String observacoesSaude)?
      onContinuar;

  /// Chamado em "Preencher depois". Nada é enviado.
  final VoidCallback? onPular;

  /// Chamado ao concluir. Sem ele, a Agenda abre por Navigator.
  final VoidCallback? aoConcluir;

  const TelaBoasVindasAluno({
    super.key,
    required this.nomeAluno,
    this.repository,
    this.onContinuar,
    this.onPular,
    this.aoConcluir,
  });

  @override
  State<TelaBoasVindasAluno> createState() => _TelaBoasVindasAlunoState();
}

class _TelaBoasVindasAlunoState extends State<TelaBoasVindasAluno> {
  final _restricaoController = TextEditingController();
  final _observacoesController = TextEditingController();
  bool _salvando = false;

  /// Limite por campo de saúde, em caracteres. Igual ao do backend.
  static const int limiteSaude = limiteCaracteresSaude;

  static const Color corDestaque = Color(0xFFE8622C); // laranja do nome
  static const Color corBotao = Color(0xFF0F3D3E); // verde escuro do botão

  @override
  void dispose() {
    _restricaoController.dispose();
    _observacoesController.dispose();
    super.dispose();
  }

  bool _excede(TextEditingController campo) =>
      contarCaracteresSaude(campo.text) > limiteSaude;

  void _concluir() {
    final aoConcluir = widget.aoConcluir;
    if (aoConcluir != null) {
      aoConcluir();
      return;
    }
    // pushReplacement: o botão voltar não retorna para as boas-vindas.
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const TelaAgendaAluno()),
    );
  }

  void _avisar(String mensagem) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensagem)),
    );
  }

  Future<void> _continuar() async {
    if (_salvando) return;
    // Acima do limite não envia; o erro já aparece no campo.
    if (_excede(_restricaoController) || _excede(_observacoesController)) {
      return;
    }

    final restricao = _restricaoController.text.trim();
    final observacoes = _observacoesController.text.trim();
    final repo = widget.repository;
    if (repo != null) {
      setState(() => _salvando = true);
      try {
        await repo.atualizarSaude(
          restricaoMedica: restricao,
          observacaoSaude: observacoes,
        );
      } on Object {
        if (!mounted) return;
        setState(() => _salvando = false);
        _avisar(
          'Não foi possível salvar agora. Tente de novo ou toque em '
          'Preencher depois.',
        );
        return;
      }
      if (!mounted) return;
    }

    widget.onContinuar?.call(restricao, observacoes);
    _concluir();
  }

  Future<void> _pular() async {
    if (_salvando) return;
    // Nada é enviado. Esta tela só aparece no primeiro login.
    widget.onPular?.call();
    _concluir();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(-0.3, -0.6),
            radius: 1.3,
            colors: [
              Color(0xFFFDFCFB), // centro, mais claro
              Color(0xFFEDEBE7), // borda, levemente mais escuro
            ],
            stops: [0.0, 1.0],
          ),
        ),
        child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Bem-vindo(a),',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              Text(
                widget.nomeAluno,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: corDestaque,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Antes de começar, conte se há algo que seu professor '
                'precisa saber. Isso ajuda a montar um treino seguro '
                'para você.',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.black54,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 28),
              _campoTexto(
                label: 'Restrição médica',
                hint: 'Toque para escrever',
                helper: 'Lesões, cirurgias, limitações. Opcional.',
                controller: _restricaoController,
              ),
              const SizedBox(height: 20),
              _campoTexto(
                label: 'Observações de saúde',
                hint: 'Toque para escrever',
                helper: 'Medicamentos, condições, o que achar relevante. '
                    'Opcional.',
                controller: _observacoesController,
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: corBotao,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _salvando ? null : _continuar,
                  child: const Text(
                    'Continuar',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: TextButton(
                  onPressed: _pular,
                  child: const Text(
                    'Preencher depois',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.black45,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }

  Widget _campoTexto({
    required String label,
    required String hint,
    required String helper,
    required TextEditingController controller,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          maxLines: 2,
          minLines: 1,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: hint,
            errorText: _excede(controller)
                ? 'Use no máximo $limiteSaude caracteres.'
                : null,
            hintStyle: const TextStyle(color: Colors.black38),
            filled: true,
            fillColor: Colors.white,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFFDFDCD6)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFFDFDCD6)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: corBotao, width: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Text(
                helper,
                style: const TextStyle(fontSize: 11.5, color: Colors.black38),
              ),
            ),
            Text(
              '${contarCaracteresSaude(controller.text)}/$limiteSaude',
              style: TextStyle(
                fontSize: 11.5,
                color: _excede(controller) ? Colors.red : Colors.black38,
              ),
            ),
          ],
        ),
      ],
    );
  }
}