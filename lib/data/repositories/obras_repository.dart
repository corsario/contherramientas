import 'package:sqflite/sqflite.dart';

import '../../core/formato.dart';
import '../../domain/permisos.dart';
import '../database/app_database.dart';
import '../models/entradas.dart';
import '../models/enums.dart';
import '../models/modelos.dart';
import 'consulta_util.dart';
import 'datos_exception.dart';

/// Consultas y operaciones de las obras.
class ObrasRepository {
  ObrasRepository(this._baseDatos);

  final AppDatabase _baseDatos;

  Future<List<Obra>> listar({
    String? busqueda,
    EstadoObra? estado,
    bool? activa,
  }) async {
    final db = await _baseDatos.database;
    final condiciones = <String>[];
    final argumentos = <Object?>[];

    if (estado != null) {
      condiciones.add('estado = ?');
      argumentos.add(estado.valorDb);
    }
    if (activa != null) {
      condiciones.add('activo = ?');
      argumentos.add(activa ? 1 : 0);
    }
    final termino = busqueda?.trim() ?? '';
    if (termino.isNotEmpty) {
      final patron = patronLike(termino);
      condiciones.add(
        "(nombre LIKE ? $likeEscape OR codigo LIKE ? $likeEscape OR "
        "IFNULL(direccion, '') LIKE ? $likeEscape OR "
        "IFNULL(responsable, '') LIKE ? $likeEscape)",
      );
      argumentos.addAll(<Object?>[patron, patron, patron, patron]);
    }

    final filas = await db.query(
      'obras',
      where: condiciones.isEmpty ? null : condiciones.join(' AND '),
      whereArgs: condiciones.isEmpty ? null : argumentos,
      orderBy:
          "activo DESC, CASE estado WHEN 'activa' THEN 0 "
          "WHEN 'pausada' THEN 1 ELSE 2 END, nombre COLLATE NOCASE",
    );
    return filas.map(Obra.fromMap).toList();
  }

  Future<Obra?> obtener(int id) async {
    final db = await _baseDatos.database;
    final filas = await db.query(
      'obras',
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    return filas.isEmpty ? null : Obra.fromMap(filas.first);
  }

  Future<int> crear(DatosObra datos, Usuario usuario) async {
    _validarPermiso(usuario);
    final normalizados = _normalizar(datos);
    final db = await _baseDatos.database;
    try {
      return await db.transaction((txn) async {
        await _verificarCodigoDisponible(txn, normalizados.codigo);
        final ahora = DateTime.now().toUtc().toIso8601String();
        return txn.insert('obras', <String, Object?>{
          'nombre': normalizados.nombre,
          'codigo': normalizados.codigo,
          'direccion': normalizados.direccion,
          'responsable': normalizados.responsable,
          'fecha_inicio': fechaIsoDia(normalizados.fechaInicio),
          'fecha_fin': fechaIsoDia(normalizados.fechaFin),
          'estado': normalizados.estado.valorDb,
          'activo': 1,
          'creado_en': ahora,
          'actualizado_en': ahora,
        });
      });
    } on DatosException {
      rethrow;
    } on DatabaseException {
      throw const DatosException(
        'No se pudo guardar la obra. Revisa que el código no esté repetido.',
      );
    }
  }

  Future<void> actualizar(int id, DatosObra datos, Usuario usuario) async {
    _validarPermiso(usuario);
    final normalizados = _normalizar(datos);
    final db = await _baseDatos.database;
    try {
      await db.transaction((txn) async {
        final existente = await _buscar(txn, id);
        await _verificarCodigoDisponible(
          txn,
          normalizados.codigo,
          excluirId: existente.id,
        );
        final filas = await txn.update(
          'obras',
          <String, Object?>{
            'nombre': normalizados.nombre,
            'codigo': normalizados.codigo,
            'direccion': normalizados.direccion,
            'responsable': normalizados.responsable,
            'fecha_inicio': fechaIsoDia(normalizados.fechaInicio),
            'fecha_fin': fechaIsoDia(normalizados.fechaFin),
            'estado': normalizados.estado.valorDb,
            'actualizado_en': DateTime.now().toUtc().toIso8601String(),
          },
          where: 'id = ?',
          whereArgs: <Object?>[id],
        );
        if (filas == 0) {
          throw const DatosException('La obra ya no existe.');
        }
      });
    } on DatosException {
      rethrow;
    } on DatabaseException {
      throw const DatosException(
        'No se pudo guardar la obra. Revisa que el código no esté repetido.',
      );
    }
  }

  /// Desactiva o reactiva una obra. Las obras con registros nunca se eliminan.
  Future<void> cambiarActivo(int id, bool activo, Usuario usuario) async {
    _validarPermiso(usuario);
    final db = await _baseDatos.database;
    try {
      await db.transaction((txn) async {
        await _buscar(txn, id);
        final filas = await txn.update(
          'obras',
          <String, Object?>{
            'activo': activo ? 1 : 0,
            'actualizado_en': DateTime.now().toUtc().toIso8601String(),
          },
          where: 'id = ?',
          whereArgs: <Object?>[id],
        );
        if (filas == 0) {
          throw const DatosException('La obra ya no existe.');
        }
      });
    } on DatosException {
      rethrow;
    } on DatabaseException {
      throw const DatosException('No se pudo actualizar la obra.');
    }
  }

  void _validarPermiso(Usuario usuario) {
    if (!usuario.activo || !usuario.rol.puede(Permiso.gestionarObras)) {
      throw const DatosException('No tienes permiso para gestionar obras.');
    }
  }

  DatosObra _normalizar(DatosObra datos) {
    final nombre = datos.nombre.trim();
    if (nombre.isEmpty) {
      throw const DatosException('Escribe el nombre de la obra.');
    }
    final codigo = datos.codigo.trim().toUpperCase();
    if (codigo.isEmpty) {
      throw const DatosException('Escribe el código de la obra.');
    }
    if (datos.fechaInicio != null &&
        datos.fechaFin != null &&
        datos.fechaFin!.isBefore(datos.fechaInicio!)) {
      throw const DatosException(
        'La fecha de fin no puede ser anterior a la fecha de inicio.',
      );
    }
    return DatosObra(
      nombre: nombre,
      codigo: codigo,
      direccion: _limpiar(datos.direccion),
      responsable: _limpiar(datos.responsable),
      fechaInicio: datos.fechaInicio,
      fechaFin: datos.fechaFin,
      estado: datos.estado,
    );
  }

  String? _limpiar(String? valor) {
    final texto = valor?.trim() ?? '';
    return texto.isEmpty ? null : texto;
  }

  Future<Obra> _buscar(DatabaseExecutor db, int id) async {
    final filas = await db.query(
      'obras',
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    if (filas.isEmpty) {
      throw const DatosException('La obra ya no existe.');
    }
    return Obra.fromMap(filas.first);
  }

  Future<void> _verificarCodigoDisponible(
    DatabaseExecutor db,
    String codigo, {
    int? excluirId,
  }) async {
    final filas = await db.query(
      'obras',
      columns: <String>['id'],
      where: excluirId == null
          ? 'codigo = ? COLLATE NOCASE'
          : 'codigo = ? COLLATE NOCASE AND id <> ?',
      whereArgs: excluirId == null
          ? <Object?>[codigo]
          : <Object?>[codigo, excluirId],
      limit: 1,
    );
    if (filas.isNotEmpty) {
      throw DatosException('Ya existe una obra con el código $codigo.');
    }
  }
}
