// app/lib/features/pessoas/widgets/blocos_perfil.dart
//
// Blocos visuais comuns às telas de perfil (aluno e professor): cabeçalho com
// a logo, campo de dado (valor em cima, rótulo embaixo) e os botões "Editar
// perfil" e "Sair da conta". As duas telas usam os mesmos widgets para ficarem
// iguais; só a cor do cabeçalho muda.

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Fundo das telas de perfil.
const fundoTelaPerfil = Color(0xFFECEBEE);

/// Verde do botão "Editar perfil".
const corBotaoEditarPerfil = Color(0xFF1B5E3C);

/// Cinza dos rótulos dos campos.
const corRotuloPerfil = Color(0xFF9AA0A6);

/// Logo do cabeçalho: flor e "GRAZI BRAZ" brancas sobre azul sólido
/// (0xFF2A327B), 427 x 242.
const logoPerfilAsset = 'lib/features/pessoas/widgets/logo_perfil.png';

/// Tira o fundo azul da logo: a transparência vem do canal vermelho (o azul
/// tem vermelho 0x2A e vira transparente; o branco fica opaco) e tudo é
/// pintado de branco. Assim a logo fica só com a flor e o texto sobre
/// qualquer cor de cabeçalho, sem moldura azul. As bordas suavizadas ficam
/// brancas com transparência parcial, então não sobra contorno azul.
const filtroLogoPerfilSemFundo = ColorFilter.matrix(<double>[
  0, 0, 0, 0, 255, //
  0, 0, 0, 0, 255, //
  0, 0, 0, 0, 255, //
  1.25, 0, 0, 0, -52.5, //
]);

/// Cabeçalho do perfil: logo à esquerda, nome e subtítulo à direita.
///
/// Com [logoSemFundo], aplica [filtroLogoPerfilSemFundo] (cabeçalho de outra
/// cor que não o azul da logo).
class CabecalhoPerfil extends StatelessWidget {
  const CabecalhoPerfil({
    super.key,
    required this.cor,
    required this.nome,
    required this.subtitulo,
    this.logoSemFundo = false,
  });

  final Color cor;
  final String nome;
  final String subtitulo;
  final bool logoSemFundo;

  @override
  Widget build(BuildContext context) {
    // Proporção da imagem (427 x 242).
    final logo = Image.asset(
      logoPerfilAsset,
      width: 99,
      height: 56,
      fit: BoxFit.contain,
    );
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
      decoration: BoxDecoration(
        color: cor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.15),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          if (logoSemFundo)
            ColorFiltered(colorFilter: filtroLogoPerfilSemFundo, child: logo)
          else
            logo,
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nome,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitulo,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.75),
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Campo de dado do perfil: valor em cima e rótulo embaixo, em card branco.
/// Valor vazio vira "—".
class CampoPerfil extends StatelessWidget {
  const CampoPerfil({super.key, required this.valor, required this.rotulo});

  final String valor;
  final String rotulo;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            valor.isEmpty ? '—' : valor,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            rotulo,
            style: const TextStyle(fontSize: 11.5, color: corRotuloPerfil),
          ),
        ],
      ),
    );
  }
}

/// Botão "Editar perfil" (contorno verde, largura total).
class BotaoEditarPerfil extends StatelessWidget {
  const BotaoEditarPerfil({super.key, required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: corBotaoEditarPerfil,
          side: const BorderSide(color: corBotaoEditarPerfil),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: const Text(
          'Editar perfil',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

/// Botão "Sair da conta" (contorno vermelho, ícone de saída).
class BotaoSairPerfil extends StatelessWidget {
  const BotaoSairPerfil({super.key, required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: const Icon(Icons.logout, size: 18),
        label: const Text(
          'Sair da conta',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.vermelho,
          side: const BorderSide(color: AppColors.vermelho),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }
}
