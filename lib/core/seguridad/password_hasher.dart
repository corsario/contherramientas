import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// Hash de contraseñas con PBKDF2-HMAC-SHA256 y sal aleatoria.
///
/// Formato almacenado: `pbkdf2_sha256$iteraciones$salBase64$hashBase64`.
class PasswordHasher {
  PasswordHasher._();

  static const String algoritmo = 'pbkdf2_sha256';
  static const int iteracionesPorDefecto = 15000;
  static const int longitudSal = 16;
  static const int longitudClave = 32;
  static const int _maximoIteraciones = 1000000;

  static String hash(
    String contrasena, {
    int iteraciones = iteracionesPorDefecto,
  }) {
    if (iteraciones < 1 || iteraciones > _maximoIteraciones) {
      throw ArgumentError.value(iteraciones, 'iteraciones');
    }
    final aleatorio = Random.secure();
    final sal = List<int>.generate(longitudSal, (_) => aleatorio.nextInt(256));
    final derivada = _derivar(contrasena, sal, iteraciones);
    return <String>[
      algoritmo,
      iteraciones.toString(),
      base64Encode(sal),
      derivada,
    ].join(r'$');
  }

  static bool verificar(String contrasena, String hashAlmacenado) {
    final partes = hashAlmacenado.split(r'$');
    if (partes.length != 4 || partes[0] != algoritmo) {
      return false;
    }
    final iteraciones = int.tryParse(partes[1]);
    if (iteraciones == null ||
        iteraciones < 1 ||
        iteraciones > _maximoIteraciones) {
      return false;
    }
    try {
      final sal = base64Decode(partes[2]);
      final esperada = base64Decode(partes[3]);
      final calculada = base64Decode(_derivar(contrasena, sal, iteraciones));
      return _tiempoConstante(calculada, esperada);
    } on FormatException {
      return false;
    }
  }

  static String _derivar(String contrasena, List<int> sal, int iteraciones) {
    final hmac = Hmac(sha256, utf8.encode(contrasena));
    final bloques = (longitudClave / 32).ceil();
    final resultado = <int>[];
    for (var bloque = 1; bloque <= bloques; bloque++) {
      final entrada = <int>[
        ...sal,
        (bloque >> 24) & 0xff,
        (bloque >> 16) & 0xff,
        (bloque >> 8) & 0xff,
        bloque & 0xff,
      ];
      var u = hmac.convert(entrada).bytes;
      final t = List<int>.from(u);
      for (var i = 1; i < iteraciones; i++) {
        u = hmac.convert(u).bytes;
        for (var j = 0; j < t.length; j++) {
          t[j] ^= u[j];
        }
      }
      resultado.addAll(t);
    }
    return base64Encode(resultado.sublist(0, longitudClave));
  }

  static bool _tiempoConstante(List<int> a, List<int> b) {
    var diferencia = a.length ^ b.length;
    final menor = a.length < b.length ? a.length : b.length;
    for (var i = 0; i < menor; i++) {
      diferencia |= a[i] ^ b[i];
    }
    return diferencia == 0;
  }
}
