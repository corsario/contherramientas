import 'package:obras_control/core/seguridad/password_hasher.dart';
import 'package:obras_control/data/models/enums.dart';
import 'package:sqflite/sqflite.dart';

/// Fixture de pruebas: usuarios, obras y herramientas coherentes.
///
/// Solo existe para los tests; la aplicacion arranca con la base vacia.
/// Contiene usuarios de los tres roles, tres obras, cinco trabajadores,
/// dieciseis herramientas, tres traslados y sus movimientos de kardex.
class SeedDatos {
  SeedDatos._();

  static Future<void> insertar(Database db) async {
    await _Sembrador(db).ejecutar();
  }
}

class _Sembrador {
  _Sembrador(this.db);

  final Database db;
  final DateTime ahora = DateTime.now().toUtc();
  final Map<int, String> _obras = <int, String>{};
  final Map<int, String> _trabajadores = <int, String>{};

  late final Map<String, Object?> _uAdmin;
  late final Map<String, Object?> _uAlmacen;

  DateTime _hace(int dias, {int horas = 0}) =>
      ahora.subtract(Duration(days: dias, hours: horas));

  String _iso(DateTime fecha) => fecha.toUtc().toIso8601String();

  String _dia(DateTime fecha) => _iso(fecha).substring(0, 10);

  String _nombreObra(int id) => 'Obra: ${_obras[id]}';

