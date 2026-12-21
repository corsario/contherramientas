import '../../core/formato.dart';
import 'enums.dart';

int _entero(Object? valor, {int porDefecto = 0}) {
  if (valor is int) return valor;
  if (valor is num) return valor.toInt();
  if (valor is String) return int.tryParse(valor) ?? porDefecto;
  return porDefecto;
}

int? _enteroOpcional(Object? valor) => valor == null ? null : _entero(valor);

double _decimal(Object? valor, {double porDefecto = 0}) {
  if (valor is double) return valor;
  if (valor is num) return valor.toDouble();
  if (valor is String) return double.tryParse(valor) ?? porDefecto;
  return porDefecto;
}

bool _booleano(Object? valor) => _entero(valor) == 1;

int _aEntero(bool valor) => valor ? 1 : 0;

DateTime _fecha(Object? valor) => DateTime.parse(valor as String);

DateTime? _fechaOpcional(Object? valor) =>
    valor == null ? null : DateTime.parse(valor as String);

String? _textoOpcional(Object? valor) => valor as String?;

/// Fila de la tabla `usuarios`.
class Usuario {
  const Usuario({
    required this.id,
    required this.nombre,
    required this.correo,
    required this.contrasenaHash,
    required this.rol,
    required this.activo,
    required this.creadoEn,
    required this.actualizadoEn,
  });

  factory Usuario.fromMap(Map<String, Object?> mapa) => Usuario(
        id: _entero(mapa['id']),
        nombre: mapa['nombre'] as String,
        correo: mapa['correo'] as String,
        contrasenaHash: mapa['contrasena_hash'] as String,
        rol: Rol.desdeDb(mapa['rol'] as String),
        activo: _booleano(mapa['activo']),
        creadoEn: _fecha(mapa['creado_en']),
        actualizadoEn: _fecha(mapa['actualizado_en']),
      );

  final int id;
  final String nombre;
  final String correo;

  /// Hash PBKDF2; nunca se muestra en la interfaz.
  final String contrasenaHash;
  final Rol rol;
  final bool activo;
  final DateTime creadoEn;
  final DateTime actualizadoEn;

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'nombre': nombre,
        'correo': correo,
        'contrasena_hash': contrasenaHash,
        'rol': rol.valorDb,
        'activo': _aEntero(activo),
        'creado_en': creadoEn.toUtc().toIso8601String(),
        'actualizado_en': actualizadoEn.toUtc().toIso8601String(),
      };
}

/// Fila de la tabla `obras`.
class Obra {
  const Obra({
    required this.id,
    required this.nombre,
    required this.codigo,
    required this.direccion,
    required this.responsable,
    required this.fechaInicio,
    required this.fechaFin,
    required this.estado,
    required this.activo,
    required this.creadoEn,
    required this.actualizadoEn,
  });

  factory Obra.fromMap(Map<String, Object?> mapa) => Obra(
        id: _entero(mapa['id']),
        nombre: mapa['nombre'] as String,
        codigo: mapa['codigo'] as String,
        direccion: mapa['direccion'] as String? ?? '',
        responsable: mapa['responsable'] as String? ?? '',
        fechaInicio: _fechaOpcional(mapa['fecha_inicio']),
        fechaFin: _fechaOpcional(mapa['fecha_fin']),
        estado: EstadoObra.desdeDb(mapa['estado'] as String),
        activo: _booleano(mapa['activo']),
        creadoEn: _fecha(mapa['creado_en']),
        actualizadoEn: _fecha(mapa['actualizado_en']),
      );

  final int id;
  final String nombre;
  final String codigo;
  final String direccion;
  final String responsable;
  final DateTime? fechaInicio;
  final DateTime? fechaFin;
  final EstadoObra estado;
  final bool activo;
  final DateTime creadoEn;
  final DateTime actualizadoEn;

  bool get estaOperativa => activo && estado == EstadoObra.activa;

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'nombre': nombre,
        'codigo': codigo,
        'direccion': direccion,
        'responsable': responsable,
        'fecha_inicio': fechaIsoDia(fechaInicio),
        'fecha_fin': fechaIsoDia(fechaFin),
        'estado': estado.valorDb,
        'activo': _aEntero(activo),
        'creado_en': creadoEn.toUtc().toIso8601String(),
        'actualizado_en': actualizadoEn.toUtc().toIso8601String(),
      };
}

