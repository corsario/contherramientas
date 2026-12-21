import 'enums.dart';
import 'modelos.dart';

/// Herramienta con el nombre de su obra y de su responsable actual.
class HerramientaVista {
  const HerramientaVista({
    required this.herramienta,
    this.obraNombre,
    this.trabajadorNombre,
  });

  factory HerramientaVista.fromMap(Map<String, Object?> mapa) =>
      HerramientaVista(
        herramienta: Herramienta.fromMap(mapa),
        obraNombre: mapa['obra_nombre'] as String?,
        trabajadorNombre: mapa['trabajador_nombre'] as String?,
      );

  final Herramienta herramienta;
  final String? obraNombre;
  final String? trabajadorNombre;

  String get ubicacionNombre {
    if (herramienta.ubicacionTipo == UbicacionTipo.almacenCentral) {
      return 'Almacén central';
    }
    final nombre = obraNombre;
    if (nombre == null) return 'Obra #${herramienta.ubicacionId ?? '?'}';
    return 'Obra: $nombre';
  }
}

/// Trabajador con el nombre de su obra y el conteo de herramientas asignadas.
class TrabajadorVista {
  const TrabajadorVista({
    required this.trabajador,
    this.obraNombre,
    this.herramientasAsignadas = 0,
  });

  factory TrabajadorVista.fromMap(Map<String, Object?> mapa) {
    final conteo = mapa['herramientas_asignadas'];
    return TrabajadorVista(
      trabajador: Trabajador.fromMap(mapa),
      obraNombre: mapa['obra_nombre'] as String?,
      herramientasAsignadas:
          conteo is int ? conteo : (conteo is num ? conteo.toInt() : 0),
    );
  }

  final Trabajador trabajador;
  final String? obraNombre;
  final int herramientasAsignadas;

  String get obraNombreVisible => obraNombre ?? 'Sin obra asignada';
}
