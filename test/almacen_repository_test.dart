import 'package:flutter_test/flutter_test.dart';
import 'package:obras_control/data/database/app_database.dart';
import 'package:obras_control/data/models/enums.dart';
import 'package:obras_control/data/models/modelos.dart';
import 'package:obras_control/data/repositories/almacen_repository.dart';
import 'package:obras_control/data/repositories/auth_repository.dart';
import 'package:obras_control/data/repositories/datos_exception.dart';
import 'package:obras_control/data/repositories/herramientas_repository.dart';
import 'package:obras_control/data/repositories/movimientos_repository.dart';
import 'package:obras_control/data/repositories/obras_repository.dart';
import 'package:obras_control/data/repositories/trabajadores_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/seed_datos.dart';

void main() {
  sqfliteFfiInit();

  late AppDatabase base;
  late AlmacenRepository almacen;
  late HerramientasRepository herramientas;
  late ObrasRepository obras;
  late TrabajadoresRepository trabajadores;
  late MovimientosRepository movimientos;
  late AuthRepository auth;
  late Usuario admin;
  late Usuario almacenista;
  late Usuario consulta;

  setUp(() async {
    base = AppDatabase.custom(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    almacen = AlmacenRepository(base);
    herramientas = HerramientasRepository(base);
    obras = ObrasRepository(base);
    trabajadores = TrabajadoresRepository(base);
    movimientos = MovimientosRepository(base);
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
    consulta = await auth.iniciarSesion(
      correo: 'consulta@obrascontrol.app',
      contrasena: 'Consulta123!',
    );
  });

  tearDown(() async {
    await base.cerrar();
  });

  test('salida asigna la herramienta y registra movimiento de salida', () async {
    final disponible = (await herramientas.listar(
      estado: EstadoHerramienta.disponible,
    ))
        .first;
    final obra = (await obras.listar(
      estado: EstadoObra.activa,
      activa: true,
    ))
        .first;
    final trabajadorVista = (await trabajadores.listar(activo: true)).firstWhere(
      (vista) =>
          vista.trabajador.obraAsignadaId == null ||
          vista.trabajador.obraAsignadaId == obra.id,
    );
    final trabajador = trabajadorVista.trabajador;

    await almacen.salida(
      herramientaId: disponible.herramienta.id,
      obraId: obra.id,
      trabajadorId: trabajador.id,
      usuario: admin,
    );

    final vista = (await herramientas.obtenerVista(disponible.herramienta.id))!;
    expect(vista.herramienta.estado, EstadoHerramienta.asignada);
    expect(vista.herramienta.ubicacionTipo, UbicacionTipo.obra);
    expect(vista.herramienta.ubicacionId, obra.id);
    expect(vista.herramienta.trabajadorId, trabajador.id);

    final kardex = await movimientos.listarPorHerramienta(
      disponible.herramienta.id,
    );
    expect(kardex.first.tipo, TipoMovimiento.salida);
    expect(kardex.first.trabajadorNombre, trabajador.nombre);
  });

  test('salida rechaza herramienta no disponible, obra inactiva y trabajador',
      () async {
    final asignada = (await herramientas.listar(
      estado: EstadoHerramienta.asignada,
    ))
        .first;
    final obra = (await obras.listar(
      estado: EstadoObra.activa,
      activa: true,
    ))
        .first;
    final trabajador = (await trabajadores.listar(activo: true)).first.trabajador;

    await expectLater(
      almacen.salida(
        herramientaId: asignada.herramienta.id,
        obraId: obra.id,
        trabajadorId: trabajador.id,
        usuario: admin,
      ),
      throwsA(isA<DatosException>()),
    );

    final finalizada = (await obras.listar(estado: EstadoObra.finalizada)).single;
    final disponible = (await herramientas.listar(
      estado: EstadoHerramienta.disponible,
    ))
        .first;
    await expectLater(
      almacen.salida(
        herramientaId: disponible.herramienta.id,
        obraId: finalizada.id,
        trabajadorId: trabajador.id,
        usuario: admin,
      ),
      throwsA(isA<DatosException>()),
    );
  });

  test('devolucion conserva ubicacion y deja estado de llegada', () async {
    final asignada = (await herramientas.listar(
      estado: EstadoHerramienta.asignada,
    ))
        .first;

    await almacen.devolucion(
      herramientaId: asignada.herramienta.id,
      estadoLlegada: EstadoHerramienta.danada,
      usuario: admin,
      observaciones: 'Llegó dañada',
    );

    final vista = (await herramientas.obtenerVista(asignada.herramienta.id))!;
    expect(vista.herramienta.estado, EstadoHerramienta.danada);
    expect(vista.herramienta.trabajadorId, isNull);
    expect(vista.herramienta.ubicacionTipo, UbicacionTipo.obra);

    final kardex = await movimientos.listarPorHerramienta(
      asignada.herramienta.id,
    );
    expect(kardex.first.tipo, TipoMovimiento.devolucion);
    expect(kardex.first.estadoResultante, EstadoHerramienta.danada.valorDb);
  });

  test('devolucion rechaza herramienta no asignada', () async {
    final disponible = (await herramientas.listar(
      estado: EstadoHerramienta.disponible,
    ))
        .first;
    await expectLater(
      almacen.devolucion(
        herramientaId: disponible.herramienta.id,
        estadoLlegada: EstadoHerramienta.disponible,
        usuario: admin,
      ),
      throwsA(isA<DatosException>()),
    );
  });

  test('permisos: almacenista puede, consulta no', () async {
    final disponible = (await herramientas.listar(
      estado: EstadoHerramienta.disponible,
    ))
        .first;
    final obra = (await obras.listar(
      estado: EstadoObra.activa,
      activa: true,
    ))
        .first;
    final trabajador = (await trabajadores.listar(activo: true))
        .firstWhere(
          (vista) =>
              vista.trabajador.obraAsignadaId == null ||
              vista.trabajador.obraAsignadaId == obra.id,
        )
        .trabajador;

    await expectLater(
      almacen.salida(
        herramientaId: disponible.herramienta.id,
        obraId: obra.id,
        trabajadorId: trabajador.id,
        usuario: almacenista,
      ),
      completes,
    );

    final otra = (await herramientas.listar(
      estado: EstadoHerramienta.disponible,
    ))
        .first;
    await expectLater(
      almacen.salida(
        herramientaId: otra.herramienta.id,
        obraId: obra.id,
        trabajadorId: trabajador.id,
        usuario: consulta,
      ),
      throwsA(isA<DatosException>()),
    );
  });
}
