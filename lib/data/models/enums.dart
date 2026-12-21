/// Roles disponibles en la aplicacion.
enum Rol {
  administrador('administrador', 'Administrador'),
  almacenista('almacenista', 'Almacenista'),
  consulta('consulta', 'Consulta');

  const Rol(this.valorDb, this.etiqueta);

  final String valorDb;
  final String etiqueta;

  static Rol desdeDb(String valor) => values.firstWhere(
        (rol) => rol.valorDb == valor,
        orElse: () => throw ArgumentError.value(valor, 'rol', 'Rol no valido'),
      );
}

enum EstadoObra {
  activa('activa', 'Activa'),
  pausada('pausada', 'Pausada'),
  finalizada('finalizada', 'Finalizada');

  const EstadoObra(this.valorDb, this.etiqueta);

  final String valorDb;
  final String etiqueta;

  static EstadoObra desdeDb(String valor) => values.firstWhere(
        (estado) => estado.valorDb == valor,
        orElse: () =>
            throw ArgumentError.value(valor, 'estado', 'Estado de obra no valido'),
      );
}

enum CategoriaHerramienta {
  manual('manual', 'Manual'),
  electrica('electrica', 'Eléctrica'),
  medicion('medicion', 'Medición'),
  andamios('andamios', 'Andamios'),
  maquinaria('maquinaria', 'Maquinaria'),
  otra('otra', 'Otra');

  const CategoriaHerramienta(this.valorDb, this.etiqueta);

  final String valorDb;
  final String etiqueta;

  static CategoriaHerramienta desdeDb(String valor) => values.firstWhere(
        (categoria) => categoria.valorDb == valor,
        orElse: () => throw ArgumentError.value(
          valor,
          'categoria',
          'Categoria no valida',
        ),
      );
}

enum EstadoHerramienta {
  disponible('disponible', 'Disponible'),
  asignada('asignada', 'Asignada'),
  enTraslado('en_traslado', 'En traslado'),
  enMantenimiento('en_mantenimiento', 'En mantenimiento'),
  danada('danada', 'Dañada'),
  perdida('perdida', 'Perdida'),
  baja('baja', 'Dada de baja');

  const EstadoHerramienta(this.valorDb, this.etiqueta);

  final String valorDb;
  final String etiqueta;

  static EstadoHerramienta desdeDb(String valor) => values.firstWhere(
        (estado) => estado.valorDb == valor,
        orElse: () => throw ArgumentError.value(
          valor,
          'estado',
          'Estado de herramienta no valido',
        ),
      );
}

enum UbicacionTipo {
  almacenCentral('almacen_central', 'Almacén central'),
  obra('obra', 'Obra');

  const UbicacionTipo(this.valorDb, this.etiqueta);

  final String valorDb;
  final String etiqueta;

  static UbicacionTipo desdeDb(String valor) => values.firstWhere(
        (tipo) => tipo.valorDb == valor,
        orElse: () => throw ArgumentError.value(
          valor,
          'ubicacion',
          'Tipo de ubicacion no valido',
        ),
      );
}

enum EstadoTraslado {
  solicitud('solicitud', 'Solicitud'),
  enTransito('en_transito', 'En tránsito'),
  recibido('recibido', 'Recibido'),
  cancelado('cancelado', 'Cancelado');

  const EstadoTraslado(this.valorDb, this.etiqueta);

  final String valorDb;
  final String etiqueta;

  static EstadoTraslado desdeDb(String valor) => values.firstWhere(
        (estado) => estado.valorDb == valor,
        orElse: () => throw ArgumentError.value(
          valor,
          'estado',
          'Estado de traslado no valido',
        ),
      );
}

enum TipoMovimiento {
  ingreso('ingreso', 'Ingreso'),
  salida('salida', 'Salida'),
  devolucion('devolucion', 'Devolución'),
  trasladoSolicitado('traslado_solicitado', 'Traslado solicitado'),
  trasladoEnviado('traslado_enviado', 'Traslado enviado'),
  trasladoRecibido('traslado_recibido', 'Traslado recibido'),
  trasladoCancelado('traslado_cancelado', 'Traslado cancelado'),
  ajuste('ajuste', 'Ajuste');

  const TipoMovimiento(this.valorDb, this.etiqueta);

  final String valorDb;
  final String etiqueta;

  static TipoMovimiento desdeDb(String valor) => values.firstWhere(
        (tipo) => tipo.valorDb == valor,
        orElse: () => throw ArgumentError.value(
          valor,
          'tipo',
          'Tipo de movimiento no valido',
        ),
      );
}
