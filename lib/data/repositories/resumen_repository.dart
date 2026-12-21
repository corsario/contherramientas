import '../database/app_database.dart';

/// Conteo de registros de la base local para la pantalla de inicio.
class ResumenRepository {
  ResumenRepository(this._baseDatos);

  final AppDatabase _baseDatos;

  /// Tablas principales del modelo de datos.
  static const List<String> tablas = <String>[
    'obras',
    'herramientas',
    'trabajadores',
    'movimientos',
    'traslados',
    'detalle_traslado',
    'usuarios',
  ];

  Future<Map<String, int>> contarRegistros() async {
    final db = await _baseDatos.database;
    final resultado = <String, int>{};
    for (final tabla in tablas) {
      final filas = await db.rawQuery('SELECT COUNT(*) AS total FROM $tabla');
      final valor = filas.first['total'];
      resultado[tabla] = valor is int ? valor : 0;
    }
    return resultado;
  }
}
