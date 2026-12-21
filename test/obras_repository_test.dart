import 'package:flutter_test/flutter_test.dart';
import 'package:obras_control/data/database/app_database.dart';
import 'package:obras_control/data/models/entradas.dart';
import 'package:obras_control/data/models/enums.dart';
import 'package:obras_control/data/models/modelos.dart';
import 'package:obras_control/data/repositories/auth_repository.dart';
import 'package:obras_control/data/repositories/datos_exception.dart';
import 'package:obras_control/data/repositories/obras_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/seed_datos.dart';

void main() {
  sqfliteFfiInit();

  late AppDatabase base;
  late ObrasRepository obras;
  late AuthRepository auth;
  late Usuario admin;
  late Usuario almacenista;

  setUp(() async {
    base = AppDatabase.custom(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    obras = ObrasRepository(base);
    auth = AuthRepository(base);
    await SeedDatos.insertar(await base.database);
    admin = await auth.iniciarSesion(
      correo: 'admin@obrascontrol.app',
      contrasena: 'Admin123!',
    );
    almacenista = await auth.iniciarSesion(
      correo: 'almacen@obrascontrol.app',
      contrasena: 'Almacen123!',
    );
  });

  tearDown(() async {
    await base.cerrar();
  });

  test('lista las obras de ejemplo con filtros y busqueda', () async {
    final todas = await obras.listar();
    expect(todas.length, 3);
    expect(
      todas.map((obra) => obra.codigo).toList(),
      containsAll(<String>['OB-001', 'OB-002', 'OB-003']),
    );
    // Las obras activas se listan primero.
    expect(todas.first.estado, EstadoObra.activa);

    final finalizadas = await obras.listar(estado: EstadoObra.finalizada);
    expect(finalizadas.single.codigo, 'OB-003');

    final busqueda = await obras.listar(busqueda: 'puente');
    expect(busqueda.single.codigo, 'OB-002');

    final inactivas = await obras.listar(activa: false);
    expect(inactivas, isEmpty);
  });

  test('crea, edita y desactiva una obra respetando el codigo unico',
      () async {
    final id = await obras.crear(
      DatosObra(
        nombre: '  Torre Norte  ',
        codigo: ' ob-004 ',
        direccion: 'Calle 1',
        responsable: 'Ing. Pérez',
        fechaInicio: DateTime(2026, 1, 10),
        fechaFin: DateTime(2026, 6, 30),
        estado: EstadoObra.activa,
      ),
      admin,
    );
    final creada = await obras.obtener(id);
    expect(creada, isNotNull);
    expect(creada!.nombre, 'Torre Norte');
    expect(creada.codigo, 'OB-004');
    expect(creada.direccion, 'Calle 1');
    expect(creada.estado, EstadoObra.activa);
    expect(creada.activo, isTrue);

    await expectLater(
      obras.crear(
        DatosObra(
          nombre: 'Duplicada',
          codigo: 'OB-004',
          estado: EstadoObra.activa,
        ),
        admin,
      ),
      throwsA(
        isA<DatosException>().having(
          (error) => error.mensaje,
          'mensaje',
          contains('OB-004'),
        ),
      ),
    );

    await obras.actualizar(
      id,
      DatosObra(
        nombre: 'Torre Norte II',
        codigo: 'OB-004',
        direccion: '',
        responsable: '',
        fechaInicio: DateTime(2026, 1, 10),
        fechaFin: DateTime(2026, 7, 15),
        estado: EstadoObra.pausada,
      ),
      admin,
    );
    final editada = await obras.obtener(id);
    expect(editada!.nombre, 'Torre Norte II');
    expect(editada.estado, EstadoObra.pausada);
    expect(editada.direccion, isEmpty);
    expect(editada.responsable, isEmpty);
    expect(editada.fechaFin, DateTime(2026, 7, 15));

    await obras.cambiarActivo(id, false, admin);
    expect((await obras.obtener(id))!.activo, isFalse);
    await obras.cambiarActivo(id, true, admin);
    expect((await obras.obtener(id))!.activo, isTrue);
  });

  test('valida fechas, datos obligatorios y permisos', () async {
    await expectLater(
      obras.crear(
        DatosObra(
          nombre: 'Fechas malas',
          codigo: 'OB-005',
          fechaInicio: DateTime(2026, 5, 1),
          fechaFin: DateTime(2026, 4, 1),
          estado: EstadoObra.activa,
        ),
        admin,
      ),
      throwsA(
        isA<DatosException>().having(
          (error) => error.mensaje,
          'mensaje',
          contains('fecha de fin'),
        ),
      ),
    );

    await expectLater(
      obras.crear(
        DatosObra(nombre: '   ', codigo: 'OB-006', estado: EstadoObra.activa),
        admin,
      ),
      throwsA(isA<DatosException>()),
    );

    await expectLater(
      obras.crear(
        DatosObra(
          nombre: 'Sin permiso',
          codigo: 'OB-007',
          estado: EstadoObra.activa,
        ),
        almacenista,
      ),
      throwsA(
        isA<DatosException>().having(
          (error) => error.mensaje,
          'mensaje',
          contains('permiso'),
        ),
      ),
    );

    await expectLater(
      obras.actualizar(
        9999,
        DatosObra(
          nombre: 'Inexistente',
          codigo: 'OB-998',
          estado: EstadoObra.activa,
        ),
        admin,
      ),
      throwsA(
        isA<DatosException>().having(
          (error) => error.mensaje,
          'mensaje',
          contains('ya no existe'),
        ),
      ),
    );
  });
}