  Future<void> ejecutar() async {
    // ---------------------------------------------------------------------
    // Usuarios de ejemplo (contrasenas guardadas con PBKDF2 + sal).
    // ---------------------------------------------------------------------
    final adminId = await _insertarUsuario(
      nombre: 'Laura Mendoza',
      correo: 'admin@obrascontrol.app',
      contrasena: 'Admin123!',
      rol: Rol.administrador,
      creadoEn: _hace(120),
    );
    _uAdmin = <String, Object?>{
      'id': adminId,
      'nombre': 'Laura Mendoza',
      'correo': 'admin@obrascontrol.app',
      'rol': Rol.administrador.valorDb,
    };

    final almacenId = await _insertarUsuario(
      nombre: 'Carlos Pérez',
      correo: 'almacen@obrascontrol.app',
      contrasena: 'Almacen123!',
      rol: Rol.almacenista,
      creadoEn: _hace(110),
    );
    _uAlmacen = <String, Object?>{
      'id': almacenId,
      'nombre': 'Carlos Pérez',
      'correo': 'almacen@obrascontrol.app',
      'rol': Rol.almacenista.valorDb,
    };

    // La cuenta de consulta existe para probar el modo solo lectura.
    await _insertarUsuario(
      nombre: 'Ana Gómez',
      correo: 'consulta@obrascontrol.app',
      contrasena: 'Consulta123!',
      rol: Rol.consulta,
      creadoEn: _hace(100),
    );

    await db.insert('configuracion', <String, Object?>{
      'clave': 'dias_alerta_devolucion',
      'valor': '7',
      'actualizado_en': _iso(ahora),
    });

    // ---------------------------------------------------------------------
    // Obras.
    // ---------------------------------------------------------------------
    final o1 = await _insertarObra(
      nombre: 'Residencial Los Álamos',
      codigo: 'OB-001',
      direccion: 'Av. Los Álamos 120, Zona Norte',
      responsable: 'Ing. Laura Méndez',
      fechaInicio: _dia(_hace(60)),
      fechaFin: _dia(ahora.add(const Duration(days: 120))),
      estado: EstadoObra.activa,
      creadoEn: _hace(100),
    );
    final o2 = await _insertarObra(
      nombre: 'Puente Río Verde',
      codigo: 'OB-002',
      direccion: 'Carretera Troncal km 18',
      responsable: 'Ing. Carlos Rivas',
      fechaInicio: _dia(_hace(20)),
      fechaFin: _dia(ahora.add(const Duration(days: 180))),
      estado: EstadoObra.activa,
      creadoEn: _hace(100),
    );
    final o3 = await _insertarObra(
      nombre: 'Centro Comercial Mirador',
      codigo: 'OB-003',
      direccion: 'Calle Mirador 45, Sector Centro',
      responsable: 'Arq. Sofía Torres',
      fechaInicio: _dia(_hace(240)),
      fechaFin: _dia(_hace(10)),
      estado: EstadoObra.finalizada,
      creadoEn: _hace(250),
    );

    // ---------------------------------------------------------------------
    // Trabajadores.
    // ---------------------------------------------------------------------
    final t1 = await _insertarTrabajador(
      nombre: 'Luis Ramírez',
      documento: 'V-14.582.301',
      cargo: 'Maestro de obra',
      telefono: '+58 412-555-0101',
      obraAsignadaId: o1,
      creadoEn: _hace(90),
    );
    final t2 = await _insertarTrabajador(
      nombre: 'Marta Salas',
      documento: 'V-17.903.442',
      cargo: 'Electricista',
      telefono: '+58 414-555-0102',
      obraAsignadaId: o1,
      creadoEn: _hace(88),
    );
    final t3 = await _insertarTrabajador(
      nombre: 'Jorge Castillo',
      documento: 'V-12.774.815',
      cargo: 'Oficial de construcción',
      telefono: '+58 424-555-0103',
      obraAsignadaId: o2,
      creadoEn: _hace(70),
    );
    final t4 = await _insertarTrabajador(
      nombre: 'Pedro Núñez',
      documento: 'V-19.240.664',
      cargo: 'Operador de maquinaria',
      telefono: '+58 416-555-0104',
      obraAsignadaId: o2,
      creadoEn: _hace(65),
    );
    await _insertarTrabajador(
      nombre: 'Elena Vargas',
      documento: 'V-15.118.927',
      cargo: 'Supervisora de obra',
      telefono: '+58 412-555-0105',
      obraAsignadaId: o3,
      creadoEn: _hace(230),
    );

    // ---------------------------------------------------------------------
    // Herramientas y su kardex inicial.
    // ---------------------------------------------------------------------

    // HER-001: comprada en almacén central y asignada a Luis en obra 1.
    final h1 = await _insertarHerramienta(
      codigo: 'HER-001',
      nombre: 'Taladro percutor',
      categoria: CategoriaHerramienta.electrica,
      marca: 'Bosch',
      modelo: 'GSB 20-2',
      numeroSerie: 'BSH-88412',
      fechaCompra: _hace(55),
      valorCompra: 189.50,
      observaciones: 'Incluye maletín y juego de brocas.',
      estado: EstadoHerramienta.asignada,
      ubicacionTipo: UbicacionTipo.obra,
      ubicacionId: o1,
      trabajadorId: t1,
      creadoEn: _hace(54),
    );
    await _ingreso(
      herramientaId: h1,
      codigo: 'HER-001',
      nombre: 'Taladro percutor',
      cantidad: 1,
      destinoTipo: UbicacionTipo.almacenCentral,
      fecha: _hace(54),
      usuario: _uAdmin,
    );
    await _salida(
      herramientaId: h1,
      codigo: 'HER-001',
      nombre: 'Taladro percutor',
      cantidad: 1,
      origenTipo: UbicacionTipo.almacenCentral,
      origenId: null,
      obraId: o1,
      trabajadorId: t1,
      fecha: _hace(30),
      usuario: _uAlmacen,
      observaciones: 'Asignado para perforaciones en la losa del nivel 2.',
    );

    // HER-002: andamio disponible en el almacén de la obra 1.
    final h2 = await _insertarHerramienta(
      codigo: 'HER-002',
      nombre: 'Andamio metálico 1,50 m',
      categoria: CategoriaHerramienta.andamios,
      marca: 'Genérica',
      modelo: 'AM-150',
      fechaCompra: _hace(50),
      valorCompra: 420,
      observaciones: 'Andamio metálico para fachada.',
      estado: EstadoHerramienta.disponible,
      ubicacionTipo: UbicacionTipo.obra,
      ubicacionId: o1,
      creadoEn: _hace(49),
    );
    await _ingreso(
      herramientaId: h2,
      codigo: 'HER-002',
      nombre: 'Andamio metálico 1,50 m',
      cantidad: 1,
      destinoTipo: UbicacionTipo.obra,
      destinoId: o1,
      fecha: _hace(49),
      usuario: _uAdmin,
    );

    // HER-003: lote de 3 cintas métricas.
    final h3 = await _insertarHerramienta(
      codigo: 'HER-003',
      nombre: 'Cinta métrica 8 m',
      categoria: CategoriaHerramienta.medicion,
      marca: 'Stanley',
      modelo: 'PowerLock 8m',
      fechaCompra: _hace(40),
      valorCompra: 54,
      observaciones: 'Lote de 3 cintas métricas.',
      esPorCantidad: true,
      cantidad: 3,
      estado: EstadoHerramienta.disponible,
      ubicacionTipo: UbicacionTipo.obra,
      ubicacionId: o1,
      creadoEn: _hace(40),
    );
    await _ingreso(
      herramientaId: h3,
      codigo: 'HER-003',
      nombre: 'Cinta métrica 8 m',
      cantidad: 3,
      destinoTipo: UbicacionTipo.obra,
      destinoId: o1,
      fecha: _hace(40),
      usuario: _uAdmin,
    );

    // HER-004: lote de 50 pares de guantes.
    final h4 = await _insertarHerramienta(
      codigo: 'HER-004',
      nombre: 'Guantes de seguridad',
      categoria: CategoriaHerramienta.otra,
      marca: 'Vulcano',
      modelo: 'VG-200',
      fechaCompra: _hace(25),
      valorCompra: 125,
      observaciones: 'Lote de 50 pares de guantes.',
      esPorCantidad: true,
      cantidad: 50,
      estado: EstadoHerramienta.disponible,
      ubicacionTipo: UbicacionTipo.obra,
      ubicacionId: o1,
      creadoEn: _hace(25),
    );
    await _ingreso(
      herramientaId: h4,
      codigo: 'HER-004',
      nombre: 'Guantes de seguridad',
      cantidad: 50,
      destinoTipo: UbicacionTipo.obra,
      destinoId: o1,
      fecha: _hace(25),
      usuario: _uAdmin,
      observaciones: 'Compra por lote para protección del personal.',
    );

    // HER-005: martillo disponible en obra 1.
    final h5 = await _insertarHerramienta(
      codigo: 'HER-005',
      nombre: 'Martillo de carpintero',
      categoria: CategoriaHerramienta.manual,
      marca: 'Bellota',
      modelo: 'M-16',
      fechaCompra: _hace(40),
      valorCompra: 24.90,
      estado: EstadoHerramienta.disponible,
      ubicacionTipo: UbicacionTipo.obra,
      ubicacionId: o1,
      creadoEn: _hace(40),
    );
    await _ingreso(
      herramientaId: h5,
      codigo: 'HER-005',
      nombre: 'Martillo de carpintero',
      cantidad: 1,
      destinoTipo: UbicacionTipo.obra,
      destinoId: o1,
      fecha: _hace(40),
      usuario: _uAdmin,
    );

    // HER-006: mezcladora en mantenimiento en obra 2.
    final h6 = await _insertarHerramienta(
      codigo: 'HER-006',
      nombre: 'Mezcladora portátil',
      categoria: CategoriaHerramienta.maquinaria,
      marca: 'Truper',
      modelo: 'MZ-150',
      numeroSerie: 'TRP-MZ-150-4471',
      fechaCompra: _hace(18),
      valorCompra: 610,
      observaciones: 'Equipo nuevo con falla de fábrica; pendiente de revisión.',
      estado: EstadoHerramienta.enMantenimiento,
      ubicacionTipo: UbicacionTipo.obra,
      ubicacionId: o2,
      creadoEn: _hace(18),
    );
    await _ingreso(
      herramientaId: h6,
      codigo: 'HER-006',
      nombre: 'Mezcladora portátil',
      cantidad: 1,
      destinoTipo: UbicacionTipo.obra,
      destinoId: o2,
      fecha: _hace(18),
      usuario: _uAdmin,
      estado: EstadoHerramienta.enMantenimiento,
      observaciones: 'Recibida con falla de fábrica. Queda en mantenimiento.',
    );

    // HER-007: lote de 20 conos asignado a Jorge en obra 2.
    final h7 = await _insertarHerramienta(
      codigo: 'HER-007',
      nombre: 'Conos de señalización',
      categoria: CategoriaHerramienta.otra,
      marca: 'Vulcano',
      modelo: 'CS-70',
      fechaCompra: _hace(19),
      valorCompra: 180,
      observaciones: 'Lote de 20 conos naranjas.',
      esPorCantidad: true,
      cantidad: 20,
      estado: EstadoHerramienta.asignada,
      ubicacionTipo: UbicacionTipo.obra,
      ubicacionId: o2,
      trabajadorId: t3,
      creadoEn: _hace(19),
    );
    await _ingreso(
      herramientaId: h7,
      codigo: 'HER-007',
      nombre: 'Conos de señalización',
      cantidad: 20,
      destinoTipo: UbicacionTipo.obra,
      destinoId: o2,
      fecha: _hace(19),
      usuario: _uAdmin,
    );
    await _salida(
      herramientaId: h7,
      codigo: 'HER-007',
      nombre: 'Conos de señalización',
      cantidad: 20,
      origenTipo: UbicacionTipo.obra,
      origenId: o2,
      obraId: o2,
      trabajadorId: t3,
      fecha: _hace(12),
      usuario: _uAlmacen,
      observaciones: 'Asignados para señalización del frente de excavación.',
    );

    // HER-008: rotomartillo en tránsito (traslado 1) hacia obra 2.
    final h8 = await _insertarHerramienta(
      codigo: 'HER-008',
      nombre: 'Rotomartillo SDS-Plus',
      categoria: CategoriaHerramienta.electrica,
      marca: 'DeWalt',
      modelo: 'D25333K',
      numeroSerie: 'DW-25333-9012',
      fechaCompra: _hace(28),
      valorCompra: 310,
      observaciones: 'Equipo nuevo para perforación de concreto.',
      estado: EstadoHerramienta.enTraslado,
      ubicacionTipo: UbicacionTipo.almacenCentral,
      creadoEn: _hace(28),
    );
    await _ingreso(
      herramientaId: h8,
      codigo: 'HER-008',
      nombre: 'Rotomartillo SDS-Plus',
      cantidad: 1,
      destinoTipo: UbicacionTipo.almacenCentral,
      fecha: _hace(28),
      usuario: _uAdmin,
    );

    // HER-009: nivel topográfico recibido en obra 2 (traslado 2).
    final h9 = await _insertarHerramienta(
      codigo: 'HER-009',
      nombre: 'Nivel topográfico automático',
      categoria: CategoriaHerramienta.medicion,
      marca: 'Leica',
      modelo: 'NA720',
      numeroSerie: 'LC-NA720-3318',
      fechaCompra: _hace(45),
      valorCompra: 890,
      observaciones: 'Equipo calibrado; incluye estuche rígido y trípode.',
      estado: EstadoHerramienta.disponible,
      ubicacionTipo: UbicacionTipo.obra,
      ubicacionId: o2,
      creadoEn: _hace(45),
    );
    await _ingreso(
      herramientaId: h9,
      codigo: 'HER-009',
      nombre: 'Nivel topográfico automático',
      cantidad: 1,
      destinoTipo: UbicacionTipo.almacenCentral,
      fecha: _hace(45),
      usuario: _uAdmin,
    );

    // HER-010: pulidora disponible en almacén central.
    final h10 = await _insertarHerramienta(
      codigo: 'HER-010',
      nombre: 'Pulidora angular 4 1/2"',
      categoria: CategoriaHerramienta.electrica,
      marca: 'Makita',
      modelo: 'GA4030',
      numeroSerie: 'MK-GA4030-7781',
      fechaCompra: _hace(22),
      valorCompra: 120,
      estado: EstadoHerramienta.disponible,
      ubicacionTipo: UbicacionTipo.almacenCentral,
      creadoEn: _hace(22),
    );
    await _ingreso(
      herramientaId: h10,
      codigo: 'HER-010',
      nombre: 'Pulidora angular 4 1/2"',
      cantidad: 1,
      destinoTipo: UbicacionTipo.almacenCentral,
      fecha: _hace(22),
      usuario: _uAdmin,
    );

    // HER-011: escalera con solicitud de traslado pendiente (traslado 3).
    final h11 = await _insertarHerramienta(
      codigo: 'HER-011',
      nombre: 'Escalera telescópica 3,8 m',
      categoria: CategoriaHerramienta.andamios,
      marca: 'Werner',
      modelo: 'MT-17',
      fechaCompra: _hace(33),
      valorCompra: 560,
      observaciones: 'Escalera telescópica de aluminio.',
      estado: EstadoHerramienta.enTraslado,
      ubicacionTipo: UbicacionTipo.almacenCentral,
      creadoEn: _hace(33),
    );
    await _ingreso(
      herramientaId: h11,
      codigo: 'HER-011',
      nombre: 'Escalera telescópica 3,8 m',
      cantidad: 1,
      destinoTipo: UbicacionTipo.almacenCentral,
      fecha: _hace(33),
      usuario: _uAdmin,
    );

    // HER-012: devuelta dañada por Marta; está en el almacén de obra 1.
    final h12 = await _insertarHerramienta(
      codigo: 'HER-012',
      nombre: 'Juego de llaves combinadas',
      categoria: CategoriaHerramienta.manual,
      marca: 'Stanley',
      modelo: 'STHT-15',
      fechaCompra: _hace(58),
      valorCompra: 65,
      observaciones: 'Cremallera dañada; requiere reparación.',
      estado: EstadoHerramienta.danada,
      ubicacionTipo: UbicacionTipo.obra,
      ubicacionId: o1,
      creadoEn: _hace(58),
    );
    await _ingreso(
      herramientaId: h12,
      codigo: 'HER-012',
      nombre: 'Juego de llaves combinadas',
      cantidad: 1,
      destinoTipo: UbicacionTipo.obra,
      destinoId: o1,
      fecha: _hace(58),
      usuario: _uAdmin,
    );
    await _salida(
      herramientaId: h12,
      codigo: 'HER-012',
      nombre: 'Juego de llaves combinadas',
      cantidad: 1,
      origenTipo: UbicacionTipo.obra,
      origenId: o1,
      obraId: o1,
      trabajadorId: t2,
      fecha: _hace(20),
      usuario: _uAlmacen,
    );
    await _devolucion(
      herramientaId: h12,
      codigo: 'HER-012',
      nombre: 'Juego de llaves combinadas',
      cantidad: 1,
      obraId: o1,
      trabajadorId: t2,
      fecha: _hace(3),
      usuario: _uAlmacen,
      estadoLlegada: EstadoHerramienta.danada,
      observaciones: 'Devuelto con la cremallera dañada.',
    );

    // HER-013: taladro reportado como perdido por Luis en obra 1.
    final h13 = await _insertarHerramienta(
      codigo: 'HER-013',
      nombre: 'Taladro inalámbrico 20V',
      categoria: CategoriaHerramienta.electrica,
      marca: 'Makita',
      modelo: 'DHP484',
      numeroSerie: 'MK-DHP484-2207',
      fechaCompra: _hace(52),
      valorCompra: 245,
      observaciones: 'Reportado como perdido por el trabajador.',
      estado: EstadoHerramienta.perdida,
      ubicacionTipo: UbicacionTipo.obra,
      ubicacionId: o1,
      creadoEn: _hace(52),
    );
    await _ingreso(
      herramientaId: h13,
      codigo: 'HER-013',
      nombre: 'Taladro inalámbrico 20V',
      cantidad: 1,
      destinoTipo: UbicacionTipo.obra,
      destinoId: o1,
      fecha: _hace(52),
      usuario: _uAdmin,
    );
    await _salida(
      herramientaId: h13,
      codigo: 'HER-013',
      nombre: 'Taladro inalámbrico 20V',
      cantidad: 1,
      origenTipo: UbicacionTipo.obra,
      origenId: o1,
      obraId: o1,
      trabajadorId: t1,
      fecha: _hace(27),
      usuario: _uAlmacen,
    );
    await _insertarMovimiento(
      herramientaId: h13,
      herramientaCodigo: 'HER-013',
      herramientaNombre: 'Taladro inalámbrico 20V',
      tipo: TipoMovimiento.ajuste,
      cantidad: 1,
      origenTipo: 'trabajador',
      origenId: t1,
      origenNombre: _trabajadores[t1]!,
      destinoTipo: 'ajuste',
      destinoId: null,
      destinoNombre: 'Pérdida reportada',
      trabajadorId: t1,
      trabajadorNombre: _trabajadores[t1],
      estadoResultante: EstadoHerramienta.perdida,
      usuario: _uAdmin,
      fecha: _hace(5),
      observaciones:
          'No se encontró al cierre de la jornada. Se reporta como pérdida.',
    );

    // HER-014: hormigonera dada de baja.
    final h14 = await _insertarHerramienta(
      codigo: 'HER-014',
      nombre: 'Hormigonera de volteo',
      categoria: CategoriaHerramienta.maquinaria,
      marca: 'Truper',
      modelo: 'HM-9',
      fechaCompra: _hace(200),
      valorCompra: 380,
      observaciones: 'Dada de baja por desgaste irreparable.',
      estado: EstadoHerramienta.baja,
      ubicacionTipo: UbicacionTipo.almacenCentral,
      creadoEn: _hace(200),
    );
    await _ingreso(
      herramientaId: h14,
      codigo: 'HER-014',
      nombre: 'Hormigonera de volteo',
      cantidad: 1,
      destinoTipo: UbicacionTipo.almacenCentral,
      fecha: _hace(200),
      usuario: _uAdmin,
    );
    await _insertarMovimiento(
      herramientaId: h14,
      herramientaCodigo: 'HER-014',
      herramientaNombre: 'Hormigonera de volteo',
      tipo: TipoMovimiento.ajuste,
      cantidad: 1,
      origenTipo: UbicacionTipo.almacenCentral.valorDb,
      origenId: null,
      origenNombre: 'Almacén central',
      destinoTipo: 'baja',
      destinoId: null,
      destinoNombre: 'Baja de inventario',
      estadoResultante: EstadoHerramienta.baja,
      usuario: _uAdmin,
      fecha: _hace(8),
      observaciones: 'Desgaste irreparable; se autoriza la baja.',
    );

    // HER-015: lámpara asignada a Pedro en obra 2.
    final h15 = await _insertarHerramienta(
      codigo: 'HER-015',
      nombre: 'Lámpara portátil LED',
      categoria: CategoriaHerramienta.electrica,
      marca: 'Truper',
      modelo: 'LAMP-30',
      fechaCompra: _hace(16),
      valorCompra: 38.50,
      estado: EstadoHerramienta.asignada,
      ubicacionTipo: UbicacionTipo.obra,
      ubicacionId: o2,
      trabajadorId: t4,
      creadoEn: _hace(16),
    );
    await _ingreso(
      herramientaId: h15,
      codigo: 'HER-015',
      nombre: 'Lámpara portátil LED',
      cantidad: 1,
      destinoTipo: UbicacionTipo.obra,
      destinoId: o2,
      fecha: _hace(16),
      usuario: _uAdmin,
    );
    await _salida(
      herramientaId: h15,
      codigo: 'HER-015',
      nombre: 'Lámpara portátil LED',
      cantidad: 1,
      origenTipo: UbicacionTipo.obra,
      origenId: o2,
      obraId: o2,
      trabajadorId: t4,
      fecha: _hace(4),
      usuario: _uAlmacen,
      observaciones: 'Para trabajos nocturnos en el frente de hormigonado.',
    );

    // HER-016: carretilla que quedó en la obra finalizada.
    final h16 = await _insertarHerramienta(
      codigo: 'HER-016',
      nombre: 'Carretilla de obra',
      categoria: CategoriaHerramienta.manual,
      marca: 'Truper',
      modelo: 'TR-100',
      fechaCompra: _hace(100),
      valorCompra: 95,
      observaciones: 'Pendiente de traslado al cierre de la obra.',
      estado: EstadoHerramienta.disponible,
      ubicacionTipo: UbicacionTipo.obra,
      ubicacionId: o3,
      creadoEn: _hace(100),
    );
    await _ingreso(
      herramientaId: h16,
      codigo: 'HER-016',
      nombre: 'Carretilla de obra',
      cantidad: 1,
      destinoTipo: UbicacionTipo.obra,
      destinoId: o3,
      fecha: _hace(100),
      usuario: _uAdmin,
    );

    // ---------------------------------------------------------------------
    // Traslado 1: en tránsito del almacén central a Puente Río Verde.
    // ---------------------------------------------------------------------
    final tr1 = await _insertarTraslado(
      origenTipo: UbicacionTipo.almacenCentral,
      origenId: null,
      origenNombre: 'Almacén central',
      destinoTipo: UbicacionTipo.obra,
      destinoId: o2,
      destinoNombre: _nombreObra(o2),
      estado: EstadoTraslado.enTransito,
      responsableEnvia: 'Carlos Pérez',
      responsableRecibe: 'Jorge Castillo',
      fechaSolicitud: _hace(2),
      fechaEnvio: _hace(1),
      fechaRecepcion: null,
      observaciones:
          'Traslado por carretera. Pendiente de recepción en la obra.',
      usuarioSolicitaId: adminId,
      usuarioEnviaId: almacenId,
      usuarioRecibeId: null,
    );
    await _insertarDetalle(
      trasladoId: tr1,
      herramientaId: h8,
      cantidad: 1,
      estadoPrevio: EstadoHerramienta.disponible,
      observaciones: 'Equipo nuevo para perforación de concreto.',
    );
    await _movTraslado(
      tipo: TipoMovimiento.trasladoSolicitado,
      trasladoId: tr1,
      herramientaId: h8,
      codigo: 'HER-008',
      nombre: 'Rotomartillo SDS-Plus',
      cantidad: 1,
      origenTipo: UbicacionTipo.almacenCentral,
      origenId: null,
      origenNombre: 'Almacén central',
      destinoTipo: UbicacionTipo.obra,
      destinoId: o2,
      destinoNombre: _nombreObra(o2),
      fecha: _hace(2),
      usuario: _uAdmin,
      estadoResultante: EstadoHerramienta.enTraslado,
      observaciones: 'Solicitud de traslado a Puente Río Verde.',
    );
    await _movTraslado(
      tipo: TipoMovimiento.trasladoEnviado,
      trasladoId: tr1,
      herramientaId: h8,
      codigo: 'HER-008',
      nombre: 'Rotomartillo SDS-Plus',
      cantidad: 1,
      origenTipo: UbicacionTipo.almacenCentral,
      origenId: null,
      origenNombre: 'Almacén central',
      destinoTipo: UbicacionTipo.obra,
      destinoId: o2,
      destinoNombre: _nombreObra(o2),
      fecha: _hace(1),
      usuario: _uAlmacen,
      estadoResultante: EstadoHerramienta.enTraslado,
      observaciones: 'Despachado desde el almacén central.',
    );

    // ---------------------------------------------------------------------
    // Traslado 2: recibido en Puente Río Verde.
    // ---------------------------------------------------------------------
    final tr2 = await _insertarTraslado(
      origenTipo: UbicacionTipo.almacenCentral,
      origenId: null,
      origenNombre: 'Almacén central',
      destinoTipo: UbicacionTipo.obra,
      destinoId: o2,
      destinoNombre: _nombreObra(o2),
      estado: EstadoTraslado.recibido,
      responsableEnvia: 'Carlos Pérez',
      responsableRecibe: 'Jorge Castillo',
      fechaSolicitud: _hace(15),
      fechaEnvio: _hace(14),
      fechaRecepcion: _hace(13),
      observaciones: 'Recibido conforme en el almacén de obra.',
      usuarioSolicitaId: adminId,
      usuarioEnviaId: almacenId,
      usuarioRecibeId: almacenId,
    );
    await _insertarDetalle(
      trasladoId: tr2,
      herramientaId: h9,
      cantidad: 1,
      estadoPrevio: EstadoHerramienta.disponible,
      observaciones: 'Equipo calibrado; se envía con estuche rígido.',
    );
    await _movTraslado(
      tipo: TipoMovimiento.trasladoSolicitado,
      trasladoId: tr2,
      herramientaId: h9,
      codigo: 'HER-009',
      nombre: 'Nivel topográfico automático',
      cantidad: 1,
      origenTipo: UbicacionTipo.almacenCentral,
      origenId: null,
      origenNombre: 'Almacén central',
      destinoTipo: UbicacionTipo.obra,
      destinoId: o2,
      destinoNombre: _nombreObra(o2),
      fecha: _hace(15),
      usuario: _uAdmin,
      estadoResultante: EstadoHerramienta.enTraslado,
      observaciones: 'Solicitud para nivelación de pilotes.',
    );
    await _movTraslado(
      tipo: TipoMovimiento.trasladoEnviado,
      trasladoId: tr2,
      herramientaId: h9,
      codigo: 'HER-009',
      nombre: 'Nivel topográfico automático',
      cantidad: 1,
      origenTipo: UbicacionTipo.almacenCentral,
      origenId: null,
      origenNombre: 'Almacén central',
      destinoTipo: UbicacionTipo.obra,
      destinoId: o2,
      destinoNombre: _nombreObra(o2),
      fecha: _hace(14),
      usuario: _uAlmacen,
      estadoResultante: EstadoHerramienta.enTraslado,
      observaciones: 'Despachado desde el almacén central.',
    );
    await _movTraslado(
      tipo: TipoMovimiento.trasladoRecibido,
      trasladoId: tr2,
      herramientaId: h9,
      codigo: 'HER-009',
      nombre: 'Nivel topográfico automático',
      cantidad: 1,
      origenTipo: UbicacionTipo.almacenCentral,
      origenId: null,
      origenNombre: 'Almacén central',
      destinoTipo: UbicacionTipo.obra,
      destinoId: o2,
      destinoNombre: _nombreObra(o2),
      fecha: _hace(13),
      usuario: _uAlmacen,
      estadoResultante: EstadoHerramienta.disponible,
      observaciones: 'Recibido conforme en el almacén de obra.',
    );

    // ---------------------------------------------------------------------
    // Traslado 3: solicitud pendiente de despacho hacia Los Álamos.
    // ---------------------------------------------------------------------
    final tr3 = await _insertarTraslado(
      origenTipo: UbicacionTipo.almacenCentral,
      origenId: null,
      origenNombre: 'Almacén central',
      destinoTipo: UbicacionTipo.obra,
      destinoId: o1,
      destinoNombre: _nombreObra(o1),
      estado: EstadoTraslado.solicitud,
      responsableEnvia: 'Carlos Pérez',
      responsableRecibe: null,
      fechaSolicitud: _hace(0, horas: 6),
      fechaEnvio: null,
      fechaRecepcion: null,
      observaciones: 'Solicitud pendiente de despacho.',
      usuarioSolicitaId: almacenId,
      usuarioEnviaId: null,
      usuarioRecibeId: null,
    );
    await _insertarDetalle(
      trasladoId: tr3,
      herramientaId: h11,
      cantidad: 1,
      estadoPrevio: EstadoHerramienta.disponible,
      observaciones: 'Requerida para trabajos en fachada.',
    );
    await _movTraslado(
      tipo: TipoMovimiento.trasladoSolicitado,
      trasladoId: tr3,
      herramientaId: h11,
      codigo: 'HER-011',
      nombre: 'Escalera telescópica 3,8 m',
      cantidad: 1,
      origenTipo: UbicacionTipo.almacenCentral,
      origenId: null,
      origenNombre: 'Almacén central',
      destinoTipo: UbicacionTipo.obra,
      destinoId: o1,
      destinoNombre: _nombreObra(o1),
      fecha: _hace(0, horas: 6),
      usuario: _uAlmacen,
      estadoResultante: EstadoHerramienta.enTraslado,
      observaciones: 'Solicitud pendiente de despacho.',
    );
  }

