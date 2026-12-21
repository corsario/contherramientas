/// Error de datos o de permisos con un mensaje listo para mostrar al usuario.
class DatosException implements Exception {
  const DatosException(this.mensaje);

  final String mensaje;

  @override
  String toString() => mensaje;
}
