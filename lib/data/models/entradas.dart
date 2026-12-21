import 'enums.dart';

/// Datos del formulario de una obra.
class DatosObra {
  const DatosObra({
    required this.nombre,
    required this.codigo,
    this.direccion,
    this.responsable,
    this.fechaInicio,
    this.fechaFin,
    required this.estado,
  });

  final String nombre;
  final String codigo;
  final String? direccion;
  final String? responsable;
  final DateTime? fechaInicio;
  final DateTime? fechaFin;
  final EstadoObra estado;
}

/// Datos del formulario de una herramienta.
class DatosHerramienta {
  const DatosHerramienta({
    required this.codigo,
    required this.nombre,
    required this.categoria,
    this.marca,
    this.modelo,
    this.numeroSerie,
    this.fotoRuta,
    this.fechaCompra,
    this.valorCompra = 0,
    this.observaciones,
    this.esPorCantidad = false,
    this.cantidad = 1,
    required this.estado,
    required this.ubicacionTipo,
    this.ubicacionId,
    this.trabajadorId,
  });

  final String codigo;
  final String nombre;
  final CategoriaHerramienta categoria;
  final String? marca;
  final String? modelo;
  final String? numeroSerie;
  final String? fotoRuta;
  final DateTime? fechaCompra;
  final double valorCompra;
  final String? observaciones;
  final bool esPorCantidad;
  final int cantidad;
  final EstadoHerramienta estado;
  final UbicacionTipo ubicacionTipo;
  final int? ubicacionId;
  final int? trabajadorId;
}

/// Datos del formulario de un trabajador.
class DatosTrabajador {
  const DatosTrabajador({
    required this.nombre,
    required this.documentoIdentidad,
    this.cargo,
    this.telefono,
    this.obraAsignadaId,
    this.fotoRuta,
    this.activo = true,
  });

  final String nombre;
  final String documentoIdentidad;
  final String? cargo;
  final String? telefono;
  final int? obraAsignadaId;
  final String? fotoRuta;
  final bool activo;
}
