import 'package:flutter_test/flutter_test.dart';
import 'package:obras_control/data/database/app_database.dart';
import 'package:obras_control/data/models/enums.dart';
import 'package:obras_control/data/repositories/auth_repository.dart';
import 'package:obras_control/data/repositories/resumen_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/seed_datos.dart';

void main() {
  sqfliteFfiInit();

  late AppDatabase base;
  late AuthRepository auth;
  late ResumenRepository resumen;

  setUp(() async {
    base = AppDatabase.custom(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    auth = AuthRepository(base);
    resumen = ResumenRepository(base);
    await base.database;
    await SeedDatos.insertar(await base.database);
  });

  tearDown(() async {
    await base.cerrar();
  });

  test('crea las siete tablas del modelo de datos', () async {
    final db = await base.database;
    final filas = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%'",
    );
    final nombres = filas.map((fila) => fila['name'] as String).toSet();

    expect(
      nombres,
      containsAll(<String>[
        'obras',
        'herramientas',
        'trabajadores',
        'movimientos',
        'traslados',
        'detalle_traslado',
        'usuarios',
      ]),
    );
    expect(nombres, contains('configuracion'));
  });

  test('carga los datos de ejemplo coherentes', () async {
    final conteo = await resumen.contarRegistros();
    expect(conteo['obras'], 3);
    expect(conteo['herramientas'], 16);
    expect(conteo['trabajadores'], 5);
    expect(conteo['usuarios'], 3);
    expect(conteo['traslados'], 3);
    expect(conteo['detalle_traslado'], 3);
    expect(conteo['movimientos'], 30);

    final db = await base.database;

    final porEstado = <String, int>{};
    final filasEstado = await db.rawQuery(
      'SELECT estado, COUNT(*) AS total FROM herramientas GROUP BY estado',
    );
    for (final fila in filasEstado) {
      porEstado[fila['estado'] as String] = fila['total'] as int;
    }
    expect(porEstado['disponible'], 7);
    expect(porEstado['asignada'], 3);
    expect(porEstado['en_traslado'], 2);
    expect(porEstado['en_mantenimiento'], 1);
    expect(porEstado['danada'], 1);
    expect(porEstado['perdida'], 1);
    expect(porEstado['baja'], 1);

    final traslados = await db.query('traslados', orderBy: 'id');
    expect(
      traslados.map((fila) => fila['estado']).toList(),
      <String>['en_transito', 'recibido', 'solicitud'],
    );

    final nivel = await db.query(
      'herramientas',
      where: 'codigo = ?',
      whereArgs: <Object?>['HER-009'],
    );
    expect(nivel.single['ubicacion_tipo'], 'obra');
    expect(nivel.single['ubicacion_id'], 2);
    expect(nivel.single['estado'], 'disponible');

    final trasladoPendiente = await db.query(
      'herramientas',
      where: 'codigo = ?',
      whereArgs: <Object?>['HER-011'],
    );
    expect(trasladoPendiente.single['estado'], 'en_traslado');

    final roles = await db.query('usuarios', orderBy: 'id');
    expect(
      roles.map((fila) => fila['rol']).toList(),
      <String>['administrador', 'almacenista', 'consulta'],
    );
  });

  test('permite iniciar sesion con los tres roles y rechaza malas claves',
      () async {
    final admin = await auth.iniciarSesion(
      correo: 'ADMIN@obrascontrol.app ',
      contrasena: 'Admin123!',
    );
    expect(admin.rol, Rol.administrador);
    expect(admin.nombre, 'Laura Mendoza');

    final almacen = await auth.iniciarSesion(
      correo: 'almacen@obrascontrol.app',
      contrasena: 'Almacen123!',
    );
    expect(almacen.rol, Rol.almacenista);

    final consulta = await auth.iniciarSesion(
      correo: 'consulta@obrascontrol.app',
      contrasena: 'Consulta123!',
    );
    expect(consulta.rol, Rol.consulta);

    await expectLater(
      auth.iniciarSesion(
        correo: 'admin@obrascontrol.app',
        contrasena: 'clave-incorrecta',
      ),
      throwsA(
        isA<AuthException>().having(
          (error) => error.mensaje,
          'mensaje',
          contains('incorrectos'),
        ),
      ),
    );

    await expectLater(
      auth.iniciarSesion(
        correo: 'noexiste@obrascontrol.app',
        contrasena: 'Admin123!',
      ),
      throwsA(isA<AuthException>()),
    );

    await expectLater(
      auth.iniciarSesion(correo: '  ', contrasena: ''),
      throwsA(isA<AuthException>()),
    );
  });

  test('guarda la sesion, la recupera y la borra al cerrar', () async {
    expect(await auth.recuperarSesion(), isNull);

    final usuario = await auth.iniciarSesion(
      correo: 'almacen@obrascontrol.app',
      contrasena: 'Almacen123!',
    );

    final otraInstancia = AuthRepository(base);
    final recuperado = await otraInstancia.recuperarSesion();
    expect(recuperado?.id, usuario.id);
    expect(recuperado?.correo, 'almacen@obrascontrol.app');

    await otraInstancia.cerrarSesion();
    expect(await auth.recuperarSesion(), isNull);
  });

  test('bloquea cuentas desactivadas y nunca guarda contrasenas en texto plano',
      () async {
    final db = await base.database;
    final usuarios = await db.query('usuarios');
    for (final fila in usuarios) {
      final hash = fila['contrasena_hash'] as String;
      expect(hash, startsWith(r'pbkdf2_sha256$'));
      expect(hash.contains('Admin123!'), isFalse);
      expect(hash.contains('Almacen123!'), isFalse);
      expect(hash.contains('Consulta123!'), isFalse);
    }

    await db.update(
      'usuarios',
      <String, Object?>{'activo': 0},
      where: 'correo = ?',
      whereArgs: <Object?>['consulta@obrascontrol.app'],
    );

    await expectLater(
      auth.iniciarSesion(
        correo: 'consulta@obrascontrol.app',
        contrasena: 'Consulta123!',
      ),
      throwsA(
        isA<AuthException>().having(
          (error) => error.mensaje,
          'mensaje',
          contains('desactivada'),
        ),
      ),
    );
  });

  test('los movimientos son inmutables y protegen obras, herramientas y trabajadores',
      () async {
    final db = await base.database;

    final antes = await db.query(
      'movimientos',
      where: 'id = ?',
      whereArgs: <Object?>[1],
    );

    await expectLater(
      db.update(
        'movimientos',
        <String, Object?>{'observaciones': 'intento de cambio'},
        where: 'id = ?',
        whereArgs: <Object?>[1],
      ),
      throwsA(isA<Exception>()),
    );
    await expectLater(
      db.delete('movimientos', where: 'id = ?', whereArgs: <Object?>[1]),
      throwsA(isA<Exception>()),
    );

    final despues = await db.query(
      'movimientos',
      where: 'id = ?',
      whereArgs: <Object?>[1],
    );
    expect(despues.single['observaciones'], antes.single['observaciones']);

    await expectLater(
      db.delete('herramientas', where: 'id = ?', whereArgs: <Object?>[1]),
      throwsA(isA<Exception>()),
    );
    await expectLater(
      db.delete('obras', where: 'id = ?', whereArgs: <Object?>[1]),
      throwsA(isA<Exception>()),
    );
    await expectLater(
      db.delete('trabajadores', where: 'id = ?', whereArgs: <Object?>[1]),
      throwsA(isA<Exception>()),
    );

    // Desactivar si esta permitido.
    final filas = await db.update(
      'obras',
      <String, Object?>{'activo': 0},
      where: 'id = ?',
      whereArgs: <Object?>[1],
    );
    expect(filas, 1);
  });

  test('las restricciones impiden estados y ubicaciones invalidas', () async {
    final db = await base.database;

    // Una herramienta individual no puede tener cantidad mayor que 1.
    await expectLater(
      db.update(
        'herramientas',
        <String, Object?>{'cantidad': 2},
        where: 'id = ?',
        whereArgs: <Object?>[1],
      ),
      throwsA(isA<Exception>()),
    );

    // Asignada sin trabajador responsable.
    await expectLater(
      db.update(
        'herramientas',
        <String, Object?>{'estado': 'asignada', 'trabajador_id': null},
        where: 'id = ?',
        whereArgs: <Object?>[2],
      ),
      throwsA(isA<Exception>()),
    );

    // Ubicada en obra sin indicar cual obra.
    await expectLater(
      db.update(
        'herramientas',
        <String, Object?>{'ubicacion_tipo': 'obra', 'ubicacion_id': null},
        where: 'id = ?',
        whereArgs: <Object?>[2],
      ),
      throwsA(isA<Exception>()),
    );

    // Codigo de herramienta duplicado.
    await expectLater(
      db.insert('herramientas', <String, Object?>{
        'codigo': 'HER-001',
        'nombre': 'Duplicada',
        'categoria': 'manual',
        'estado': 'disponible',
        'ubicacion_tipo': 'almacen_central',
        'creado_en': DateTime.now().toUtc().toIso8601String(),
        'actualizado_en': DateTime.now().toUtc().toIso8601String(),
      }),
      throwsA(isA<Exception>()),
    );

    // Correo duplicado sin distinguir mayusculas.
    await expectLater(
      db.insert('usuarios', <String, Object?>{
        'nombre': 'Otra Laura',
        'correo': 'ADMIN@OBRASCONTROL.APP',
        'contrasena_hash': r'pbkdf2_sha256$1$x$y',
        'rol': 'consulta',
        'activo': 1,
        'creado_en': DateTime.now().toUtc().toIso8601String(),
        'actualizado_en': DateTime.now().toUtc().toIso8601String(),
      }),
      throwsA(isA<Exception>()),
    );
  });
}
