import 'package:sqflite/sqflite.dart';

import '../../domain/permisos.dart';
import '../database/app_database.dart';
import '../models/entradas.dart';
import '../models/modelos.dart';
import '../models/vistas.dart';
import 'consulta_util.dart';
import 'datos_exception.dart';

/// Consultas y operaciones de los trabajadores.
class TrabajadoresRepository {
  TrabajadoresRepository(this._baseDatos);

  final AppDatabase _baseDatos;

  static const String _selectVista = '''
    SELECT tr.*, o.nombre AS obra_nombre,
      (SELECT COUNT(*) FROM herramientas h
        WHERE h.trabajador_id = tr.id AND h.estado = 'asignada')
        AS herramientas_asignadas
    FROM trabajadores tr
    LEFT JOIN obras o ON o.id = tr.obra_asignada_id
  ''';

  Future<List<TrabajadorVista>> listar({
    String? busqueda,
    int? obraId,
    bool? activo,
  }) async {
    final db = await _baseDatos.database;
    final condiciones = <String>[];
    final argumentos = <Object?>[];

    if (obraId != null) {
      condiciones.add('tr.obra_asignada_id = ?');
      argumentos.add(obraId);
    }
    if (activo != null) {
      condiciones.add('tr.activo = ?');
      argumentos.add(activo ? 1 : 0);
    }
    final termino = busqueda?.trim() ?? '';
    if (termino.isNotEmpty) {
      final patron = patronLike(termino);
      condiciones.add(
        "(tr.nombre LIKE ? $likeEscape OR tr.documento_identidad LIKE ? $likeEscape "
        "OR IFNULL(tr.cargo, '') LIKE ? $likeEscape "
        "OR IFNULL(tr.telefono, '') LIKE ? $likeEscape)",
      );
      argumentos.addAll(<Object?>[patron, patron, patron, patron]);
    }

    final filas = await db.rawQuery(
      '$_selectVista '
      '${condiciones.isEmpty ? '' : 'WHERE ${condiciones.join(' AND ')} '}'
      'ORDER BY tr.activo DESC, tr.nombre COLLATE NOCASE',
      argumentos,
    );
    return filas.map(TrabajadorVista.fromMap).toList();
  }

  Future<TrabajadorVista?> obtenerVista(int id) async {
    final db = await _baseDatos.database;
    final filas = await db.rawQuery(
      '$_selectVista WHERE tr.id = ? LIMIT 1',
      <Object?>[id],
    );
    return filas.isEmpty ? null : TrabajadorVista.fromMap(filas.first);
  }

  Future<int> crear(DatosTrabajador datos, Usuario usuario) async {
    _validarPermiso(usuario);
    final db = await _baseDatos.database;
    try {
      return await db.transaction((txn) async {
        final normalizados = await _validarDatos(txn, datos);
        await _verificarDocumentoDisponible(
          txn,
          normalizados.documentoIdentidad,
        );
        final ahora = DateTime.now().toUtc().toIso8601String();
        return txn.insert('trabajadores', <String, Object?>{
          'nombre': normalizados.nombre,
          'documento_identidad': normalizados.documentoIdentidad,
          'cargo': normalizados.cargo,
          'telefono': normalizados.telefono,
          'obra_asignada_id': normalizados.obraAsignadaId,
          'foto_ruta': normalizados.fotoRuta,
          'activo': normalizados.activo ? 1 : 0,
          'creado_en': ahora,
          'actualizado_en': ahora,
        });
      });
    } on DatosException {
      rethrow;
    } on DatabaseException {
      throw const DatosException(
        'No se pudo guardar el trabajador. Revisa que el documento no esté repetido.',
      );
    }
  }

  Future<void> actualizar(int id, DatosTrabajador datos, Usuario usuario) async {
    _validarPermiso(usuario);
    final db = await _baseDatos.database;
    try {
      await db.transaction((txn) async {
        final existente = await _buscar(txn, id);
        final normalizados = await _validarDatos(
          txn,
          datos,
          existente: existente,
        );
        await _verificarDocumentoDisponible(
          txn,
          normalizados.documentoIdentidad,
          excluirId: existente.id,
        );
        final filas = await txn.update(
          'trabajadores',
          <String, Object?>{
            'nombre': normalizados.nombre,
            'documento_identidad': normalizados.documentoIdentidad,
            'cargo': normalizados.cargo,
            'telefono': normalizados.telefono,
            'obra_asignada_id': normalizados.obraAsignadaId,
            'foto_ruta': normalizados.fotoRuta,
            'activo': normalizados.activo ? 1 : 0,
            'actualizado_en': DateTime.now().toUtc().toIso8601String(),
          },
          where: 'id = ?',
          whereArgs: <Object?>[id],
        );
        if (filas == 0) {
          throw const DatosException('El trabajador ya no existe.');
        }
      });
    } on DatosException {
      rethrow;
    } on DatabaseException {
      throw const DatosException(
        'No se pudo guardar el trabajador. Revisa que el documento no esté repetido.',
      );
    }
  }

