import 'package:sqflite/sqflite.dart';

/// Esquema relacional de la base local SQLite.
///
/// Las reglas de negocio criticas se refuerzan con restricciones CHECK,
/// llaves foraneas y disparadores (triggers) que impiden borrar o alterar
/// registros protegidos.
class Esquema {
  Esquema._();

  static const int version = 1;

  static Future<void> crear(Database db) async {
    await db.execute('''
      CREATE TABLE usuarios (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre TEXT NOT NULL,
        correo TEXT NOT NULL COLLATE NOCASE UNIQUE,
        contrasena_hash TEXT NOT NULL,
        rol TEXT NOT NULL CHECK (rol IN ('administrador', 'almacenista', 'consulta')),
        activo INTEGER NOT NULL DEFAULT 1 CHECK (activo IN (0, 1)),
        creado_en TEXT NOT NULL,
        actualizado_en TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE obras (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre TEXT NOT NULL,
        codigo TEXT NOT NULL UNIQUE,
        direccion TEXT,
        responsable TEXT,
        fecha_inicio TEXT,
        fecha_fin TEXT,
        estado TEXT NOT NULL DEFAULT 'activa'
          CHECK (estado IN ('activa', 'pausada', 'finalizada')),
        activo INTEGER NOT NULL DEFAULT 1 CHECK (activo IN (0, 1)),
        creado_en TEXT NOT NULL,
        actualizado_en TEXT NOT NULL,
        CHECK (
          fecha_fin IS NULL OR fecha_inicio IS NULL OR fecha_fin >= fecha_inicio
        )
      )
    ''');

    await db.execute('''
      CREATE TABLE trabajadores (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre TEXT NOT NULL,
        documento_identidad TEXT NOT NULL UNIQUE,
        cargo TEXT,
        telefono TEXT,
        obra_asignada_id INTEGER REFERENCES obras(id) ON DELETE RESTRICT,
        foto_ruta TEXT,
        activo INTEGER NOT NULL DEFAULT 1 CHECK (activo IN (0, 1)),
        creado_en TEXT NOT NULL,
        actualizado_en TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE herramientas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        codigo TEXT NOT NULL UNIQUE,
        nombre TEXT NOT NULL,
        categoria TEXT NOT NULL CHECK (
          categoria IN ('manual', 'electrica', 'medicion', 'andamios', 'maquinaria', 'otra')
        ),
        marca TEXT,
        modelo TEXT,
        numero_serie TEXT,
        foto_ruta TEXT,
        fecha_compra TEXT,
        valor_compra REAL NOT NULL DEFAULT 0 CHECK (valor_compra >= 0),
        observaciones TEXT,
        es_por_cantidad INTEGER NOT NULL DEFAULT 0
          CHECK (es_por_cantidad IN (0, 1)),
        cantidad INTEGER NOT NULL DEFAULT 1 CHECK (cantidad > 0),
        estado TEXT NOT NULL DEFAULT 'disponible' CHECK (
          estado IN (
            'disponible', 'asignada', 'en_traslado', 'en_mantenimiento',
            'danada', 'perdida', 'baja'
          )
        ),
        ubicacion_tipo TEXT NOT NULL DEFAULT 'almacen_central'
          CHECK (ubicacion_tipo IN ('almacen_central', 'obra')),
        ubicacion_id INTEGER REFERENCES obras(id) ON DELETE RESTRICT,
        trabajador_id INTEGER REFERENCES trabajadores(id) ON DELETE RESTRICT,
        creado_en TEXT NOT NULL,
        actualizado_en TEXT NOT NULL,
        CHECK (
          (ubicacion_tipo = 'almacen_central' AND ubicacion_id IS NULL)
          OR (ubicacion_tipo = 'obra' AND ubicacion_id IS NOT NULL)
        ),
        CHECK (es_por_cantidad = 1 OR cantidad = 1),
        CHECK (estado <> 'asignada' OR trabajador_id IS NOT NULL)
      )
    ''');

    await db.execute('''
      CREATE TABLE traslados (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        origen_tipo TEXT NOT NULL
          CHECK (origen_tipo IN ('almacen_central', 'obra')),
        origen_id INTEGER REFERENCES obras(id) ON DELETE RESTRICT,
        origen_nombre TEXT NOT NULL,
        destino_tipo TEXT NOT NULL
          CHECK (destino_tipo IN ('almacen_central', 'obra')),
        destino_id INTEGER REFERENCES obras(id) ON DELETE RESTRICT,
        destino_nombre TEXT NOT NULL,
        estado TEXT NOT NULL DEFAULT 'solicitud'
          CHECK (estado IN ('solicitud', 'en_transito', 'recibido', 'cancelado')),
        responsable_envia TEXT,
        responsable_recibe TEXT,
        fecha_solicitud TEXT NOT NULL,
        fecha_envio TEXT,
        fecha_recepcion TEXT,
        observaciones TEXT,
        usuario_solicita_id INTEGER NOT NULL
          REFERENCES usuarios(id) ON DELETE RESTRICT,
        usuario_envia_id INTEGER REFERENCES usuarios(id) ON DELETE RESTRICT,
        usuario_recibe_id INTEGER REFERENCES usuarios(id) ON DELETE RESTRICT,
        CHECK (
          (origen_tipo = 'almacen_central' AND origen_id IS NULL)
          OR (origen_tipo = 'obra' AND origen_id IS NOT NULL)
        ),
        CHECK (
          (destino_tipo = 'almacen_central' AND destino_id IS NULL)
          OR (destino_tipo = 'obra' AND destino_id IS NOT NULL)
        ),
        CHECK (
          NOT (
            origen_tipo = destino_tipo
            AND COALESCE(origen_id, 0) = COALESCE(destino_id, 0)
          )
        )
      )
    ''');

    await db.execute('''
      CREATE TABLE detalle_traslado (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        traslado_id INTEGER NOT NULL
          REFERENCES traslados(id) ON DELETE CASCADE,
        herramienta_id INTEGER NOT NULL
          REFERENCES herramientas(id) ON DELETE RESTRICT,
        cantidad INTEGER NOT NULL CHECK (cantidad > 0),
        estado_previo_herramienta TEXT CHECK (
          estado_previo_herramienta IS NULL
          OR estado_previo_herramienta IN (
            'disponible', 'asignada', 'en_traslado', 'en_mantenimiento',
            'danada', 'perdida', 'baja'
          )
        ),
        observaciones TEXT,
        UNIQUE (traslado_id, herramienta_id)
      )
    ''');

    await db.execute('''
      CREATE TABLE movimientos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        herramienta_id INTEGER NOT NULL
          REFERENCES herramientas(id) ON DELETE RESTRICT,
        herramienta_codigo TEXT NOT NULL,
        herramienta_nombre TEXT NOT NULL,
        tipo TEXT NOT NULL CHECK (
          tipo IN (
            'ingreso', 'salida', 'devolucion', 'traslado_solicitado',
            'traslado_enviado', 'traslado_recibido', 'traslado_cancelado',
            'ajuste'
          )
        ),
        cantidad INTEGER NOT NULL CHECK (cantidad > 0),
        origen_tipo TEXT NOT NULL,
        origen_id INTEGER,
        origen_nombre TEXT NOT NULL,
        destino_tipo TEXT NOT NULL,
        destino_id INTEGER,
        destino_nombre TEXT NOT NULL,
        trabajador_id INTEGER REFERENCES trabajadores(id) ON DELETE RESTRICT,
        trabajador_nombre TEXT,
        estado_resultante TEXT NOT NULL CHECK (
          estado_resultante IN (
            'disponible', 'asignada', 'en_traslado', 'en_mantenimiento',
            'danada', 'perdida', 'baja'
          )
        ),
        condicion TEXT,
        traslado_id INTEGER REFERENCES traslados(id) ON DELETE RESTRICT,
        usuario_id INTEGER NOT NULL REFERENCES usuarios(id) ON DELETE RESTRICT,
        usuario_nombre TEXT NOT NULL,
        usuario_correo TEXT NOT NULL,
        usuario_rol TEXT NOT NULL
          CHECK (usuario_rol IN ('administrador', 'almacenista', 'consulta')),
        observaciones TEXT,
        fecha TEXT NOT NULL,
        creado_en TEXT NOT NULL
      )
    ''');

    // Configuracion interna: sesion activa, dias de alerta, etc.
    await db.execute('''
      CREATE TABLE configuracion (
        clave TEXT PRIMARY KEY,
        valor TEXT NOT NULL,
        actualizado_en TEXT NOT NULL
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_trabajadores_obra ON trabajadores(obra_asignada_id)',
    );
    await db.execute(
      'CREATE INDEX idx_herramientas_ubicacion ON herramientas(ubicacion_tipo, ubicacion_id)',
    );
    await db.execute(
      'CREATE INDEX idx_herramientas_estado ON herramientas(estado)',
    );
    await db.execute(
      'CREATE INDEX idx_herramientas_trabajador ON herramientas(trabajador_id)',
    );
    await db.execute(
      'CREATE INDEX idx_traslados_estado ON traslados(estado)',
    );
    await db.execute(
      'CREATE INDEX idx_detalle_traslado_traslado ON detalle_traslado(traslado_id)',
    );
    await db.execute(
      'CREATE INDEX idx_movimientos_herramienta ON movimientos(herramienta_id, fecha)',
    );
    await db.execute(
      'CREATE INDEX idx_movimientos_fecha ON movimientos(fecha)',
    );

    // Los movimientos son inmutables: no se actualizan ni se eliminan.
    await db.execute('''
      CREATE TRIGGER movimientos_no_actualizar
      BEFORE UPDATE ON movimientos
      BEGIN
        SELECT RAISE(ABORT, 'Los movimientos son inmutables: no se pueden modificar.');
      END
    ''');
    await db.execute('''
      CREATE TRIGGER movimientos_no_eliminar
      BEFORE DELETE ON movimientos
      BEGIN
        SELECT RAISE(ABORT, 'Los movimientos son inmutables: no se pueden eliminar.');
      END
    ''');

    // Una herramienta con movimientos o traslados no se elimina: se da de baja.
    await db.execute('''
      CREATE TRIGGER herramientas_proteger_eliminacion
      BEFORE DELETE ON herramientas
      WHEN EXISTS (SELECT 1 FROM movimientos WHERE herramienta_id = OLD.id)
        OR EXISTS (SELECT 1 FROM detalle_traslado WHERE herramienta_id = OLD.id)
      BEGIN
        SELECT RAISE(ABORT, 'La herramienta tiene movimientos: solo se puede dar de baja.');
      END
    ''');

    // Una obra con movimientos, traslados o elementos asociados no se elimina.
    await db.execute('''
      CREATE TRIGGER obras_proteger_eliminacion
      BEFORE DELETE ON obras
      WHEN EXISTS (
          SELECT 1 FROM movimientos
          WHERE (origen_tipo = 'obra' AND origen_id = OLD.id)
             OR (destino_tipo = 'obra' AND destino_id = OLD.id)
        )
        OR EXISTS (
          SELECT 1 FROM traslados
          WHERE (origen_tipo = 'obra' AND origen_id = OLD.id)
             OR (destino_tipo = 'obra' AND destino_id = OLD.id)
        )
        OR EXISTS (
          SELECT 1 FROM herramientas
          WHERE ubicacion_tipo = 'obra' AND ubicacion_id = OLD.id
        )
        OR EXISTS (
          SELECT 1 FROM trabajadores WHERE obra_asignada_id = OLD.id
        )
      BEGIN
        SELECT RAISE(ABORT, 'La obra tiene registros asociados: solo se puede desactivar.');
      END
    ''');

    // Un trabajador con movimientos o herramientas asignadas no se elimina.
    await db.execute('''
      CREATE TRIGGER trabajadores_proteger_eliminacion
      BEFORE DELETE ON trabajadores
      WHEN EXISTS (SELECT 1 FROM movimientos WHERE trabajador_id = OLD.id)
        OR EXISTS (SELECT 1 FROM herramientas WHERE trabajador_id = OLD.id)
      BEGIN
        SELECT RAISE(ABORT, 'El trabajador tiene registros asociados: solo se puede desactivar.');
      END
    ''');
  }
}