  // -----------------------------------------------------------------------
  // Insertores base.
  // -----------------------------------------------------------------------

  Future<int> _insertarUsuario({
    required String nombre,
    required String correo,
    required String contrasena,
    required Rol rol,
    required DateTime creadoEn,
  }) {
    return db.insert('usuarios', <String, Object?>{
      'nombre': nombre,
      'correo': correo,
      'contrasena_hash': PasswordHasher.hash(contrasena),
      'rol': rol.valorDb,
      'activo': 1,
      'creado_en': _iso(creadoEn),
      'actualizado_en': _iso(creadoEn),
    });
  }

  Future<int> _insertarObra({
    required String nombre,
    required String codigo,
    required String direccion,
    required String responsable,
    required String fechaInicio,
    required String fechaFin,
    required EstadoObra estado,
    required DateTime creadoEn,
  }) async {
    final id = await db.insert('obras', <String, Object?>{
      'nombre': nombre,
      'codigo': codigo,
      'direccion': direccion,
      'responsable': responsable,
      'fecha_inicio': fechaInicio,
      'fecha_fin': fechaFin,
      'estado': estado.valorDb,
      'activo': 1,
      'creado_en': _iso(creadoEn),
      'actualizado_en': _iso(creadoEn),
    });
    _obras[id] = nombre;
    return id;
  }

