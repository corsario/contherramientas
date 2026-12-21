import 'package:flutter_test/flutter_test.dart';
import 'package:obras_control/data/database/app_database.dart';
import 'package:obras_control/data/models/enums.dart';
import 'package:obras_control/data/models/modelos.dart';
import 'package:obras_control/data/repositories/auth_repository.dart';
import 'package:obras_control/data/repositories/datos_exception.dart';
import 'package:obras_control/data/repositories/herramientas_repository.dart';
import 'package:obras_control/data/repositories/obras_repository.dart';
import 'package:obras_control/data/repositories/traslados_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/seed_datos.dart';

void main() {
  sqfliteFfiInit();

  late AppDatabase base;
  late TrasladosRepository traslados;
  late HerramientasRepository herramientas;
  late ObrasRepository obras;
  late AuthRepository auth;
  late Usuario admin;
  late Usuario consulta;

  setUp(() async {
    base = AppDatabase.custom(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    traslados = TrasladosRepository(base);
    herramientas = HerramientasRepository(base);
    obras = ObrasRepository(base);
    auth = AuthRepository(base);
    await SeedDatos.insertar(await base.database);
    admin = await auth.iniciarSesion(
      correo: 'admin@obrascontrol.app',
      contrasena: 'Admin123!',
    );
    consulta = await auth.iniciarSesion(
      correo: 'consulta@obrascontrol.app',
      contrasena: 'Consulta123!',
    );
  });

  tearDown(() async {
    await base.cerrar();
  });

  Future<int> _crearSolicitud() async {
    final disponible = (await herramientas.listar(
      estado: EstadoHerramienta.disponible,
    ))
        .first;
    final obra = (await obras.listar(
      estado: EstadoObra.activa,
      activa: true,
    ))
        .first;
    return traslados.crearSolicitud(
      origenTipo: UbicacionTipo.almacenCentral,
      origenNombre: 'Almacén central',
      destinoTipo: UbicacionTipo.obra,
      destinoId: obra.id,
      destinoNombre: 'Obra: ${obra.nombre}',
      herramientaIds: <int>[disponible.herramienta.id],
      usuario: admin,
    );
  }

  test('crearSolicitud marca herramientas en traslado y registra movimiento',
      () async {
    final id = await _crearSolicitud();
    final traslado = await traslados.obtener(id);
    expect(traslado, isNotNull);
    expect(traslado!.estado, EstadoTraslado.solicitud);
    final detalles = await traslados.detalles(id);
    expect(detalles.length, 1);

    final herramienta = (await herramientas.obtenerVista(detalles.first.herramientaId))!;
    expect(herramienta.herramienta.estado, EstadoHerramienta.enTraslado);
  });

  test('enviar cambia a en transito', () async {
    final id = await _crearSolicitud();
    await traslados.enviar(id, admin);
    final traslado = await traslados.obtener(id);
    expect(traslado!.estado, EstadoTraslado.enTransito);
    expect(traslado.fechaEnvio, isNotNull);
  });

  test('recibir actualiza ubicacion de herramientas al destino', () async {
    final id = await _crearSolicitud();
    final detalles = await traslados.detalles(id);
    final herramientaId = detalles.first.herramientaId;
    final traslado = (await traslados.obtener(id))!;
    await traslados.enviar(id, admin);
    await traslados.recibir(id, admin);
    final recibido = await traslados.obtener(id);
    expect(recibido!.estado, EstadoTraslado.recibido);
    expect(recibido.fechaRecepcion, isNotNull);

    final vista = (await herramientas.obtenerVista(herramientaId))!;
    expect(vista.herramienta.estado, EstadoHerramienta.disponible);
    expect(vista.herramienta.ubicacionTipo, traslado.destinoTipo);
    expect(vista.herramienta.ubicacionId, traslado.destinoId);
    expect(vista.herramienta.trabajadorId, isNull);
  });

  test('cancelar devuelve herramientas a disponible', () async {
    final id = await _crearSolicitud();
    final detalles = await traslados.detalles(id);
    final herramientaId = detalles.first.herramientaId;
    await traslados.cancelar(id, admin);
    final traslado = await traslados.obtener(id);
    expect(traslado!.estado, EstadoTraslado.cancelado);
    final vista = (await herramientas.obtenerVista(herramientaId))!;
    expect(vista.herramienta.estado, EstadoHerramienta.disponible);
  });

  test('rechaza enviar sin solicitud y recibir sin transito', () async {
    final id = await _crearSolicitud();
    await expectLater(
      traslados.recibir(id, admin),
      throwsA(isA<DatosException>()),
    );
    await traslados.enviar(id, admin);
    await expectLater(
      traslados.enviar(id, admin),
      throwsA(isA<DatosException>()),
    );
  });

  test('permisos: consulta no puede gestionar traslados', () async {
    await expectLater(
      traslados.crearSolicitud(
        origenTipo: UbicacionTipo.almacenCentral,
        origenNombre: 'Almacén central',
        destinoTipo: UbicacionTipo.almacenCentral,
        destinoNombre: 'Almacén central',
        herramientaIds: <int>[],
        usuario: consulta,
      ),
      throwsA(isA<DatosException>()),
    );
  });
}
