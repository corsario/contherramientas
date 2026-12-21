import 'package:sqflite/sqflite.dart';

import '../../domain/permisos.dart';
import '../database/app_database.dart';
import '../models/enums.dart';
import '../models/modelos.dart';
import 'datos_exception.dart';
import 'movimientos_helper.dart';

/// Gestión de traslados de herramientas entre el almacén central y las obras.
class TrasladosRepository {
  TrasladosRepository(this._baseDatos);

  final AppDatabase _baseDatos;

  Future<List<Traslado>> listar({EstadoTraslado? estado}) async {
    final db = await _baseDatos.database;
    final filas = await db.query(
      'traslados',
      where: estado == null ? null : 'estado = ?',
      whereArgs: estado == null ? null : <Object?>[estado.valorDb],
      orderBy: 'fecha_solicitud DESC, id DESC',
    );
    return filas.map(Traslado.fromMap).toList();
  }

  Future<Traslado?> obtener(int id) async {
    final db = await _baseDatos.database;
    final filas = await db.query(
      'traslados',
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    return filas.isEmpty ? null : Traslado.fromMap(filas.first);
  }

  Future<List<DetalleTraslado>> detalles(int trasladoId) async {
    final db = await _baseDatos.database;
    final filas = await db.query(
      'detalle_traslado',
      where: 'traslado_id = ?',
      whereArgs: <Object?>[trasladoId],
    );
    return filas.map(DetalleTraslado.fromMap).toList();
  }

  /// Crea una solicitud de traslado y marca las herramientas como `en_traslado`.
  Future<int> crearSolicitud({
    required UbicacionTipo origenTipo,
    int? origenId,
    required String origenNombre,
    required UbicacionTipo destinoTipo,
    int? destinoId,
    required String destinoNombre,
    required List<int> herramientaIds,
    required Usuario usuario,
    String? observaciones,
    String? responsableEnvia,
  }) async {
    _validarPermiso(usuario);
    if (herramientaIds.isEmpty) {
      throw const DatosException('Selecciona al menos una herramienta.');
    }
    if (origenTipo == destinoTipo &&
        (origenId ?? 0) == (destinoId ?? 0)) {
      throw const DatosException('El origen y el destino no pueden ser iguales.');
    }
    final db = await _baseDatos.database;
    try {
      return await db.transaction((txn) async {
        final ahora = DateTime.now().toUtc();
        final trasladoId = await txn.insert('traslados', <String, Object?>{
          'origen_tipo': origenTipo.valorDb,
          'origen_id': origenId,
          'origen_nombre': origenNombre,
          'destino_tipo': destinoTipo.valorDb,
          'destino_id': destinoId,
          'destino_nombre': destinoNombre,
          'estado': EstadoTraslado.solicitud.valorDb,
          'responsable_envia': responsableEnvia,
          'responsable_recibe': null,
          'fecha_solicitud': ahora.toIso8601String(),
          'fecha_envio': null,
          'fecha_recepcion': null,
          'observaciones': observaciones?.trim(),
          'usuario_solicita_id': usuario.id,
          'usuario_envia_id': null,
          'usuario_recibe_id': null,
        });

        for (final herramientaId in herramientaIds.toSet()) {
          final herramienta = await _buscarHerramienta(txn, herramientaId);
          if (herramienta.estado != EstadoHerramienta.disponible) {
            throw DatosException(
              'La herramienta ${herramienta.codigo} no está disponible para trasladar.',
            );
          }
          await txn.insert('detalle_traslado', <String, Object?>{
            'traslado_id': trasladoId,
            'herramienta_id': herramienta.id,
            'cantidad': herramienta.cantidad,
            'estado_previo_herramienta': herramienta.estado.valorDb,
            'observaciones': null,
          });

          await txn.update(
            'herramientas',
            <String, Object?>{
              'estado': EstadoHerramienta.enTraslado.valorDb,
              'actualizado_en': ahora.toIso8601String(),
            },
            where: 'id = ?',
            whereArgs: <Object?>[herramientaId],
          );

          final obraOrigenNombre = origenTipo == UbicacionTipo.obra
              ? await _nombreObra(txn, origenId)
              : null;
          final origenNombreUbicacion = nombreUbicacion(origenTipo, obraOrigenNombre);
          await registrarMovimiento(
            txn,
            herramientaId: herramienta.id,
            herramientaCodigo: herramienta.codigo,
            herramientaNombre: herramienta.nombre,
            tipo: TipoMovimiento.trasladoSolicitado,
            cantidad: herramienta.cantidad,
            origenTipo: origenTipo.valorDb,
            origenId: origenId,
            origenNombre: origenNombreUbicacion,
            destinoTipo: destinoTipo.valorDb,
            destinoId: destinoId,
            destinoNombre: destinoNombre,
            estadoResultante: EstadoHerramienta.enTraslado,
            trasladoId: trasladoId,
            usuario: usuario,
            fecha: ahora,
            observaciones: observaciones?.trim(),
          );
        }
        return trasladoId;
      });
    } on DatosException {
      rethrow;
    } on DatabaseException {
      throw const DatosException('No se pudo crear la solicitud de traslado.');
    }
  }

  /// Marca un traslado como `en_transito`.
  Future<void> enviar(int trasladoId, Usuario usuario,
      {String? responsableEnvia}) async {
    _validarPermiso(usuario);
    final db = await _baseDatos.database;
    try {
      await db.transaction((txn) async {
        final traslado = await _buscarTraslado(txn, trasladoId);
        if (traslado.estado != EstadoTraslado.solicitud) {
          throw const DatosException(
            'Solo se pueden enviar traslados en estado solicitud.',
          );
        }
        final ahora = DateTime.now().toUtc();
        await txn.update(
          'traslados',
          <String, Object?>{
            'estado': EstadoTraslado.enTransito.valorDb,
            'fecha_envio': ahora.toIso8601String(),
            'usuario_envia_id': usuario.id,
            if (responsableEnvia != null && responsableEnvia.trim().isNotEmpty)
              'responsable_envia': responsableEnvia.trim(),
          },
          where: 'id = ?',
          whereArgs: <Object?>[trasladoId],
        );

        final detalles = await _detalles(txn, trasladoId);
        for (final detalle in detalles) {
          final herramienta = await _buscarHerramienta(txn, detalle.herramientaId);
          final obraOrigenNombre = traslado.origenTipo == UbicacionTipo.obra
              ? await _nombreObra(txn, traslado.origenId)
              : null;
          final origenNombre = nombreUbicacion(traslado.origenTipo, obraOrigenNombre);
          await registrarMovimiento(
            txn,
            herramientaId: herramienta.id,
            herramientaCodigo: herramienta.codigo,
            herramientaNombre: herramienta.nombre,
            tipo: TipoMovimiento.trasladoEnviado,
            cantidad: detalle.cantidad,
            origenTipo: traslado.origenTipo.valorDb,
            origenId: traslado.origenId,
            origenNombre: origenNombre,
            destinoTipo: traslado.destinoTipo.valorDb,
            destinoId: traslado.destinoId,
            destinoNombre: traslado.destinoNombre,
            estadoResultante: EstadoHerramienta.enTraslado,
            trasladoId: trasladoId,
            usuario: usuario,
            fecha: ahora,
            observaciones: traslado.observaciones,
          );
        }
      });
    } on DatosException {
      rethrow;
    } on DatabaseException {
      throw const DatosException('No se pudo enviar el traslado.');
    }
  }

  /// Marca un traslado como `recibido` y actualiza la ubicación de las
  /// herramientas al destino.
  Future<void> recibir(int trasladoId, Usuario usuario,
      {String? responsableRecibe}) async {
    _validarPermiso(usuario);
    final db = await _baseDatos.database;
    try {
      await db.transaction((txn) async {
        final traslado = await _buscarTraslado(txn, trasladoId);
        if (traslado.estado != EstadoTraslado.enTransito) {
          throw const DatosException(
            'Solo se pueden recibir traslados en tránsito.',
          );
        }
        final ahora = DateTime.now().toUtc();
        await txn.update(
          'traslados',
          <String, Object?>{
            'estado': EstadoTraslado.recibido.valorDb,
            'fecha_recepcion': ahora.toIso8601String(),
            'usuario_recibe_id': usuario.id,
            if (responsableRecibe != null && responsableRecibe.trim().isNotEmpty)
              'responsable_recibe': responsableRecibe.trim(),
          },
          where: 'id = ?',
          whereArgs: <Object?>[trasladoId],
        );

        final detalles = await _detalles(txn, trasladoId);
        for (final detalle in detalles) {
          final herramienta = await _buscarHerramienta(txn, detalle.herramientaId);
          await txn.update(
            'herramientas',
            <String, Object?>{
              'estado': EstadoHerramienta.disponible.valorDb,
              'ubicacion_tipo': traslado.destinoTipo.valorDb,
              'ubicacion_id': traslado.destinoId,
              'trabajador_id': null,
              'actualizado_en': ahora.toIso8601String(),
            },
            where: 'id = ?',
            whereArgs: <Object?>[detalle.herramientaId],
          );
          final obraOrigenNombre = traslado.origenTipo == UbicacionTipo.obra
              ? await _nombreObra(txn, traslado.origenId)
              : null;
          final origenNombre = nombreUbicacion(traslado.origenTipo, obraOrigenNombre);
          await registrarMovimiento(
            txn,
            herramientaId: herramienta.id,
            herramientaCodigo: herramienta.codigo,
            herramientaNombre: herramienta.nombre,
            tipo: TipoMovimiento.trasladoRecibido,
            cantidad: detalle.cantidad,
            origenTipo: traslado.origenTipo.valorDb,
            origenId: traslado.origenId,
            origenNombre: origenNombre,
            destinoTipo: traslado.destinoTipo.valorDb,
            destinoId: traslado.destinoId,
            destinoNombre: traslado.destinoNombre,
            estadoResultante: EstadoHerramienta.disponible,
            trasladoId: trasladoId,
            usuario: usuario,
            fecha: ahora,
            observaciones: traslado.observaciones,
          );
        }
      });
    } on DatosException {
      rethrow;
    } on DatabaseException {
      throw const DatosException('No se pudo recibir el traslado.');
    }
  }

  /// Cancela un traslado en solicitud o en tránsito y devuelve las
  /// herramientas a disponible en el origen.
  Future<void> cancelar(int trasladoId, Usuario usuario) async {
    _validarPermiso(usuario);
    final db = await _baseDatos.database;
    try {
      await db.transaction((txn) async {
        final traslado = await _buscarTraslado(txn, trasladoId);
        if (traslado.estado != EstadoTraslado.solicitud &&
            traslado.estado != EstadoTraslado.enTransito) {
          throw const DatosException(
            'Solo se pueden cancelar traslados en solicitud o en tránsito.',
          );
        }
        final ahora = DateTime.now().toUtc();
        await txn.update(
          'traslados',
          <String, Object?>{
            'estado': EstadoTraslado.cancelado.valorDb,
          },
          where: 'id = ?',
          whereArgs: <Object?>[trasladoId],
        );

        final detalles = await _detalles(txn, trasladoId);
        for (final detalle in detalles) {
          final herramienta = await _buscarHerramienta(txn, detalle.herramientaId);
          await txn.update(
            'herramientas',
            <String, Object?>{
              'estado': EstadoHerramienta.disponible.valorDb,
              'actualizado_en': ahora.toIso8601String(),
            },
            where: 'id = ?',
            whereArgs: <Object?>[detalle.herramientaId],
          );
          final obraOrigenNombre = traslado.origenTipo == UbicacionTipo.obra
              ? await _nombreObra(txn, traslado.origenId)
              : null;
          final origenNombre = nombreUbicacion(traslado.origenTipo, obraOrigenNombre);
          await registrarMovimiento(
            txn,
            herramientaId: herramienta.id,
            herramientaCodigo: herramienta.codigo,
            herramientaNombre: herramienta.nombre,
            tipo: TipoMovimiento.trasladoCancelado,
            cantidad: detalle.cantidad,
            origenTipo: traslado.origenTipo.valorDb,
            origenId: traslado.origenId,
            origenNombre: origenNombre,
            destinoTipo: traslado.destinoTipo.valorDb,
            destinoId: traslado.destinoId,
            destinoNombre: traslado.destinoNombre,
            estadoResultante: EstadoHerramienta.disponible,
            trasladoId: trasladoId,
            usuario: usuario,
            fecha: ahora,
            observaciones: 'Traslado cancelado.',
          );
        }
      });
    } on DatosException {
      rethrow;
    } on DatabaseException {
      throw const DatosException('No se pudo cancelar el traslado.');
    }
  }

  void _validarPermiso(Usuario usuario) {
    if (!usuario.activo || !usuario.rol.puede(Permiso.gestionarTraslados)) {
      throw const DatosException(
        'No tienes permiso para gestionar traslados.',
      );
    }
  }

  Future<Traslado> _buscarTraslado(DatabaseExecutor db, int id) async {
    final filas = await db.query(
      'traslados',
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    if (filas.isEmpty) {
      throw const DatosException('El traslado ya no existe.');
    }
    return Traslado.fromMap(filas.first);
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

  Future<List<DetalleTraslado>> _detalles(
      DatabaseExecutor db, int trasladoId) async {
    final filas = await db.query(
      'detalle_traslado',
      where: 'traslado_id = ?',
      whereArgs: <Object?>[trasladoId],
    );
    return filas.map(DetalleTraslado.fromMap).toList();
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
