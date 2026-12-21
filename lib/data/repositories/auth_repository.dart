import 'package:sqflite/sqflite.dart';

import '../../core/seguridad/password_hasher.dart';
import '../database/app_database.dart';
import '../models/enums.dart';
import '../models/modelos.dart';

/// Error de autenticacion con un mensaje apto para mostrar al usuario.
class AuthException implements Exception {
  const AuthException(this.mensaje);

  final String mensaje;

  @override
  String toString() => mensaje;
}

/// Login local y manejo de la sesion activa.
class AuthRepository {
  AuthRepository(this._baseDatos);

  final AppDatabase _baseDatos;

  static const String claveSesion = 'sesion_usuario_id';
  static const String claveDiasAlerta = 'dias_alerta_devolucion';

  Future<Usuario> iniciarSesion({
    required String correo,
    required String contrasena,
  }) async {
    final correoLimpio = correo.trim().toLowerCase();
    if (correoLimpio.isEmpty || contrasena.isEmpty) {
      throw const AuthException('Escribe tu correo y tu contraseña.');
    }

    final db = await _baseDatos.database;
    final filas = await db.query(
      'usuarios',
      where: 'correo = ?',
      whereArgs: <Object?>[correoLimpio],
      limit: 1,
    );
    if (filas.isEmpty) {
      throw const AuthException('Correo o contraseña incorrectos.');
    }

    final usuario = Usuario.fromMap(filas.first);
    if (!PasswordHasher.verificar(contrasena, usuario.contrasenaHash)) {
      throw const AuthException('Correo o contraseña incorrectos.');
    }
    if (!usuario.activo) {
      throw const AuthException(
        'Tu cuenta está desactivada. Contacta al administrador.',
      );
    }

    await _guardarSesion(db, usuario.id);
    return usuario;
  }

  /// Indica si ya existe al menos una cuenta registrada.
  Future<bool> hayUsuarios() async {
    final db = await _baseDatos.database;
    final filas = await db.rawQuery('SELECT COUNT(*) AS total FROM usuarios');
    return ((filas.first['total'] as int?) ?? 0) > 0;
  }

  /// Crea la primera cuenta (administrador) cuando la base esta vacia.
  Future<Usuario> crearAdministradorInicial({
    required String nombre,
    required String correo,
    required String contrasena,
  }) async {
    final nombreLimpio = nombre.trim();
    final correoLimpio = correo.trim().toLowerCase();
    if (nombreLimpio.isEmpty) {
      throw const AuthException('Escribe el nombre del administrador.');
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(correoLimpio)) {
      throw const AuthException('Escribe un correo válido.');
    }
    if (contrasena.length < 8) {
      throw const AuthException(
        'La contraseña debe tener al menos 8 caracteres.',
      );
    }

    final db = await _baseDatos.database;
    if (await hayUsuarios()) {
      throw const AuthException(
        'Ya existe una cuenta registrada. Inicia sesión.',
      );
    }

    final ahora = DateTime.now().toUtc().toIso8601String();
    final id = await db.insert('usuarios', <String, Object?>{
      'nombre': nombreLimpio,
      'correo': correoLimpio,
      'contrasena_hash': PasswordHasher.hash(contrasena),
      'rol': Rol.administrador.valorDb,
      'activo': 1,
      'creado_en': ahora,
      'actualizado_en': ahora,
    });
    final filas = await db.query(
      'usuarios',
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    return Usuario.fromMap(filas.first);
  }

  Future<Usuario?> recuperarSesion() async {
    final db = await _baseDatos.database;
    final filas = await db.query(
      'configuracion',
      columns: <String>['valor'],
      where: 'clave = ?',
      whereArgs: <Object?>[claveSesion],
      limit: 1,
    );
    if (filas.isEmpty) return null;

    final id = int.tryParse((filas.first['valor'] as String?) ?? '');
    if (id == null) {
      await _borrarSesion(db);
      return null;
    }

    final usuarios = await db.query(
      'usuarios',
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    if (usuarios.isEmpty) {
      await _borrarSesion(db);
      return null;
    }

    final usuario = Usuario.fromMap(usuarios.first);
    if (!usuario.activo) {
      await _borrarSesion(db);
      return null;
    }
    return usuario;
  }

  Future<void> cerrarSesion() async {
    final db = await _baseDatos.database;
    await _borrarSesion(db);
  }

  Future<void> _guardarSesion(Database db, int usuarioId) async {
    await db.insert(
      'configuracion',
      <String, Object?>{
        'clave': claveSesion,
        'valor': usuarioId.toString(),
        'actualizado_en': DateTime.now().toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> _borrarSesion(Database db) async {
    await db.delete(
      'configuracion',
      where: 'clave = ?',
      whereArgs: <Object?>[claveSesion],
    );
  }
}
