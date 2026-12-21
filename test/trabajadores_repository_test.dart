import 'package:flutter_test/flutter_test.dart';
import 'package:obras_control/data/database/app_database.dart';
import 'package:obras_control/data/models/entradas.dart';
import 'package:obras_control/data/models/enums.dart';
import 'package:obras_control/data/models/modelos.dart';
import 'package:obras_control/data/repositories/auth_repository.dart';
import 'package:obras_control/data/repositories/datos_exception.dart';
import 'package:obras_control/data/repositories/obras_repository.dart';
import 'package:obras_control/data/repositories/trabajadores_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/seed_datos.dart';

void main() {
  sqfliteFfiInit();

  late AppDatabase base;
  late TrabajadoresRepository trabajadores;
  late ObrasRepository obras;
  late AuthRepository auth;
  late Usuario admin;
  late Usuario almacenista;

  setUp(() async {
    base = AppDatabase.custom(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    trabajadores = TrabajadoresRepository(base);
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

  test('lista trabajadores con su obra y herramientas asignadas', () async {
    final todos = await trabajadores.listar();
    expect(todos.length, 5);
    expect(todos.every((vista) => vista.trabajador.activo), isTrue);

    final luis = todos.firstWhere(
      (vista) => vista.trabajador.documentoIdentidad == 'V-14.582.301',
    );
    expect(luis.trabajador.nombre, 'Luis Ramírez');
    expect(luis.obraNombre, 'Residencial Los Álamos');
    expect(luis.herramientasAsignadas, 1);

    final obra1 = (await obras.listar())
        .firstWhere((obra) => obra.codigo == 'OB-001');
    final deObra1 = await trabajadores.listar(obraId: obra1.id);
    expect(deObra1.length, 2);
    expect(
      deObra1.every((vista) => vista.trabajador.obraAsignadaId == obra1.id),
      isTrue,
    );

    final electricistas = await trabajadores.listar(busqueda: 'electricista');
    expect(electricistas.single.trabajador.nombre, 'Marta Salas');

    final inactivos = await trabajadores.listar(activo: false);
    expect(inactivos, isEmpty);
  });

  test('crea, edita y desactiva un trabajador con documento unico', () async {
    final obra = (await obras.listar(
      estado: EstadoObra.activa,
      activa: true,
    ))
        .first;

    final id = await trabajadores.crear(
      DatosTrabajador(
        nombre: '  Ana Torres ',
        documentoIdentidad: 'v-99.000.111',
        cargo: 'Soldadora',
        telefono: '+58 400-000-0000',
        obraAsignadaId: obra.id,
      ),
      admin,
    );
    final vista = (await trabajadores.obtenerVista(id))!;
    expect(vista.trabajador.nombre, 'Ana Torres');
    expect(vista.trabajador.documentoIdentidad, 'V-99.000.111');
    expect(vista.trabajador.activo, isTrue);
    expect(vista.obraNombre, obra.nombre);
    expect(vista.herramientasAsignadas, 0);

    await expectLater(
      trabajadores.crear(
        DatosTrabajador(
          nombre: 'Duplicada',
          documentoIdentidad: 'V-99.000.111',
        ),
        admin,
      ),
      throwsA(
        isA<DatosException>().having(
          (error) => error.mensaje,
          'mensaje',
          contains('V-99.000.111'),
        ),
      ),
    );

    await trabajadores.actualizar(
      id,
      DatosTrabajador(
        nombre: 'Ana Torres',
        documentoIdentidad: 'V-99.000.111',
        cargo: 'Supervisora',
        obraAsignadaId: null,
      ),
      admin,
    );
    final editado = (await trabajadores.obtenerVista(id))!;
    expect(editado.trabajador.cargo, 'Supervisora');
    expect(editado.trabajador.obraAsignadaId, isNull);
    expect(editado.obraNombreVisible, 'Sin obra asignada');

    await trabajadores.cambiarActivo(id, false, admin);
    expect((await trabajadores.obtenerVista(id))!.trabajador.activo, isFalse);
    expect(
      (await trabajadores.listar(activo: false))
          .any((vista) => vista.trabajador.id == id),
      isTrue,
    );

    await trabajadores.cambiarActivo(id, true, admin);
    expect((await trabajadores.obtenerVista(id))!.trabajador.activo, isTrue);
  });

  test('valida documento, obra activa y permisos', () async {
    await expectLater(
      trabajadores.crear(
        DatosTrabajador(nombre: 'Sin documento', documentoIdentidad: '   '),
        admin,
      ),
      throwsA(isA<DatosException>()),
    );

    await expectLater(
      trabajadores.crear(
        DatosTrabajador(nombre: '   ', documentoIdentidad: 'V-88.000.111'),
        admin,
      ),
      throwsA(isA<DatosException>()),
    );

    final obraFinalizada =
        (await obras.listar(estado: EstadoObra.finalizada)).single;
    await expectLater(
      trabajadores.crear(
        DatosTrabajador(
          nombre: 'En obra cerrada',
          documentoIdentidad: 'V-88.000.222',
          obraAsignadaId: obraFinalizada.id,
        ),
        admin,
      ),
      throwsA(
        isA<DatosException>().having(
          (error) => error.mensaje,
          'mensaje',
          contains('no está activa'),
        ),
      ),
    );

    await expectLater(
      trabajadores.crear(
        DatosTrabajador(
          nombre: 'Sin permiso',
          documentoIdentidad: 'V-88.000.333',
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
  });
}