  Future<int> _insertarTrabajador({
    required String nombre,
    required String documento,
    required String cargo,
    required String telefono,
    required int obraAsignadaId,
    required DateTime creadoEn,
  }) async {
    final id = await db.insert('trabajadores', <String, Object?>{
      'nombre': nombre,
      'documento_identidad': documento,
      'cargo': cargo,
      'telefono': telefono,
      'obra_asignada_id': obraAsignadaId,
      'foto_ruta': null,
      'activo': 1,
      'creado_en': _iso(creadoEn),
      'actualizado_en': _iso(creadoEn),
    });
    _trabajadores[id] = nombre;
    return id;
  }

  Future<int> _insertarHerramienta({
    required String codigo,
    required String nombre,
    required CategoriaHerramienta categoria,
    String? marca,
    String? modelo,
    String? numeroSerie,
    DateTime? fechaCompra,
    double valorCompra = 0,
    String? observaciones,
    bool esPorCantidad = false,
    int cantidad = 1,
    required EstadoHerramienta estado,
    required UbicacionTipo ubicacionTipo,
    int? ubicacionId,
    int? trabajadorId,
    required DateTime creadoEn,
  }) {
    return db.insert('herramientas', <String, Object?>{
      'codigo': codigo,
      'nombre': nombre,
      'categoria': categoria.valorDb,
      'marca': marca,
      'modelo': modelo,
      'numero_serie': numeroSerie,
      'foto_ruta': null,
      'fecha_compra': fechaCompra == null ? null : _dia(fechaCompra),
      'valor_compra': valorCompra,
      'observaciones': observaciones,
      'es_por_cantidad': esPorCantidad ? 1 : 0,
      'cantidad': cantidad,
      'estado': estado.valorDb,
      'ubicacion_tipo': ubicacionTipo.valorDb,
      'ubicacion_id': ubicacionId,
      'trabajador_id': trabajadorId,
      'creado_en': _iso(creadoEn),
      'actualizado_en': _iso(creadoEn),
    });
  }

