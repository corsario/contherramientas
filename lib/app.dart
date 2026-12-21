import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/theme.dart';
import 'data/database/app_database.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/resumen_repository.dart';
import 'features/auth/configuracion_inicial_screen.dart';
import 'features/auth/login_screen.dart';
import 'features/inicio/inicio_screen.dart';
import 'state/sesion_controller.dart';

/// Raiz de la aplicacion. Decide entre carga, login e inicio segun la sesion.
class ObrasControlApp extends StatefulWidget {
  const ObrasControlApp({
    super.key,
    this.controladorSesion,
    this.autoRecuperarSesion = true,
  });

  /// Permite inyectar un controlador en las pruebas.
  final SesionController? controladorSesion;
  final bool autoRecuperarSesion;

  @override
  State<ObrasControlApp> createState() => _ObrasControlAppState();
}

class _ObrasControlAppState extends State<ObrasControlApp> {
  late final SesionController _controlador;
  late final bool _controladorPropio;

  @override
  void initState() {
    super.initState();
    _controladorPropio = widget.controladorSesion == null;
    _controlador = widget.controladorSesion ??
        SesionController(
          auth: AuthRepository(AppDatabase.instance),
          resumen: ResumenRepository(AppDatabase.instance),
        );
    if (widget.autoRecuperarSesion) {
      _controlador.recuperarSesion();
    }
  }

  @override
  void dispose() {
    if (_controladorPropio) {
      _controlador.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Obras Control',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      locale: const Locale('es'),
      supportedLocales: const <Locale>[Locale('es')],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: AnimatedBuilder(
        animation: _controlador,
        builder: (context, _) {
          if (_controlador.cargando) {
            return const _PantallaCarga();
          }
          final usuario = _controlador.usuario;
          if (usuario == null) {
            if (_controlador.requiereConfiguracionInicial) {
              return ConfiguracionInicialScreen(controlador: _controlador);
            }
            return LoginScreen(controlador: _controlador);
          }
          return InicioScreen(
            key: ValueKey<int>(usuario.id),
            controlador: _controlador,
          );
        },
      ),
    );
  }
}

class _PantallaCarga extends StatelessWidget {
  const _PantallaCarga();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.navy,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: AppColors.orange,
                borderRadius: BorderRadius.circular(22),
              ),
              child: const Icon(
                Icons.handyman_rounded,
                color: AppColors.navy,
                size: 42,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Obras Control',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Preparando la base local…',
              style: TextStyle(color: Color(0xFFB9C7D1), fontSize: 14),
            ),
            const SizedBox(height: 26),
            const SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(
                strokeWidth: 2.6,
                color: AppColors.orange,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
