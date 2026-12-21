String dosDigitos(int valor) => valor.toString().padLeft(2, '0');

/// Devuelve solo la parte de fecha (aaaa-mm-dd) sin convertir de zona horaria.
String? fechaIsoDia(DateTime? fecha) {
  if (fecha == null) return null;
  final anio = fecha.year.toString().padLeft(4, '0');
  return '$anio-${dosDigitos(fecha.month)}-${dosDigitos(fecha.day)}';
}

String formatearFecha(DateTime? fecha) {
  if (fecha == null) return '—';
  return '${dosDigitos(fecha.day)}/${dosDigitos(fecha.month)}/${fecha.year}';
}

String formatearFechaHora(DateTime fecha) {
  final local = fecha.toLocal();
  return '${dosDigitos(local.day)}/${dosDigitos(local.month)}/${local.year} '
      '${dosDigitos(local.hour)}:${dosDigitos(local.minute)}';
}

String formatearNumero(double valor) {
  final negativo = valor < 0;
  final partes = valor.abs().toStringAsFixed(2).split('.');
  final entero = partes.first;
  final grupo = StringBuffer();
  for (var i = 0; i < entero.length; i++) {
    if (i > 0 && (entero.length - i) % 3 == 0) grupo.write('.');
    grupo.write(entero[i]);
  }
  return '${negativo ? '-' : ''}$grupo,${partes.last}';
}

/// Acepta "189,50", "189.50" o "1.234,50".
double? parsearDecimal(String texto) {
  var limpio = texto.trim().replaceAll(' ', '');
  if (limpio.isEmpty) return null;
  if (limpio.contains(',') && limpio.contains('.')) {
    limpio = limpio.replaceAll('.', '').replaceAll(',', '.');
  } else if (limpio.contains(',')) {
    limpio = limpio.replaceAll('.', '').replaceAll(',', '.');
  } else if ('.'.allMatches(limpio).length > 1) {
    limpio = limpio.replaceAll('.', '');
  }
  return double.tryParse(limpio);
}