  Future<int> _insertarTraslado({
    required UbicacionTipo origenTipo,
    required int? origenId,
    required String origenNombre,
    required UbicacionTipo destinoTipo,
    required int? destinoId,
    required String destinoNombre,
    required EstadoTraslado estado,
    required String? responsableEnvia,
    required String? responsableRecibe,
    required DateTime fechaSolicitud,
    required DateTime? fechaEnvio,
    required DateTime? fechaRecepcion,
    required String? observaciones,
    required int usuarioSolicitaId,
    required int? usuarioEnviaId,
    required int? usuarioRecibeId,
  }) {
    return db.insert('traslados', <String, Object?>{
      'origen_tipo': origenTipo.valorDb,
      'origen_id': origenId,
      'origen_nombre': origenNombre,
      'destino_tipo': destinoTipo.valorDb,
      'destino_id': destinoId,
      'destino_nombre': destinoNombre,
      'estado': estado.valorDb,
      'responsable_envia': responsableEnvia,
      'responsable_recibe': responsableRecibe,
      'fecha_solicitud': _iso(fechaSolicitud),
      'fecha_envio': fechaEnvio == null ? null : _iso(fechaEnvio),
      'fecha_recepcion': fechaRecepcion == null ? null : _iso(fechaRecepcion),
      'observaciones': observaciones,
      'usuario_solicita_id': usuarioSolicitaId,
      'usuario_envia_id': usuarioEnviaId,
      'usuario_recibe_id': usuarioRecibeId,
    });
  }

