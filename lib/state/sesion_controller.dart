import 'package:flutter/foundation.dart';

import '../data/models/modelos.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/resumen_repository.dart';
import '../domain/permisos.dart';

/// Estado de la sesion y de los permisos del usuario conectado.
class SesionController extends ChangeNotifier {
  SesionController({
    required AuthRepository auth,
    required ResumenRepository resumen,
  })  : _auth = auth,
        _resumen = resumen;

  final AuthRepository _auth;
  final ResumenRepository _resumen;

  Usuario? _usuario;
  bool _cargando = true;
  bool _procesando = false;
  String? _error;
  Map<String, int> _resumenBase = const <String, int>{};
  bool _requiereConfiguracionInicial = false;

  Usuario? get usuario => _usuario;
  bool get cargando => _cargando;
  bool get procesando => _procesando;
  String? get error => _error;
  Map<String, int> get resumenBase => _resumenBase;
  bool get autenticado => _usuario != null;

  /// No hay cuentas registradas: hay que crear el primer administrador.
  bool get requiereConfiguracionInicial => _requiereConfiguracionInicial;

  bool puede(Permiso permiso) => _usuario?.rol.puede(permiso) ?? false;

  Future<void> recuperarSesion() async {
    _cargando = true;
    _error = null;
    notifyListeners();
    try {
      final usuario = await _auth.recuperarSesion();
      _usuario = usuario;
      if (usuario != null) {
        _requiereConfiguracionInicial = false;
        await _cargarResumen();
      } else {
        _requiereConfiguracionInicial = !await _auth.hayUsuarios();
      }
    } catch (_) {
      _usuario = null;
    } finally {
      _cargando = false;
      notifyListeners();
    }
  }

  Future<bool> iniciarSesion(String correo, String contrasena) async {
    if (_procesando) return false;
    _procesando = true;
    _error = null;
    notifyListeners();
    try {
      _usuario = await _auth.iniciarSesion(
        correo: correo,
        contrasena: contrasena,
      );
      await _cargarResumen();
      return true;
    } on AuthException catch (e) {
      _error = e.mensaje;
      return false;
    } catch (_) {
      _error = 'No se pudo iniciar sesión. Revisa los datos e intenta de nuevo.';
      return false;
    } finally {
      _procesando = false;
      notifyListeners();
    }
  }

  /// Crea el primer administrador y deja la sesion iniciada.
  Future<bool> crearAdministradorInicial({
    required String nombre,
    required String correo,
    required String contrasena,
  }) async {
    if (_procesando) return false;
    _procesando = true;
    _error = null;
    notifyListeners();
    try {
      final creado = await _auth.crearAdministradorInicial(
        nombre: nombre,
        correo: correo,
        contrasena: contrasena,
      );
      _requiereConfiguracionInicial = false;
      _usuario = await _auth.iniciarSesion(
        correo: creado.correo,
        contrasena: contrasena,
      );
      await _cargarResumen();
      return true;
    } on AuthException catch (e) {
      _error = e.mensaje;
      return false;
    } catch (_) {
      _error = 'No se pudo crear la cuenta. Intenta de nuevo.';
      return false;
    } finally {
      _procesando = false;
      notifyListeners();
    }
  }

  Future<void> cerrarSesion() async {
    try {
      await _auth.cerrarSesion();
    } catch (_) {
      // Si falla el borrado de la sesion local, igual cerramos en memoria.
    }
    _usuario = null;
    _resumenBase = const <String, int>{};
    _error = null;
    notifyListeners();
  }

  /// Vuelve a contar los registros para refrescar la pantalla de inicio.
  Future<void> refrescarResumen() async {
    if (_usuario == null) return;
    await _cargarResumen();
    notifyListeners();
  }

  void limpiarError() {
    if (_error == null) return;
    _error = null;
    notifyListeners();
  }

  Future<void> _cargarResumen() async {
    try {
      _resumenBase = await _resumen.contarRegistros();
    } catch (_) {
      _resumenBase = const <String, int>{};
    }
  }
}
