import 'package:sqflite/sqflite.dart';

import '../../domain/permisos.dart';
import '../database/app_database.dart';
import '../models/enums.dart';
import '../models/modelos.dart';
import 'datos_exception.dart';
import 'movimientos_helper.dart';

/// Operaciones de almacén sobre las herramientas ya registradas:
/// salidas (asignación a un trabajador en una obra) y devoluciones.
class AlmacenRepository {
  AlmacenRepository(this._baseDatos);

  final AppDatabase _baseDatos;

  /// Registra la salida de una herramienta disponible hacia un trabajador
  /// en una obra. La herramienta queda `asignada`.
  Future<void> salida({
    required int herramientaId,
    required int obraId,
    required int trabajadorId,
    required Usuario usuario,
    String? observaciones,
  }) async {
    _validarPermiso(usuario);
    final db = await _baseDatos.database;
    try {
      await db.transaction((txn) async {
        final herramienta = await _buscarHerramienta(txn, herramientaId);
        if (herramienta.estado != EstadoHerramienta.disponible) {
          throw const DatosException(
            'Solo se pueden dar de salida herramientas disponibles.',
          );
        }

        final obra = await _buscarObra(txn, obraId);
        if (!obra.activo || obra.estado != EstadoObra.activa) {
          throw const DatosException(
            'La obra seleccionada no está activa para recibir herramientas.',
          );
        }
        final trabajador = await _buscarTrabajador(txn, trabajadorId);
        if (!trabajador.activo) {
          throw const DatosException('El trabajador seleccionado está inactivo.');
        }
        if (trabajador.obraAsignadaId != null &&
            trabajador.obraAsignadaId != obraId) {
          throw const DatosException(
            'El trabajador no está asignado a la obra seleccionada.',
          );
        }

        final obraAnteriorNombre = herramienta.ubicacionTipo == UbicacionTipo.obra
            ? await _nombreObra(txn, herramienta.ubicacionId)
            : null;
        final origenNombre = nombreUbicacion(
          herramienta.ubicacionTipo,
          obraAnteriorNombre,
        );
        final ahora = DateTime.now().toUtc();
        final iso = ahora.toIso8601String();

        await txn.update(
          'herramientas',
          <String, Object?>{
            'estado': EstadoHerramienta.asignada.valorDb,
            'ubicacion_tipo': UbicacionTipo.obra.valorDb,
            'ubicacion_id': obraId,
            'trabajador_id': trabajadorId,
            'actualizado_en': iso,
          },
          where: 'id = ?',
          whereArgs: <Object?>[herramientaId],
        );

        await registrarMovimiento(
          txn,
          herramientaId: herramienta.id,
          herramientaCodigo: herramienta.codigo,
          herramientaNombre: herramienta.nombre,
          tipo: TipoMovimiento.salida,
          cantidad: herramienta.cantidad,
          origenTipo: herramienta.ubicacionTipo.valorDb,
          origenId: herramienta.ubicacionId,
          origenNombre: origenNombre,
          destinoTipo: UbicacionTipo.obra.valorDb,
          destinoId: obraId,
          destinoNombre: 'Obra: ${obra.nombre}',
          trabajadorId: trabajadorId,
          trabajadorNombre: trabajador.nombre,
          estadoResultante: EstadoHerramienta.asignada,
          usuario: usuario,
          fecha: ahora,
          observaciones: observaciones?.trim().isEmpty == true
              ? 'Salida de almacén a la obra.'
              : observaciones?.trim(),
        );
      });
    } on DatosException {
      rethrow;
    } on DatabaseException {
      throw const DatosException('No se pudo registrar la salida.');
    }
  }

  /// Registra la devolución de una herramienta asignada. La herramienta vuelve
  /// a la obra (o al almacén central) con el estado de llegada indicado y
  /// queda sin responsable.
  Future<void> devolucion({
    required int herramientaId,
    required EstadoHerramienta estadoLlegada,
    required Usuario usuario,
    String? observaciones,
  }) async {
    _validarPermiso(usuario);
    final db = await _baseDatos.database;
    try {
      await db.transaction((txn) async {
        final herramienta = await _buscarHerramienta(txn, herramientaId);
        if (herramienta.estado != EstadoHerramienta.asignada ||
            herramienta.trabajadorId == null) {
          throw const DatosException(
            'Solo se pueden devolver herramientas asignadas a un trabajador.',
          );
        }
        final trabajador = await _buscarTrabajador(txn, herramienta.trabajadorId!);
        final obraId = herramienta.ubicacionId;
        final obraNombre = obraId == null ? null : await _nombreObra(txn, obraId);
        final destinoNombre = obraId == null
            ? 'Almacén central'
            : 'Obra: ${obraNombre ?? ''}';

        final ahora = DateTime.now().toUtc();
        final iso = ahora.toIso8601String();

        await txn.update(
          'herramientas',
          <String, Object?>{
            'estado': estadoLlegada.valorDb,
            'trabajador_id': null,
            'actualizado_en': iso,
          },
          where: 'id = ?',
          whereArgs: <Object?>[herramientaId],
        );

        await registrarMovimiento(
          txn,
          herramientaId: herramienta.id,
          herramientaCodigo: herramienta.codigo,
          herramientaNombre: herramienta.nombre,
          tipo: TipoMovimiento.devolucion,
          cantidad: herramienta.cantidad,
          origenTipo: 'trabajador',
          origenId: trabajador.id,
          origenNombre: trabajador.nombre,
          destinoTipo: herramienta.ubicacionTipo.valorDb,
          destinoId: obraId,
          destinoNombre: destinoNombre,
          trabajadorId: trabajador.id,
          trabajadorNombre: trabajador.nombre,
          estadoResultante: estadoLlegada,
          condicion: estadoLlegada.valorDb,
          usuario: usuario,
          fecha: ahora,
          observaciones: observaciones?.trim().isEmpty == true
              ? 'Devolución de herramienta.'
              : observaciones?.trim(),
        );
      });
    } on DatosException {
      rethrow;
    } on DatabaseException {
      throw const DatosException('No se pudo registrar la devolución.');
    }
  }

  void _validarPermiso(Usuario usuario) {
    if (!usuario.activo || !usuario.rol.puede(Permiso.registrarAlmacen)) {
      throw const DatosException(
        'No tienes permiso para registrar movimientos de almacén.',
      );
    }
  }

  Future<Herramienta> _buscarHerramienta(DatabaseExecutor db, int id) async {
    final filas = await db.query(
      'herramientas',
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    if (filas.isEmpty) {
      throw const DatosException('La herramienta ya no existe.');
    }
    return Herramienta.fromMap(filas.first);
  }

  Future<Obra> _buscarObra(DatabaseExecutor db, int id) async {
    final filas = await db.query(
      'obras',
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    if (filas.isEmpty) {
      throw const DatosException('La obra seleccionada no existe.');
    }
    return Obra.fromMap(filas.first);
  }

  Future<Trabajador> _buscarTrabajador(DatabaseExecutor db, int id) async {
    final filas = await db.query(
      'trabajadores',
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    if (filas.isEmpty) {
      throw const DatosException('El trabajador seleccionado no existe.');
    }
    return Trabajador.fromMap(filas.first);
  }

  Future<String?> _nombreObra(DatabaseExecutor db, int? id) async {
    if (id == null) return null;
    final filas = await db.query(
      'obras',
      columns: <String>['nombre'],
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    return filas.isEmpty ? null : filas.first['nombre'] as String;
  }
}
