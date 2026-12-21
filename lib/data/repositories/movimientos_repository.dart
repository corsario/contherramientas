import '../database/app_database.dart';
import '../models/modelos.dart';

/// Consulta del historial de movimientos (kardex inmutable).
class MovimientosRepository {
  MovimientosRepository(this._baseDatos);

  final AppDatabase _baseDatos;

  Future<List<Movimiento>> listarPorHerramienta(int herramientaId) =>
      _listar('herramienta_id = ?', herramientaId);

  Future<List<Movimiento>> listarPorTrabajador(int trabajadorId) =>
      _listar('trabajador_id = ?', trabajadorId);

  Future<List<Movimiento>> _listar(String where, int id) async {
    final db = await _baseDatos.database;
    final filas = await db.query(
      'movimientos',
      where: where,
      whereArgs: <Object?>[id],
      orderBy: 'fecha DESC, id DESC',
    );
    return filas.map(Movimiento.fromMap).toList();
  }
}
