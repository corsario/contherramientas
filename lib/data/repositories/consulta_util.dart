/// Utilidades para armar consultas SQL con parametros seguros.
library;

/// Escapa los comodines de LIKE para que el texto del usuario sea literal.
String escaparLike(String valor) => valor
    .replaceAll(r'\', r'\\')
    .replaceAll('%', r'\%')
    .replaceAll('_', r'\_');

String patronLike(String valor) => '%${escaparLike(valor.trim())}%';

/// Cláusula ESCAPE que acompaña a los LIKE armados con [patronLike].
const String likeEscape = "ESCAPE '\\'";
