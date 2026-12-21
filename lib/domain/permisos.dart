import '../data/models/enums.dart';

/// Acciones que el sistema puede autorizar segun el rol.
enum Permiso {
  verDatos,
  exportarReportes,
  registrarAlmacen,
  gestionarTraslados,
  gestionarObras,
  gestionarHerramientas,
  gestionarTrabajadores,
  gestionarUsuarios,
  configurarSistema,
}

extension PermisoEtiqueta on Permiso {
  String get etiqueta {
    switch (this) {
      case Permiso.verDatos:
        return 'Ver información';
      case Permiso.exportarReportes:
        return 'Exportar reportes';
      case Permiso.registrarAlmacen:
        return 'Ingresos, salidas y devoluciones';
      case Permiso.gestionarTraslados:
        return 'Gestionar traslados';
      case Permiso.gestionarObras:
        return 'Gestionar obras';
      case Permiso.gestionarHerramientas:
        return 'Gestionar herramientas';
      case Permiso.gestionarTrabajadores:
        return 'Gestionar trabajadores';
      case Permiso.gestionarUsuarios:
        return 'Gestionar usuarios';
      case Permiso.configurarSistema:
        return 'Configurar el sistema';
    }
  }
}

const Map<Rol, Set<Permiso>> _permisosPorRol = <Rol, Set<Permiso>>{
  Rol.administrador: <Permiso>{
    Permiso.verDatos,
    Permiso.exportarReportes,
    Permiso.registrarAlmacen,
    Permiso.gestionarTraslados,
    Permiso.gestionarObras,
    Permiso.gestionarHerramientas,
    Permiso.gestionarTrabajadores,
    Permiso.gestionarUsuarios,
    Permiso.configurarSistema,
  },
  Rol.almacenista: <Permiso>{
    Permiso.verDatos,
    Permiso.exportarReportes,
    Permiso.registrarAlmacen,
    Permiso.gestionarTraslados,
  },
  Rol.consulta: <Permiso>{
    Permiso.verDatos,
    Permiso.exportarReportes,
  },
};

extension PermisosRol on Rol {
  String get descripcion {
    switch (this) {
      case Rol.administrador:
        return 'Control total de la aplicación y de los usuarios.';
      case Rol.almacenista:
        return 'Ingresos, salidas, devoluciones y traslados entre almacenes.';
      case Rol.consulta:
        return 'Solo lectura. Puede consultar información y exportar reportes.';
    }
  }

  Set<Permiso> get permisos => _permisosPorRol[this]!;

  bool puede(Permiso permiso) => permisos.contains(permiso);
}
