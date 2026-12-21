import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../../data/database/app_database.dart';

class RespaldoService {
  RespaldoService(this._baseDatos);

  final AppDatabase _baseDatos;

  static const List<String> _tablas = <String>[
    'obras',
    'trabajadores',
    'herramientas',
    'traslados',
    'detalle_traslado',
    'movimientos',
    'configuracion',
  ];

  Future<String> exportar() async {
    final db = await _baseDatos.database;
    final datos = <String, dynamic>{'version': 1};
    for (final tabla in _tablas) {
      datos[tabla] = await db.query(tabla);
    }
    final contenido = const JsonEncoder.withIndent('  ').convert(datos);
    final dir = await getApplicationDocumentsDirectory();
    final archivo = File(
      p.join(dir.path, 'respaldo_obras_control_${_sello()}.json'),
    );
    await archivo.writeAsString(contenido);
    return archivo.path;
  }

  Future<void> importar(String ruta) async {
    final archivo = File(ruta);
    final texto = await archivo.readAsString();
    final datos = jsonDecode(texto) as Map<String, dynamic>;
    if (datos['version'] != 1) {
      throw const FormatException('Versión de respaldo no soportada.');
    }
    final db = await _baseDatos.database;
    await db.transaction((txn) async {
      await txn.delete('detalle_traslado');
      await txn.delete('movimientos');
      await txn.delete('traslados');
      await txn.delete('herramientas');
      await txn.delete('trabajadores');
      await txn.delete('obras');
      await txn.delete('configuracion');

      for (final tabla in _tablas) {
        final filas = (datos[tabla] as List<dynamic>? ?? <dynamic>[])
            .cast<Map<String, dynamic>>();
        for (final fila in filas) {
          await txn.insert(
            tabla,
            fila.map((clave, valor) => MapEntry(clave, valor)),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }
    });
  }

  String _sello() {
    final ahora = DateTime.now();
    return '${ahora.year}${_dos(ahora.month)}${_dos(ahora.day)}'
        '_${_dos(ahora.hour)}${_dos(ahora.minute)}${_dos(ahora.second)}';
  }

  String _dos(int valor) => valor.toString().padLeft(2, '0');
}
