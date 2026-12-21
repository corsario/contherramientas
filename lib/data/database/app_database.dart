import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'esquema.dart';
import 'seed_datos.dart';

/// Punto unico de acceso a la base SQLite local.
class AppDatabase {
  AppDatabase._(this._factory, this._path);

  /// Base de datos de la aplicacion en el dispositivo.
  static final AppDatabase instance = AppDatabase._(null, null);

  /// Permite inyectar una base en memoria para las pruebas.
  factory AppDatabase.custom({
    required DatabaseFactory factory,
    required String path,
  }) =>
      AppDatabase._(factory, path);

  static const String nombreArchivo = 'obras_control.db';
  static const int versionEsquema = Esquema.version;

  final DatabaseFactory? _factory;
  final String? _path;

  Database? _db;
  Future<Database>? _abriendo;

  Future<Database> get database {
    final existente = _db;
    if (existente != null) {
      return Future<Database>.value(existente);
    }
    return _abriendo ??= _abrir();
  }

  Future<Database> _abrir() async {
    final opciones = OpenDatabaseOptions(
      version: versionEsquema,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await Esquema.crear(db);
        await SeedDatos.insertar(db);
      },
      onUpgrade: (db, versionAnterior, versionNueva) async {
        // Version 1: no hay migraciones pendientes.
      },
    );

    try {
      final Database db;
      final factory = _factory;
      final rutaPersonalizada = _path;
      if (factory != null && rutaPersonalizada != null) {
        db = await factory.openDatabase(rutaPersonalizada, options: opciones);
      } else {
        final ruta = p.join(await getDatabasesPath(), nombreArchivo);
        db = await openDatabase(ruta, options: opciones);
      }
      _db = db;
      return db;
    } finally {
      _abriendo = null;
    }
  }

  Future<void> cerrar() async {
    final db = _db;
    _db = null;
    _abriendo = null;
    if (db != null && db.isOpen) {
      await db.close();
    }
  }
}