  /// Desactiva o reactiva un trabajador. Los registros y el historial se conservan.
  Future<void> cambiarActivo(int id, bool activo, Usuario usuario) async {
    _validarPermiso(usuario);
    final db = await _baseDatos.database;
    try {
      await db.transaction((txn) async {
        await _buscar(txn, id);
        final filas = await txn.update(
          'trabajadores',
          <String, Object?>{
            'activo': activo ? 1 : 0,
            'actualizado_en': DateTime.now().toUtc().toIso8601String(),
          },
          where: 'id = ?',
          whereArgs: <Object?>[id],
        );
        if (filas == 0) {
          throw const DatosException('El trabajador ya no existe.');
        }
      });
    } on DatosException {
      rethrow;
    } on DatabaseException {
      throw const DatosException('No se pudo actualizar el trabajador.');
    }
  }

  void _validarPermiso(Usuario usuario) {
    if (!usuario.activo || !usuario.rol.puede(Permiso.gestionarTrabajadores)) {
      throw const DatosException(
        'No tienes permiso para gestionar trabajadores.',
      );
    }
  }

  Future<DatosTrabajador> _validarDatos(
    DatabaseExecutor db,
    DatosTrabajador datos, {
    Trabajador? existente,
  }) async {
    final nombre = datos.nombre.trim();
    if (nombre.isEmpty) {
      throw const DatosException('Escribe el nombre del trabajador.');
    }
    final documento = datos.documentoIdentidad.trim().toUpperCase();
    if (documento.isEmpty) {
      throw const DatosException('Escribe el documento de identidad.');
    }

    final obraId = datos.obraAsignadaId;
    if (obraId != null) {
      final filas = await db.query(
        'obras',
        columns: <String>['id', 'estado', 'activo'],
        where: 'id = ?',
        whereArgs: <Object?>[obraId],
        limit: 1,
      );
      if (filas.isEmpty) {
        throw const DatosException('La obra seleccionada no existe.');
      }
      final mismaObra = existente != null && existente.obraAsignadaId == obraId;
      final operativa =
          filas.first['activo'] == 1 && filas.first['estado'] == 'activa';
      if (!operativa && !mismaObra) {
        throw const DatosException(
          'La obra seleccionada no está activa para asignar trabajadores.',
        );
      }
    }

    return DatosTrabajador(
      nombre: nombre,
      documentoIdentidad: documento,
      cargo: _limpiar(datos.cargo),
      telefono: _limpiar(datos.telefono),
      obraAsignadaId: obraId,
      fotoRuta: _limpiar(datos.fotoRuta),
      activo: datos.activo,
    );
  }

  String? _limpiar(String? valor) {
    final texto = valor?.trim() ?? '';
    return texto.isEmpty ? null : texto;
  }

  Future<Trabajador> _buscar(DatabaseExecutor db, int id) async {
    final filas = await db.query(
      'trabajadores',
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    if (filas.isEmpty) {
      throw const DatosException('El trabajador ya no existe.');
    }
    return Trabajador.fromMap(filas.first);
  }

  Future<void> _verificarDocumentoDisponible(
    DatabaseExecutor db,
    String documento, {
    int? excluirId,
  }) async {
    final filas = await db.query(
      'trabajadores',
      columns: <String>['id'],
      where: excluirId == null
          ? 'documento_identidad = ? COLLATE NOCASE'
          : 'documento_identidad = ? COLLATE NOCASE AND id <> ?',
      whereArgs: excluirId == null
          ? <Object?>[documento]
          : <Object?>[documento, excluirId],
      limit: 1,
    );
    if (filas.isNotEmpty) {
      throw DatosException(
        'Ya existe un trabajador con el documento $documento.',
      );
    }
  }
}
