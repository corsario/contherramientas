import 'package:flutter_test/flutter_test.dart';
import 'package:obras_control/data/models/enums.dart';
import 'package:obras_control/domain/permisos.dart';

void main() {
  group('Permisos por rol', () {
    test('el administrador tiene control total', () {
      for (final permiso in Permiso.values) {
        expect(
          Rol.administrador.puede(permiso),
          isTrue,
          reason: 'El administrador debe tener ${permiso.name}',
        );
      }
    });

    test('el almacenista opera almacen y traslados, sin administrar', () {
      expect(Rol.almacenista.puede(Permiso.verDatos), isTrue);
      expect(Rol.almacenista.puede(Permiso.exportarReportes), isTrue);
      expect(Rol.almacenista.puede(Permiso.registrarAlmacen), isTrue);
      expect(Rol.almacenista.puede(Permiso.gestionarTraslados), isTrue);

      expect(Rol.almacenista.puede(Permiso.gestionarObras), isFalse);
      expect(Rol.almacenista.puede(Permiso.gestionarHerramientas), isFalse);
      expect(Rol.almacenista.puede(Permiso.gestionarTrabajadores), isFalse);
      expect(Rol.almacenista.puede(Permiso.gestionarUsuarios), isFalse);
      expect(Rol.almacenista.puede(Permiso.configurarSistema), isFalse);
    });

    test('consulta es solo lectura', () {
      expect(Rol.consulta.puede(Permiso.verDatos), isTrue);
      expect(Rol.consulta.puede(Permiso.exportarReportes), isTrue);

      const prohibidos = <Permiso>[
        Permiso.registrarAlmacen,
        Permiso.gestionarTraslados,
        Permiso.gestionarObras,
        Permiso.gestionarHerramientas,
        Permiso.gestionarTrabajadores,
        Permiso.gestionarUsuarios,
        Permiso.configurarSistema,
      ];
      for (final permiso in prohibidos) {
        expect(
          Rol.consulta.puede(permiso),
          isFalse,
          reason: 'Consulta no debe tener ${permiso.name}',
        );
      }
    });
  });
}