  Future<int> _insertarDetalle({
    required int trasladoId,
    required int herramientaId,
    required int cantidad,
    required EstadoHerramienta estadoPrevio,
    String? observaciones,
  }) {
    return db.insert('detalle_traslado', <String, Object?>{
      'traslado_id': trasladoId,
      'herramienta_id': herramientaId,
      'cantidad': cantidad,
      'estado_previo_herramienta': estadoPrevio.valorDb,
      'observaciones': observaciones,
    });
  }

  Future<int> _insertarMovimiento({
    required int herramientaId,
    required String herramientaCodigo,
    required String herramientaNombre,
    required TipoMovimiento tipo,
    required int cantidad,
    required String origenTipo,
    required int? origenId,
    required String origenNombre,
    required String destinoTipo,
    required int? destinoId,
    required String destinoNombre,
    int? trabajadorId,
    String? trabajadorNombre,
    required EstadoHerramienta estadoResultante,
    String? condicion,
    int? trasladoId,
    required Map<String, Object?> usuario,
    required DateTime fecha,
    String? observaciones,
  }) {
    return db.insert('movimientos', <String, Object?>{
      'herramienta_id': herramientaId,
      'herramienta_codigo': herramientaCodigo,
      'herramienta_nombre': herramientaNombre,
      'tipo': tipo.valorDb,
      'cantidad': cantidad,
      'origen_tipo': origenTipo,
      'origen_id': origenId,
      'origen_nombre': origenNombre,
      'destino_tipo': destinoTipo,
      'destino_id': destinoId,
      'destino_nombre': destinoNombre,
      'trabajador_id': trabajadorId,
      'trabajador_nombre': trabajadorNombre,
      'estado_resultante': estadoResultante.valorDb,
      'condicion': condicion,
      'traslado_id': trasladoId,
      'usuario_id': usuario['id'] as int,
      'usuario_nombre': usuario['nombre'] as String,
      'usuario_correo': usuario['correo'] as String,
      'usuario_rol': usuario['rol'] as String,
      'observaciones': observaciones,
      'fecha': _iso(fecha),
      'creado_en': _iso(fecha),
    });
  }

