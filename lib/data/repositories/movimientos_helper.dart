import 'package:sqflite/sqflite.dart';

import '../models/enums.dart';
import '../models/modelos.dart';

String nombreUbicacion(UbicacionTipo tipo, String? obraNombre) =>
    tipo == UbicacionTipo.almacenCentral
        ? 'Almacén central'
        : 'Obra: ${obraNombre ?? ''}';

/// Inserta un registro inmutable en el historial de movimientos.
Future<int> registrarMovimiento(
  DatabaseExecutor db, {
  required int herramientaId,
  required String herramientaCodigo,
  required String herramientaNombre,
  required TipoMovimiento tipo,
  required int cantidad,
  required String origenTipo,
  int? origenId,
  required String origenNombre,
  required String destinoTipo,
  int? destinoId,
  required String destinoNombre,
  int? trabajadorId,
  String? trabajadorNombre,
  required EstadoHerramienta estadoResultante,
  String? condicion,
  int? trasladoId,
  required Usuario usuario,
  required DateTime fecha,
  String? observaciones,
}) {
  final iso = fecha.toUtc().toIso8601String();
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
    'usuario_id': usuario.id,
    'usuario_nombre': usuario.nombre,
    'usuario_correo': usuario.correo,
    'usuario_rol': usuario.rol.valorDb,
    'observaciones': observaciones,
    'fecha': iso,
    'creado_en': iso,
  });
}
