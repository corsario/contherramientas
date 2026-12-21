import 'package:flutter_test/flutter_test.dart';

import 'package:obras_control/core/formato.dart';

void main() {
  group('fechaIsoDia', () {
    test('conserva solo la fecha sin zona horaria', () {
      final fecha = DateTime(2026, 3, 5, 23, 30);
      expect(fechaIsoDia(fecha), '2026-03-05');
    });

    test('devuelve null para null', () {
      expect(fechaIsoDia(null), isNull);
    });
  });

  group('formatearFecha', () {
    test('formatea con dos digitos', () {
      expect(formatearFecha(DateTime(2026, 1, 9)), '09/01/2026');
    });

    test('devuelve guion para null', () {
      expect(formatearFecha(null), '—');
    });
  });

  group('parsearDecimal', () {
    test('acepta coma decimal', () {
      expect(parsearDecimal('189,50'), 189.5);
    });

    test('acepta punto decimal', () {
      expect(parsearDecimal('189.50'), 189.5);
    });

    test('acepta separador de miles con coma', () {
      expect(parsearDecimal('1.234,50'), 1234.5);
    });

    test('devuelve null para texto invalido', () {
      expect(parsearDecimal('abc'), isNull);
    });

    test('devuelve null para vacio', () {
      expect(parsearDecimal('   '), isNull);
    });
  });

  group('formatearNumero', () {
    test('formatea con separadores', () {
      expect(formatearNumero(1234.5), '1.234,50');
    });
  });
}
