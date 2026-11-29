/// Limite por campo de saúde, em caracteres. Igual ao do backend.
const int limiteCaracteresSaude = 500;

/// Conta caracteres como o backend: texto aparado, por code point.
int contarCaracteresSaude(String texto) => texto.trim().runes.length;

/// Mensagem quando [texto] passa do limite; nula se estiver dentro.
String? erroLimiteSaude(String? texto) =>
    contarCaracteresSaude(texto ?? '') > limiteCaracteresSaude
    ? 'Use no máximo $limiteCaracteresSaude caracteres.'
    : null;
