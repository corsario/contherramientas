import 'package:sqflite/sqflite.dart';

import '../../core/formato.dart';
import '../../domain/permisos.dart';
import '../database/app_database.dart';
import '../models/entradas.dart';
import '../models/enums.dart';
import '../models/modelos.dart';
import '../models/vistas.dart';
import 'consulta_util.dart';
import 'datos_exception.dart';
import 'movimientos_helper.dart';

/// Consultas y operaciones de las herramientas.
///
/// Cada alta, edición o baja genera un movimiento en el historial.
class HerramientasRepository {
  HerramientasRepository(this._baseDatos);

  final AppDatabase _baseDatos;

  static const String _selectVista = '''
    SELECT h.*, o.nombre AS obra_nombre, t.nombre AS trabajador_nombre
    FROM herramientas h
    LEFT JOIN obras o ON h.ubicacion_tipo = 'obra' AND o.id = h.ubicacion_id
    LEFT JOIN trabajadores t ON t.id = h.trabajador_id
  ''';

  Future<List<HerramientaVista>> listar({
    String? busqueda,
    UbicacionTipo? ubicacionTipo,
    int? ubicacionId,
    CategoriaHerramienta? categoria,
    EstadoHerramienta? estado,
    int? trabajadorId,
  }) async {
    final db = await _baseDatos.database;
    final condiciones = <String>[];
    final argumentos = <Object?>[];

    if (ubicacionTipo != null) {
      condiciones.add('h.ubicacion_tipo = ?');
      argumentos.add(ubicacionTipo.valorDb);
      if (ubicacionTipo == UbicacionTipo.obra && ubicacionId != null) {
        condiciones.add('h.ubicacion_id = ?');
        argumentos.add(ubicacionId);
      }
    } else if (ubicacionId != null) {
      condiciones.add("h.ubicacion_tipo = 'obra'");
      condiciones.add('h.ubicacion_id = ?');
      argumentos.add(ubicacionId);
    }
    if (categoria != null) {
      condiciones.add('h.categoria = ?');
      argumentos.add(categoria.valorDb);
    }
    if (estado != null) {
      condiciones.add('h.estado = ?');
      argumentos.add(estado.valorDb);
    }
    if (trabajadorId != null) {
      condiciones.add('h.trabajador_id = ?');
      argumentos.add(trabajadorId);
    }
    final termino = busqueda?.trim() ?? '';
    if (termino.isNotEmpty) {
      final patron = patronLike(termino);
      condiciones.add(
        "(h.codigo LIKE ? $likeEscape OR h.nombre LIKE ? $likeEscape "
        "OR IFNULL(h.marca, '') LIKE ? $likeEscape "
        "OR IFNULL(h.modelo, '') LIKE ? $likeEscape "
        "OR IFNULL(h.numero_serie, '') LIKE ? $likeEscape "
        "OR IFNULL(h.observaciones, '') LIKE ? $likeEscape)",
      );
      argumentos.addAll(<Object?>[
        patron,
        patron,
        patron,
        patron,
        patron,
        patron,
      ]);
    }

    final filas = await db.rawQuery(
      '$_selectVista '
      '${condiciones.isEmpty ? '' : 'WHERE ${condiciones.join(' AND ')} '}'
      "ORDER BY CASE h.estado WHEN 'asignada' THEN 0 WHEN 'disponible' THEN 1 "
      "WHEN 'en_traslado' THEN 2 WHEN 'en_mantenimiento' THEN 3 "
      "WHEN 'danada' THEN 4 WHEN 'perdida' THEN 5 ELSE 6 END, "
      'h.nombre COLLATE NOCASE',
      argumentos,
    );
    return filas.map(HerramientaVista.fromMap).toList();
  }