  // -----------------------------------------------------------------------
  // Atajos para movimientos frecuentes.
  // -----------------------------------------------------------------------

  Future<void> _ingreso({
    required int herramientaId,
    required String codigo,
    required String nombre,
    required int cantidad,
    required UbicacionTipo destinoTipo,
    int? destinoId,
    required DateTime fecha,
    required Map<String, Object?> usuario,
    EstadoHerramienta estado = EstadoHerramienta.disponible,
    String? observaciones,
  }) {
    return _insertarMovimiento(
      herramientaId: herramientaId,
      herramientaCodigo: codigo,
      herramientaNombre: nombre,
      tipo: TipoMovimiento.ingreso,
      cantidad: cantidad,
      origenTipo: 'proveedor',
      origenId: null,
      origenNombre: 'Compra a proveedor',
      destinoTipo: destinoTipo.valorDb,
      destinoId: destinoId,
      destinoNombre: destinoTipo == UbicacionTipo.almacenCentral
          ? 'Almacén central'
          : _nombreObra(destinoId!),
      estadoResultante: estado,
      usuario: usuario,
      fecha: fecha,
      observaciones: observaciones,
    );
  }

  Future<void> _salida({
    required int herramientaId,
    required String codigo,
    required String nombre,
    required int cantidad,
    required UbicacionTipo origenTipo,
    required int? origenId,
    required int obraId,
    required int trabajadorId,
    required DateTime fecha,
    required Map<String, Object?> usuario,
    String? observaciones,
  }) {
    return _insertarMovimiento(
      herramientaId: herramientaId,
      herramientaCodigo: codigo,
      herramientaNombre: nombre,
      tipo: TipoMovimiento.salida,
      cantidad: cantidad,
      origenTipo: origenTipo.valorDb,
      origenId: origenId,
      origenNombre: origenTipo == UbicacionTipo.almacenCentral
          ? 'Almacén central'
          : _nombreObra(origenId!),
      destinoTipo: UbicacionTipo.obra.valorDb,
      destinoId: obraId,
      destinoNombre: _nombreObra(obraId),
      trabajadorId: trabajadorId,
      trabajadorNombre: _trabajadores[trabajadorId],
      estadoResultante: EstadoHerramienta.asignada,
      usuario: usuario,
      fecha: fecha,
      observaciones: observaciones,
    );
  }