/// Fila de la tabla `herramientas`.
class Herramienta {
  const Herramienta({
    required this.id,
    required this.codigo,
    required this.nombre,
    required this.categoria,
    required this.marca,
    required this.modelo,
    required this.numeroSerie,
    required this.fotoRuta,
    required this.fechaCompra,
    required this.valorCompra,
    required this.observaciones,
    required this.esPorCantidad,
    required this.cantidad,
    required this.estado,
    required this.ubicacionTipo,
    required this.ubicacionId,
    required this.trabajadorId,
    required this.creadoEn,
    required this.actualizadoEn,
  });

  factory Herramienta.fromMap(Map<String, Object?> mapa) => Herramienta(
        id: _entero(mapa['id']),
        codigo: mapa['codigo'] as String,
        nombre: mapa['nombre'] as String,
        categoria: CategoriaHerramienta.desdeDb(mapa['categoria'] as String),
        marca: _textoOpcional(mapa['marca']),
        modelo: _textoOpcional(mapa['modelo']),
        numeroSerie: _textoOpcional(mapa['numero_serie']),
        fotoRuta: _textoOpcional(mapa['foto_ruta']),
        fechaCompra: _fechaOpcional(mapa['fecha_compra']),
        valorCompra: _decimal(mapa['valor_compra']),
        observaciones: _textoOpcional(mapa['observaciones']),
        esPorCantidad: _booleano(mapa['es_por_cantidad']),
        cantidad: _entero(mapa['cantidad'], porDefecto: 1),
        estado: EstadoHerramienta.desdeDb(mapa['estado'] as String),
        ubicacionTipo: UbicacionTipo.desdeDb(mapa['ubicacion_tipo'] as String),
        ubicacionId: _enteroOpcional(mapa['ubicacion_id']),
        trabajadorId: _enteroOpcional(mapa['trabajador_id']),
        creadoEn: _fecha(mapa['creado_en']),
        actualizadoEn: _fecha(mapa['actualizado_en']),
      );

  final int id;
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

  /// Para herramientas por cantidad, `cantidad` es el tamano del lote.
  /// El lote se controla como una sola unidad de inventario.
  final int cantidad;
  final EstadoHerramienta estado;
  final UbicacionTipo ubicacionTipo;
  final int? ubicacionId;
  final int? trabajadorId;
  final DateTime creadoEn;
  final DateTime actualizadoEn;

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'codigo': codigo,
        'nombre': nombre,
        'categoria': categoria.valorDb,
        'marca': marca,
        'modelo': modelo,
        'numero_serie': numeroSerie,
        'foto_ruta': fotoRuta,
        'fecha_compra': fechaIsoDia(fechaCompra),
        'valor_compra': valorCompra,
        'observaciones': observaciones,
        'es_por_cantidad': _aEntero(esPorCantidad),
        'cantidad': cantidad,
        'estado': estado.valorDb,
        'ubicacion_tipo': ubicacionTipo.valorDb,
        'ubicacion_id': ubicacionId,
        'trabajador_id': trabajadorId,
        'creado_en': creadoEn.toUtc().toIso8601String(),
        'actualizado_en': actualizadoEn.toUtc().toIso8601String(),
      };
}

/// Fila de la tabla `trabajadores`.
class Trabajador {
  const Trabajador({
    required this.id,
    required this.nombre,
    required this.documentoIdentidad,
    required this.cargo,
    required this.telefono,
    required this.obraAsignadaId,
    required this.fotoRuta,
    required this.activo,
    required this.creadoEn,
    required this.actualizadoEn,
  });

  factory Trabajador.fromMap(Map<String, Object?> mapa) => Trabajador(
        id: _entero(mapa['id']),
        nombre: mapa['nombre'] as String,
        documentoIdentidad: mapa['documento_identidad'] as String,
        cargo: _textoOpcional(mapa['cargo']),
        telefono: _textoOpcional(mapa['telefono']),
        obraAsignadaId: _enteroOpcional(mapa['obra_asignada_id']),
        fotoRuta: _textoOpcional(mapa['foto_ruta']),
        activo: _booleano(mapa['activo']),
        creadoEn: _fecha(mapa['creado_en']),
        actualizadoEn: _fecha(mapa['actualizado_en']),
      );