  Future<HerramientaVista?> obtenerVistaPorCodigo(String codigo) async {
    final db = await _baseDatos.database;
    final filas = await db.rawQuery(
      '$_selectVista WHERE h.codigo = ? COLLATE NOCASE LIMIT 1',
      <Object?>[codigo.trim().toUpperCase()],
    );
    return filas.isEmpty ? null : HerramientaVista.fromMap(filas.first);
  }

  Future<HerramientaVista?> obtenerVista(int id) async {
    final db = await _baseDatos.database;
    final filas = await db.rawQuery(
      '$_selectVista WHERE h.id = ? LIMIT 1',
      <Object?>[id],
    );
    return filas.isEmpty ? null : HerramientaVista.fromMap(filas.first);
  }

  Future<Herramienta?> obtener(int id) async {
    final db = await _baseDatos.database;
    final filas = await db.query(
      'herramientas',
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    return filas.isEmpty ? null : Herramienta.fromMap(filas.first);
  }

  /// Registra una herramienta y su movimiento de ingreso inicial.
  Future<int> crear(DatosHerramienta datos, Usuario usuario) async {
    _validarPermiso(usuario);
    final db = await _baseDatos.database;
    try {
      return await db.transaction((txn) async {
        final normalizados = await _validarDatos(txn, datos);
        await _verificarCodigoDisponible(txn, normalizados.codigo);
        final obraNombre = await _nombreObra(txn, normalizados.ubicacionId);
        final trabajadorNombre = await _nombreTrabajador(
          txn,
          normalizados.trabajadorId,
        );
        final ahora = DateTime.now().toUtc();
        final iso = ahora.toIso8601String();
        final id = await txn.insert(
          'herramientas',
          _mapaHerramienta(normalizados, iso),
        );
        await registrarMovimiento(
          txn,
          herramientaId: id,
          herramientaCodigo: normalizados.codigo,
          herramientaNombre: normalizados.nombre,
          tipo: TipoMovimiento.ingreso,
          cantidad: normalizados.cantidad,
          origenTipo: 'proveedor',
          origenId: null,
          origenNombre: 'Registro inicial',
          destinoTipo: normalizados.ubicacionTipo.valorDb,
          destinoId: normalizados.ubicacionId,
          destinoNombre: nombreUbicacion(
            normalizados.ubicacionTipo,
            obraNombre,
          ),
          trabajadorId: normalizados.trabajadorId,
          trabajadorNombre: trabajadorNombre,
          estadoResultante: normalizados.estado,
          usuario: usuario,
          fecha: ahora,
          observaciones: 'Alta de herramienta en el inventario.',
        );
        return id;
      });
    } on DatosException {
      rethrow;
    } on DatabaseException {
      throw const DatosException(
        'No se pudo guardar la herramienta. Revisa que el código no esté repetido.',
      );
    }
  }

  /// Guarda los cambios y agrega un movimiento de ajuste si algo cambió.
  ///
  /// Devuelve `false` cuando no hubo cambios que guardar.
  Future<bool> actualizar(
    int id,
    DatosHerramienta datos,
    Usuario usuario, {
    String? motivoCambio,
  }) async {
    _validarPermiso(usuario);
    final db = await _baseDatos.database;
    try {
      return await db.transaction((txn) async {
        final existente = await _buscar(txn, id);
        final normalizados = await _validarDatos(
          txn,
          datos,
          existente: existente,
        );
        await _verificarCodigoDisponible(
          txn,
          normalizados.codigo,
          excluirId: id,
        );

        final obraAnterior = existente.ubicacionTipo == UbicacionTipo.obra
            ? await _nombreObra(txn, existente.ubicacionId)
            : null;
        final obraNueva = normalizados.ubicacionTipo == UbicacionTipo.obra
            ? await _nombreObra(txn, normalizados.ubicacionId)
            : null;
        final trabajadorAnterior = await _nombreTrabajador(
          txn,
          existente.trabajadorId,
        );
        final trabajadorNuevo = await _nombreTrabajador(
          txn,
          normalizados.trabajadorId,
        );

        final ubicacionAnterior = nombreUbicacion(
          existente.ubicacionTipo,
          obraAnterior,
        );
        final ubicacionNueva = nombreUbicacion(
          normalizados.ubicacionTipo,
          obraNueva,
        );

        final cambios = <String>[];
        if (normalizados.codigo != existente.codigo) {
          cambios.add('código ${existente.codigo} → ${normalizados.codigo}');
        }
        if (normalizados.nombre != existente.nombre) {
          cambios.add('nombre');
        }
        if (normalizados.categoria != existente.categoria) {
          cambios.add(
            'categoría ${existente.categoria.etiqueta} → '
            '${normalizados.categoria.etiqueta}',
          );
        }
        if (normalizados.estado != existente.estado) {
          cambios.add(
            'estado ${existente.estado.etiqueta} → '
            '${normalizados.estado.etiqueta}',
          );
        }
        if (normalizados.esPorCantidad != existente.esPorCantidad) {
          cambios.add(
            normalizados.esPorCantidad
                ? 'control individual → por cantidad'
                : 'control por cantidad → individual',
          );
        }
        if (normalizados.cantidad != existente.cantidad) {
          cambios.add('cantidad ${existente.cantidad} → ${normalizados.cantidad}');
        }
        if (ubicacionAnterior != ubicacionNueva) {
          cambios.add('ubicación $ubicacionAnterior → $ubicacionNueva');
        }
        if (existente.trabajadorId != normalizados.trabajadorId) {
          cambios.add(
            'responsable ${trabajadorAnterior ?? 'sin responsable'} → '
            '${trabajadorNuevo ?? 'sin responsable'}',
          );
        }

        final otrosCambios =
            normalizados.marca != existente.marca ||
                normalizados.modelo != existente.modelo ||
                normalizados.numeroSerie != existente.numeroSerie ||
                normalizados.fotoRuta != existente.fotoRuta ||
                fechaIsoDia(normalizados.fechaCompra) !=
                    fechaIsoDia(existente.fechaCompra) ||
                normalizados.valorCompra != existente.valorCompra ||
                normalizados.observaciones != existente.observaciones;
        if (otrosCambios) cambios.add('datos generales');

        if (cambios.isEmpty) return false;

        final ahora = DateTime.now().toUtc();
        final iso = ahora.toIso8601String();
        await txn.update(
          'herramientas',
          <String, Object?>{..._mapaHerramienta(normalizados, iso)}
            ..remove('creado_en'),
          where: 'id = ?',
          whereArgs: <Object?>[id],
        );

        final observacion = StringBuffer('Edición: ${cambios.join('; ')}.');
        final motivo = motivoCambio?.trim() ?? '';
        if (motivo.isNotEmpty) observacion.write(' Motivo: $motivo');

        final trabajadorMovId =
            normalizados.trabajadorId ?? existente.trabajadorId;
        final trabajadorMovNombre = normalizados.trabajadorId != null
            ? trabajadorNuevo
            : trabajadorAnterior;

        await registrarMovimiento(
          txn,
          herramientaId: id,
          herramientaCodigo: normalizados.codigo,
          herramientaNombre: normalizados.nombre,
          tipo: TipoMovimiento.ajuste,
          cantidad: normalizados.cantidad,
          origenTipo: existente.ubicacionTipo.valorDb,
          origenId: existente.ubicacionId,
          origenNombre: ubicacionAnterior,
          destinoTipo: normalizados.ubicacionTipo.valorDb,
          destinoId: normalizados.ubicacionId,
          destinoNombre: ubicacionNueva,
          trabajadorId: trabajadorMovId,
          trabajadorNombre: trabajadorMovNombre,
          estadoResultante: normalizados.estado,
          usuario: usuario,
          fecha: ahora,
          observaciones: observacion.toString(),
        );
        return true;
      });
    } on DatosException {
      rethrow;
    } on DatabaseException {
      throw const DatosException(
        'No se pudo guardar la herramienta. Revisa que el código no esté repetido.',
      );
    }
  }

  /// Da de baja la herramienta sin eliminarla y registra el ajuste.
  ///
  /// Devuelve `false` si ya estaba dada de baja.
  Future<bool> darDeBaja(int id, Usuario usuario) async {
    _validarPermiso(usuario);
    final db = await _baseDatos.database;
    try {
      return await db.transaction((txn) async {
        final existente = await _buscar(txn, id);
        if (existente.estado == EstadoHerramienta.baja) return false;

        final obraNombre = existente.ubicacionTipo == UbicacionTipo.obra
            ? await _nombreObra(txn, existente.ubicacionId)
            : null;
        final trabajadorNombre = await _nombreTrabajador(
          txn,
          existente.trabajadorId,
        );
        final ubicacion = nombreUbicacion(existente.ubicacionTipo, obraNombre);
        final ahora = DateTime.now().toUtc();
        final iso = ahora.toIso8601String();

        await txn.update(
          'herramientas',
          <String, Object?>{
            'estado': EstadoHerramienta.baja.valorDb,
            'trabajador_id': null,
            'actualizado_en': iso,
          },
          where: 'id = ?',
          whereArgs: <Object?>[id],
        );

        await registrarMovimiento(
          txn,
          herramientaId: id,
          herramientaCodigo: existente.codigo,
          herramientaNombre: existente.nombre,
          tipo: TipoMovimiento.ajuste,
          cantidad: existente.cantidad,
          origenTipo: existente.ubicacionTipo.valorDb,
          origenId: existente.ubicacionId,
          origenNombre: ubicacion,
          destinoTipo: existente.ubicacionTipo.valorDb,
          destinoId: existente.ubicacionId,
          destinoNombre: ubicacion,
          trabajadorId: existente.trabajadorId,
          trabajadorNombre: trabajadorNombre,
          estadoResultante: EstadoHerramienta.baja,
          usuario: usuario,
          fecha: ahora,
          observaciones:
              'Baja de herramienta: estado ${existente.estado.etiqueta} → '
              '${EstadoHerramienta.baja.etiqueta}.',
        );
        return true;
      });
    } on DatosException {
      rethrow;
    } on DatabaseException {
      throw const DatosException('No se pudo dar de baja la herramienta.');
    }
  }

  void _validarPermiso(Usuario usuario) {
    if (!usuario.activo || !usuario.rol.puede(Permiso.gestionarHerramientas)) {
      throw const DatosException(
        'No tienes permiso para gestionar herramientas.',
      );
    }
  }

  Future<DatosHerramienta> _validarDatos(
    DatabaseExecutor db,
    DatosHerramienta datos, {
    Herramienta? existente,
  }) async {
    final codigo = datos.codigo.trim().toUpperCase();
    if (codigo.isEmpty) {
      throw const DatosException('Escribe el código de la herramienta.');
    }
    final nombre = datos.nombre.trim();
    if (nombre.isEmpty) {
      throw const DatosException('Escribe el nombre de la herramienta.');
    }
    if (!datos.valorCompra.isFinite || datos.valorCompra < 0) {
      throw const DatosException('El valor de compra no puede ser negativo.');
    }

    final esPorCantidad = datos.esPorCantidad;
    final cantidad = esPorCantidad ? datos.cantidad : 1;
    if (esPorCantidad && cantidad < 1) {
      throw const DatosException(
        'La cantidad debe ser un número entero mayor que cero.',
      );
    }

    final ubicacionTipo = datos.ubicacionTipo;
    final ubicacionId =
        ubicacionTipo == UbicacionTipo.obra ? datos.ubicacionId : null;
    if (ubicacionTipo == UbicacionTipo.obra) {
      if (ubicacionId == null) {
        throw const DatosException('Selecciona la obra donde está la herramienta.');
      }
      final filas = await db.query(
        'obras',
        columns: <String>['id', 'estado', 'activo'],
        where: 'id = ?',
        whereArgs: <Object?>[ubicacionId],
        limit: 1,
      );
      if (filas.isEmpty) {
        throw const DatosException('La obra seleccionada no existe.');
      }
      final mismaObra = existente != null &&
          existente.ubicacionTipo == UbicacionTipo.obra &&
          existente.ubicacionId == ubicacionId;
      final operativa =
          filas.first['activo'] == 1 && filas.first['estado'] == 'activa';
      if (!operativa && !mismaObra) {
        throw const DatosException(
          'La obra seleccionada no está activa para recibir herramientas.',
        );
      }
    }

    final estado = datos.estado;
    var trabajadorId = datos.trabajadorId;
    if (estado == EstadoHerramienta.asignada) {
      if (trabajadorId == null) {
        throw const DatosException(
          'Selecciona el trabajador responsable de la herramienta.',
        );
      }
      final filas = await db.query(
        'trabajadores',
        columns: <String>['id', 'activo'],
        where: 'id = ?',
        whereArgs: <Object?>[trabajadorId],
        limit: 1,
      );
      if (filas.isEmpty) {
        throw const DatosException('El trabajador seleccionado no existe.');
      }
      final mismoTrabajador =
          existente != null && existente.trabajadorId == trabajadorId;
      if (filas.first['activo'] != 1 && !mismoTrabajador) {
        throw const DatosException(
          'El trabajador seleccionado está inactivo.',
        );
      }
    } else {
      trabajadorId = null;
    }

    return DatosHerramienta(
      codigo: codigo,
      nombre: nombre,
      categoria: datos.categoria,
      marca: _limpiar(datos.marca),
      modelo: _limpiar(datos.modelo),
      numeroSerie: _limpiar(datos.numeroSerie),
      fotoRuta: _limpiar(datos.fotoRuta),
      fechaCompra: datos.fechaCompra,
      valorCompra: datos.valorCompra,
      observaciones: _limpiar(datos.observaciones),
      esPorCantidad: esPorCantidad,
      cantidad: cantidad,
      estado: estado,
      ubicacionTipo: ubicacionTipo,
      ubicacionId: ubicacionId,
      trabajadorId: trabajadorId,
    );
  }

  Map<String, Object?> _mapaHerramienta(DatosHerramienta datos, String iso) =>
      <String, Object?>{
        'codigo': datos.codigo,
        'nombre': datos.nombre,
        'categoria': datos.categoria.valorDb,
        'marca': datos.marca,
        'modelo': datos.modelo,
        'numero_serie': datos.numeroSerie,
        'foto_ruta': datos.fotoRuta,
        'fecha_compra': fechaIsoDia(datos.fechaCompra),
        'valor_compra': datos.valorCompra,
        'observaciones': datos.observaciones,
        'es_por_cantidad': datos.esPorCantidad ? 1 : 0,
        'cantidad': datos.cantidad,
        'estado': datos.estado.valorDb,
        'ubicacion_tipo': datos.ubicacionTipo.valorDb,
        'ubicacion_id': datos.ubicacionId,
        'trabajador_id': datos.trabajadorId,
        'creado_en': iso,
        'actualizado_en': iso,
      };

  String? _limpiar(String? valor) {
    final texto = valor?.trim() ?? '';
    return texto.isEmpty ? null : texto;
  }

  Future<Herramienta> _buscar(DatabaseExecutor db, int id) async {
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

  Future<void> _verificarCodigoDisponible(
    DatabaseExecutor db,
    String codigo, {
    int? excluirId,
  }) async {
    final filas = await db.query(
      'herramientas',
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
      throw DatosException('Ya existe una herramienta con el código $codigo.');
    }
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

  Future<String?> _nombreTrabajador(DatabaseExecutor db, int? id) async {
    if (id == null) return null;
    final filas = await db.query(
      'trabajadores',
      columns: <String>['nombre'],
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    return filas.isEmpty ? null : filas.first['nombre'] as String;
  }
}