  Future<void> _devolucion({
    required int herramientaId,
    required String codigo,
    required String nombre,
    required int cantidad,
    required int obraId,
    required int trabajadorId,
    required DateTime fecha,
    required Map<String, Object?> usuario,
    required EstadoHerramienta estadoLlegada,
    String? observaciones,
  }) {
    return _insertarMovimiento(
      herramientaId: herramientaId,
      herramientaCodigo: codigo,
      herramientaNombre: nombre,
      tipo: TipoMovimiento.devolucion,
      cantidad: cantidad,
      origenTipo: 'trabajador',
      origenId: trabajadorId,
      origenNombre: _trabajadores[trabajadorId]!,
      destinoTipo: UbicacionTipo.obra.valorDb,
      destinoId: obraId,
      destinoNombre: _nombreObra(obraId),
      trabajadorId: trabajadorId,
      trabajadorNombre: _trabajadores[trabajadorId],
      estadoResultante: estadoLlegada,
      condicion: estadoLlegada.valorDb,
      usuario: usuario,
      fecha: fecha,
      observaciones: observaciones,
    );
  }

  Future<void> _movTraslado({
    required TipoMovimiento tipo,
    required int trasladoId,
    required int herramientaId,
    required String codigo,
    required String nombre,
    required int cantidad,
    required UbicacionTipo origenTipo,
    required int? origenId,
    required String origenNombre,
    required UbicacionTipo destinoTipo,
    required int? destinoId,
    required String destinoNombre,
    required DateTime fecha,
    required Map<String, Object?> usuario,
    required EstadoHerramienta estadoResultante,
    String? observaciones,
  }) {
    return _insertarMovimiento(
      herramientaId: herramientaId,
      herramientaCodigo: codigo,
      herramientaNombre: nombre,
      tipo: tipo,
      cantidad: cantidad,
      origenTipo: origenTipo.valorDb,
      origenId: origenId,
      origenNombre: origenNombre,
      destinoTipo: destinoTipo.valorDb,
      destinoId: destinoId,
      destinoNombre: destinoNombre,
      estadoResultante: estadoResultante,
      trasladoId: trasladoId,
      usuario: usuario,
      fecha: fecha,
      observaciones: observaciones,
    );
  }
}