  final int id;
  final String nombre;
  final String documentoIdentidad;
  final String? cargo;
  final String? telefono;
  final int? obraAsignadaId;
  final String? fotoRuta;
  final bool activo;
  final DateTime creadoEn;
  final DateTime actualizadoEn;

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'nombre': nombre,
        'documento_identidad': documentoIdentidad,
        'cargo': cargo,
        'telefono': telefono,
        'obra_asignada_id': obraAsignadaId,
        'foto_ruta': fotoRuta,
        'activo': _aEntero(activo),
        'creado_en': creadoEn.toUtc().toIso8601String(),
        'actualizado_en': actualizadoEn.toUtc().toIso8601String(),
      };
}

/// Fila de la tabla `movimientos`. Es un registro inmutable.
class Movimiento {
  const Movimiento({
    required this.id,
    required this.herramientaId,
    required this.herramientaCodigo,
    required this.herramientaNombre,
    required this.tipo,
    required this.cantidad,
    required this.origenTipo,
    required this.origenId,
    required this.origenNombre,
    required this.destinoTipo,
    required this.destinoId,
    required this.destinoNombre,
    required this.trabajadorId,
    required this.trabajadorNombre,
    required this.estadoResultante,
    required this.condicion,
    required this.trasladoId,
    required this.usuarioId,
    required this.usuarioNombre,
    required this.usuarioCorreo,
    required this.usuarioRol,
    required this.observaciones,
    required this.fecha,
    required this.creadoEn,
  });

  factory Movimiento.fromMap(Map<String, Object?> mapa) => Movimiento(
        id: _entero(mapa['id']),
        herramientaId: _entero(mapa['herramienta_id']),
        herramientaCodigo: mapa['herramienta_codigo'] as String,
        herramientaNombre: mapa['herramienta_nombre'] as String,
        tipo: TipoMovimiento.desdeDb(mapa['tipo'] as String),
        cantidad: _entero(mapa['cantidad'], porDefecto: 1),
        origenTipo: mapa['origen_tipo'] as String,
        origenId: _enteroOpcional(mapa['origen_id']),
        origenNombre: mapa['origen_nombre'] as String,
        destinoTipo: mapa['destino_tipo'] as String,
        destinoId: _enteroOpcional(mapa['destino_id']),
        destinoNombre: mapa['destino_nombre'] as String,
        trabajadorId: _enteroOpcional(mapa['trabajador_id']),
        trabajadorNombre: _textoOpcional(mapa['trabajador_nombre']),
        estadoResultante: mapa['estado_resultante'] as String,
        condicion: _textoOpcional(mapa['condicion']),
        trasladoId: _enteroOpcional(mapa['traslado_id']),
        usuarioId: _entero(mapa['usuario_id']),
        usuarioNombre: mapa['usuario_nombre'] as String,
        usuarioCorreo: mapa['usuario_correo'] as String,
        usuarioRol: Rol.desdeDb(mapa['usuario_rol'] as String),
        observaciones: _textoOpcional(mapa['observaciones']),
        fecha: _fecha(mapa['fecha']),
        creadoEn: _fecha(mapa['creado_en']),
      );

  final int id;
  final int herramientaId;
  final String herramientaCodigo;
  final String herramientaNombre;
  final TipoMovimiento tipo;
  final int cantidad;
  final String origenTipo;
  final int? origenId;
  final String origenNombre;
  final String destinoTipo;
  final int? destinoId;
  final String destinoNombre;
  final int? trabajadorId;
  final String? trabajadorNombre;
  final String estadoResultante;
  final String? condicion;
  final int? trasladoId;
  final int usuarioId;
  final String usuarioNombre;
  final String usuarioCorreo;
  final Rol usuarioRol;
  final String? observaciones;
  final DateTime fecha;
  final DateTime creadoEn;

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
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
        'estado_resultante': estadoResultante,
        'condicion': condicion,
        'traslado_id': trasladoId,
        'usuario_id': usuarioId,
        'usuario_nombre': usuarioNombre,
        'usuario_correo': usuarioCorreo,
        'usuario_rol': usuarioRol.valorDb,
        'observaciones': observaciones,
        'fecha': fecha.toUtc().toIso8601String(),
        'creado_en': creadoEn.toUtc().toIso8601String(),
      };
}

/// Fila de la tabla `traslados`.
class Traslado {
  const Traslado({
    required this.id,
    required this.origenTipo,
    required this.origenId,
    required this.origenNombre,
    required this.destinoTipo,
    required this.destinoId,
    required this.destinoNombre,
    required this.estado,
    required this.responsableEnvia,
    required this.responsableRecibe,
    required this.fechaSolicitud,
    required this.fechaEnvio,
    required this.fechaRecepcion,
    required this.observaciones,
    required this.usuarioSolicitaId,
    required this.usuarioEnviaId,
    required this.usuarioRecibeId,
  });

