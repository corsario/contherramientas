import 'package:flutter_test/flutter_test.dart';
import 'package:obras_control/core/seguridad/password_hasher.dart';

void main() {
  group('PasswordHasher', () {
    test('genera un hash PBKDF2 verificable y con sal distinta', () {
      final primero = PasswordHasher.hash('Secreta123!', iteraciones: 100);
      final segundo = PasswordHasher.hash('Secreta123!', iteraciones: 100);

      expect(primero, isNot(equals(segundo)));
      expect(PasswordHasher.verificar('Secreta123!', primero), isTrue);
      expect(PasswordHasher.verificar('Secreta123!', segundo), isTrue);
      expect(PasswordHasher.verificar('OtraClave123!', primero), isFalse);

      final partes = primero.split(r'$');
      expect(partes, hasLength(4));
      expect(partes[0], 'pbkdf2_sha256');
      expect(partes[1], '100');
    });

    test('rechaza hashes con formato invalido', () {
      expect(PasswordHasher.verificar('x', 'texto-plano'), isFalse);
      expect(PasswordHasher.verificar('x', r'pbkdf2_sha256$0$abc$def'), isFalse);
      expect(PasswordHasher.verificar('x', r'pbkdf2_sha256$10$%%%$%%%'), isFalse);
    });
  });
}
