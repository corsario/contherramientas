import 'package:flutter_test/flutter_test.dart';
import 'package:obras_control/data/database/app_database.dart';
import 'package:obras_control/data/models/entradas.dart';
import 'package:obras_control/data/models/enums.dart';
import 'package:obras_control/data/models/modelos.dart';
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
  late HerramientasRepository herramientas;
  late ObrasRepository obras;
  late TrabajadoresRepository trabajadores;
  late MovimientosRepository movimientos;
  late AuthRepository auth;
  late Usuario admin;
  late Usuario almacenista;

  setUp(() async {
    base = AppDatabase.custom(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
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
  });

  tearDown(() async {
    await base.cerrar();
  });

  test('lista las herramientas con filtros por ubicacion, estado y texto',
      () async {
    final todas = await herramientas.listar();
    expect(todas.length, 16);

    final enAlmacen = await herramientas.listar(
      ubicacionTipo: UbicacionTipo.almacenCentral,
    );
    expect(enAlmacen, isNotEmpty);
    expect(
      enAlmacen.every(
        (vista) => vista.herramienta.ubicacionTipo == UbicacionTipo.almacenCentral,
      ),
      isTrue,
    );

    final obra1 = (await obras.listar())
        .firstWhere((obra) => obra.codigo == 'OB-001');
    final enObra1 = await herramientas.listar(
      ubicacionTipo: UbicacionTipo.obra,
      ubicacionId: obra1.id,
    );
    expect(enObra1, isNotEmpty);
    expect(
      enObra1.every((vista) => vista.herramienta.ubicacionId == obra1.id),
      isTrue,
    );
    expect(enObra1.any((vista) => vista.obraNombre == obra1.nombre), isTrue);

    final porCodigo = await herramientas.listar(busqueda: 'her-001');
    expect(porCodigo.single.herramienta.nombre, 'Taladro percutor');
    expect(porCodigo.single.trabajadorNombre, 'Luis Ramírez');

    final asignadas = await herramientas.listar(
      estado: EstadoHerramienta.asignada,
    );
    expect(asignadas, isNotEmpty);
    expect(
      asignadas.every((vista) => vista.herramienta.trabajadorId != null),
      isTrue,
    );

    final medicion = await herramientas.listar(
      categoria: CategoriaHerramienta.medicion,
    );
    expect(medicion, isNotEmpty);
    expect(
      medicion.every(
        (vista) => vista.herramienta.categoria == CategoriaHerramienta.medicion,
      ),
      isTrue,
    );
  });

  test('registra una herramienta y su movimiento de ingreso inicial', () async {
    final id = await herramientas.crear(
      DatosHerramienta(
        codigo: 'her-900',
        nombre: 'Taladro de prueba',
        categoria: CategoriaHerramienta.electrica,
        marca: 'Bosch',
        modelo: 'GSB',
        valorCompra: 150.5,
        cantidad: 9,
        estado: EstadoHerramienta.disponible,
        ubicacionTipo: UbicacionTipo.almacenCentral,
      ),
      admin,
    );
    final vista = await herramientas.obtenerVista(id);
    expect(vista, isNotNull);
    expect(vista!.herramienta.codigo, 'HER-900');
    expect(vista.herramienta.nombre, 'Taladro de prueba');
    // Las herramientas individuales siempre quedan con cantidad 1.
    expect(vista.herramienta.esPorCantidad, isFalse);
    expect(vista.herramienta.cantidad, 1);
    expect(vista.ubicacionNombre, 'Almacén central');

    final kardex = await movimientos.listarPorHerramienta(id);
    expect(kardex.length, 1);
    expect(kardex.single.tipo, TipoMovimiento.ingreso);
    expect(kardex.single.cantidad, 1);
    expect(kardex.single.destinoNombre, 'Almacén central');
    expect(kardex.single.usuarioNombre, admin.nombre);
  });

  test('controla lotes por cantidad y asigna responsable en una obra',
      () async {
    final obra = (await obras.listar(
      estado: EstadoObra.activa,
      activa: true,
    ))
        .first;
    final trabajador =
        (await trabajadores.listar(activo: true)).first.trabajador;

    final loteId = await herramientas.crear(
      DatosHerramienta(
        codigo: 'HER-901',
        nombre: 'Conos de prueba',
        categoria: CategoriaHerramienta.otra,
        esPorCantidad: true,
        cantidad: 12,
        estado: EstadoHerramienta.disponible,
        ubicacionTipo: UbicacionTipo.obra,
        ubicacionId: obra.id,
      ),
      admin,
    );
    final lote = (await herramientas.obtenerVista(loteId))!;
    expect(lote.herramienta.esPorCantidad, isTrue);
    expect(lote.herramienta.cantidad, 12);
    expect(lote.obraNombre, obra.nombre);
    expect(lote.ubicacionNombre, contains(obra.nombre));

    final asignadaId = await herramientas.crear(
      DatosHerramienta(
        codigo: 'HER-902',
        nombre: 'Taladro asignado',
        categoria: CategoriaHerramienta.electrica,
        estado: EstadoHerramienta.asignada,
        ubicacionTipo: UbicacionTipo.obra,
        ubicacionId: obra.id,
        trabajadorId: trabajador.id,
      ),
      admin,
    );
    final asignada = (await herramientas.obtenerVista(asignadaId))!;
    expect(asignada.herramienta.trabajadorId, trabajador.id);
    expect(asignada.trabajadorNombre, trabajador.nombre);
  });

  test('rechaza estados, ubicaciones, codigos y permisos invalidos', () async {
    await expectLater(
      herramientas.crear(
        DatosHerramienta(
          codigo: 'HER-903',
          nombre: 'Sin trabajador',
          categoria: CategoriaHerramienta.manual,
          estado: EstadoHerramienta.asignada,
          ubicacionTipo: UbicacionTipo.almacenCentral,
        ),
        admin,
      ),
      throwsA(
        isA<DatosException>().having(
          (error) => error.mensaje,
          'mensaje',
          contains('trabajador'),
        ),
      ),
    );

    await expectLater(
      herramientas.crear(
        DatosHerramienta(
          codigo: 'HER-904',
          nombre: 'Sin obra',
          categoria: CategoriaHerramienta.manual,
          estado: EstadoHerramienta.disponible,
          ubicacionTipo: UbicacionTipo.obra,
        ),
        admin,
      ),
      throwsA(
        isA<DatosException>().having(
          (error) => error.mensaje,
          'mensaje',
          contains('obra'),
        ),
      ),
    );

    final obraFinalizada =
        (await obras.listar(estado: EstadoObra.finalizada)).single;
    await expectLater(
      herramientas.crear(
        DatosHerramienta(
          codigo: 'HER-905',
          nombre: 'En obra cerrada',
          categoria: CategoriaHerramienta.manual,
          estado: EstadoHerramienta.disponible,
          ubicacionTipo: UbicacionTipo.obra,
          ubicacionId: obraFinalizada.id,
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
      herramientas.crear(
        DatosHerramienta(
          codigo: 'HER-001',
          nombre: 'Duplicada',
          categoria: CategoriaHerramienta.manual,
          estado: EstadoHerramienta.disponible,
          ubicacionTipo: UbicacionTipo.almacenCentral,
        ),
        admin,
      ),
      throwsA(
        isA<DatosException>().having(
          (error) => error.mensaje,
          'mensaje',
          contains('HER-001'),
        ),
      ),
    );

    await expectLater(
      herramientas.crear(
        DatosHerramienta(
          codigo: 'HER-906',
          nombre: 'Lote invalido',
          categoria: CategoriaHerramienta.otra,
          esPorCantidad: true,
          cantidad: 0,
          estado: EstadoHerramienta.disponible,
          ubicacionTipo: UbicacionTipo.almacenCentral,
        ),
        admin,
      ),
      throwsA(isA<DatosException>()),
    );

    await expectLater(
      herramientas.crear(
        DatosHerramienta(
          codigo: 'HER-907',
          nombre: 'Sin permiso',
          categoria: CategoriaHerramienta.manual,
          estado: EstadoHerramienta.disponible,
          ubicacionTipo: UbicacionTipo.almacenCentral,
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

  test('actualiza solo cuando hay cambios y registra ajustes en el kardex',
      () async {
    final id = await herramientas.crear(
      DatosHerramienta(
        codigo: 'HER-910',
        nombre: 'Pulidora de prueba',
        categoria: CategoriaHerramienta.electrica,
        estado: EstadoHerramienta.disponible,
        ubicacionTipo: UbicacionTipo.almacenCentral,
      ),
      admin,
    );
    const sinCambios = DatosHerramienta(
      codigo: 'HER-910',
      nombre: 'Pulidora de prueba',
      categoria: CategoriaHerramienta.electrica,
      estado: EstadoHerramienta.disponible,
      ubicacionTipo: UbicacionTipo.almacenCentral,
    );

    expect(await herramientas.actualizar(id, sinCambios, admin), isFalse);
    expect((await movimientos.listarPorHerramienta(id)).length, 1);

    final cambiado = await herramientas.actualizar(
      id,
      const DatosHerramienta(
        codigo: 'HER-910',
        nombre: 'Pulidora de prueba',
        categoria: CategoriaHerramienta.electrica,
        estado: EstadoHerramienta.enMantenimiento,
        ubicacionTipo: UbicacionTipo.almacenCentral,
        observaciones: 'Motor revisado',
      ),
      admin,
      motivoCambio: 'Revisión preventiva',
    );
    expect(cambiado, isTrue);

    final vista = (await herramientas.obtenerVista(id))!;
    expect(vista.herramienta.estado, EstadoHerramienta.enMantenimiento);
    expect(vista.herramienta.observaciones, 'Motor revisado');

    final kardex = await movimientos.listarPorHerramienta(id);
    expect(kardex.length, 2);
    expect(kardex.first.tipo, TipoMovimiento.ajuste);
    expect(
      kardex.first.estadoResultante,
      EstadoHerramienta.enMantenimiento.valorDb,
    );
    expect(kardex.first.observaciones, contains('Revisión preventiva'));
  });

  test('da de baja sin eliminar y conserva el historial completo', () async {
    final id = await herramientas.crear(
      DatosHerramienta(
        codigo: 'HER-920',
        nombre: 'Herramienta de baja',
        categoria: CategoriaHerramienta.manual,
        estado: EstadoHerramienta.disponible,
        ubicacionTipo: UbicacionTipo.almacenCentral,
      ),
      admin,
    );

    expect(await herramientas.darDeBaja(id, admin), isTrue);
    final vista = (await herramientas.obtenerVista(id))!;
    expect(vista.herramienta.estado, EstadoHerramienta.baja);
    expect(vista.herramienta.trabajadorId, isNull);
    expect(await herramientas.darDeBaja(id, admin), isFalse);

    final kardex = await movimientos.listarPorHerramienta(id);
    expect(kardex.length, 2);
    expect(kardex.first.tipo, TipoMovimiento.ajuste);
    expect(kardex.first.estadoResultante, EstadoHerramienta.baja.valorDb);

    await expectLater(
      herramientas.darDeBaja(id, almacenista),
      throwsA(isA<DatosException>()),
    );
  });
}