  factory Traslado.fromMap(Map<String, Object?> mapa) => Traslado(
        id: _entero(mapa['id']),
        origenTipo: UbicacionTipo.desdeDb(mapa['origen_tipo'] as String),
        origenId: _enteroOpcional(mapa['origen_id']),
        origenNombre: mapa['origen_nombre'] as String,
        destinoTipo: UbicacionTipo.desdeDb(mapa['destino_tipo'] as String),
        destinoId: _enteroOpcional(mapa['destino_id']),
        destinoNombre: mapa['destino_nombre'] as String,
        estado: EstadoTraslado.desdeDb(mapa['estado'] as String),
        responsableEnvia: _textoOpcional(mapa['responsable_envia']),
        responsableRecibe: _textoOpcional(mapa['responsable_recibe']),
        fechaSolicitud: _fecha(mapa['fecha_solicitud']),
        fechaEnvio: _fechaOpcional(mapa['fecha_envio']),
        fechaRecepcion: _fechaOpcional(mapa['fecha_recepcion']),
        observaciones: _textoOpcional(mapa['observaciones']),
        usuarioSolicitaId: _entero(mapa['usuario_solicita_id']),
        usuarioEnviaId: _enteroOpcional(mapa['usuario_envia_id']),
        usuarioRecibeId: _enteroOpcional(mapa['usuario_recibe_id']),
      );

  final int id;
  final UbicacionTipo origenTipo;
  final int? origenId;
  final String origenNombre;
  final UbicacionTipo destinoTipo;
  final int? destinoId;
  final String destinoNombre;
  final EstadoTraslado estado;
  final String? responsableEnvia;
  final String? responsableRecibe;
  final DateTime fechaSolicitud;
  final DateTime? fechaEnvio;
  final DateTime? fechaRecepcion;
  final String? observaciones;
  final int usuarioSolicitaId;
  final int? usuarioEnviaId;
  final int? usuarioRecibeId;

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'origen_tipo': origenTipo.valorDb,
        'origen_id': origenId,
        'origen_nombre': origenNombre,
        'destino_tipo': destinoTipo.valorDb,
        'destino_id': destinoId,
        'destino_nombre': destinoNombre,
        'estado': estado.valorDb,
        'responsable_envia': responsableEnvia,
        'responsable_recibe': responsableRecibe,
        'fecha_solicitud': fechaSolicitud.toUtc().toIso8601String(),
        'fecha_envio': fechaEnvio?.toUtc().toIso8601String(),
        'fecha_recepcion': fechaRecepcion?.toUtc().toIso8601String(),
        'observaciones': observaciones,
        'usuario_solicita_id': usuarioSolicitaId,
        'usuario_envia_id': usuarioEnviaId,
        'usuario_recibe_id': usuarioRecibeId,
      };
}

/// Fila de la tabla `detalle_traslado`.
class DetalleTraslado {
  const DetalleTraslado({
    required this.id,
    required this.trasladoId,
    required this.herramientaId,
    required this.cantidad,
    required this.estadoPrevioHerramienta,
    required this.observaciones,
  });

  factory DetalleTraslado.fromMap(Map<String, Object?> mapa) => DetalleTraslado(
        id: _entero(mapa['id']),
        trasladoId: _entero(mapa['traslado_id']),
        herramientaId: _entero(mapa['herramienta_id']),
        cantidad: _entero(mapa['cantidad'], porDefecto: 1),
        estadoPrevioHerramienta: mapa['estado_previo_herramienta'] == null
            ? null
            : EstadoHerramienta.desdeDb(
                mapa['estado_previo_herramienta'] as String,
              ),
        observaciones: _textoOpcional(mapa['observaciones']),
      );

  final int id;
  final int trasladoId;
  final int herramientaId;
  final int cantidad;
  final EstadoHerramienta? estadoPrevioHerramienta;
  final String? observaciones;

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'traslado_id': trasladoId,
        'herramienta_id': herramientaId,
        'cantidad': cantidad,
        'estado_previo_herramienta': estadoPrevioHerramienta?.valorDb,
        'observaciones': observaciones,
      };
}
