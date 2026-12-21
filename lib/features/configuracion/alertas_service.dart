import 'package:sqflite/sqflite.dart';

import '../../core/formato.dart';
import '../../data/database/app_database.dart';
import '../../data/models/enums.dart';
import '../../data/models/modelos.dart';
import '../../data/repositories/movimientos_repository.dart';

class Alerta {
  const Alerta({
    required this.titulo,
    required this.detalle,
  });

  final String titulo;
  final String detalle;
}

class AlertasService {
  AlertasService(this._baseDatos);

  final AppDatabase _baseDatos;
  final MovimientosRepository _movimientos = MovimientosRepository(_baseDatos);

  Future<List<Alerta>> calcular(int diasAlerta) async {
    final db = await _baseDatos.database;
    final alertas = <Alerta>[];

    // Herramientas asignadas por más de N días.
    final asignadas = await db.query(
      'herramientas',
      where: "estado = ?",
      whereArgs: <Object?>[EstadoHerramienta.asignada.valorDb],
    );
    for (final fila in asignadas) {
      final herramienta = Herramienta.fromMap(fila);
      final movimientos = await _movimientos.listarPorHerramienta(herramienta.id);
      DateTime? ultimaSalida;
      for (final movimiento in movimientos) {
        if (movimiento.tipo == TipoMovimiento.salida) {
          if (ultimaSalida == null || movimiento.fecha.isAfter(ultimaSalida)) {
            ultimaSalida = movimiento.fecha;
          }
        }
      }
      if (ultimaSalida != null) {
        final dias = DateTime.now().difference(ultimaSalida).inDays;
        if (dias >= diasAlerta) {
          alertas.add(
            Alerta(
              titulo: '${herramienta.codigo} · ${herramienta.nombre}',
              detalle:
                  'Asignada hace $dias día${dias == 1 ? '' : 's'} (límite $diasAlerta).',
            ),
          );
        }
      }
    }

    // Herramientas en mantenimiento, dañadas o perdidas.
    final criticas = await db.query(
      'herramientas',
      where: "estado IN (?, ?, ?)",
      whereArgs: <Object?>[
        EstadoHerramienta.enMantenimiento.valorDb,
        EstadoHerramienta.danada.valorDb,
        EstadoHerramienta.perdida.valorDb,
      ],
    );
    for (final fila in criticas) {
      final herramienta = Herramienta.fromMap(fila);
      alertas.add(
        Alerta(
          titulo: '${herramienta.codigo} · ${herramienta.nombre}',
          detalle: 'Estado: ${herramienta.estado.etiqueta}.',
          icono: null,
          color: null,
        ),
      );
    }

    // Traslados pendientes.
    final trasladosPendientes = await db.query(
      'traslados',
      where: "estado IN (?, ?)",
      whereArgs: <Object?>[
        EstadoTraslado.solicitud.valorDb,
        EstadoTraslado.enTransito.valorDb,
      ],
    );
    if (trasladosPendientes.isNotEmpty) {
      alertas.add(
        Alerta(
          titulo: 'Traslados pendientes',
          detalle:
              '${trasladosPendientes.length} traslado${trasladosPendientes.length == 1 ? '' : 's'} en solicitud o en tránsito.',
          icono: null,
          color: null,
        ),
      );
    }

    // Herramientas en obras finalizadas.
    final enObrasFinalizadas = await db.rawQuery('''
      SELECT h.codigo, h.nombre
      FROM herramientas h
      JOIN obras o ON o.id = h.ubicacion_id
      WHERE h.ubicacion_tipo = 'obra' AND o.estado = 'finalizada'
    ''');
    for (final fila in enObrasFinalizadas) {
      alertas.add(
        Alerta(
          titulo: '${fila['codigo']} · ${fila['nombre']}',
          detalle: 'Ubicada en una obra finalizada.',
          icono: null,
          color: null,
        ),
      );
    }

    return alertas;
  }
}
