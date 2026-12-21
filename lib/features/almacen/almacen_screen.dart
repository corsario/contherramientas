import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/database/app_database.dart';
import '../../domain/permisos.dart';
import '../../state/sesion_controller.dart';
import '../../widgets/comunes.dart';
import 'devolucion_form_screen.dart';
import 'salida_form_screen.dart';

/// Accesos a las operaciones de almacén.
class AlmacenScreen extends StatelessWidget {
  const AlmacenScreen({
    super.key,
    required this.baseDatos,
    required this.controlador,
  });

  final AppDatabase baseDatos;
  final SesionController controlador;

  Future<void> _abrirSalida(BuildContext context) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => SalidaFormScreen(
          baseDatos: baseDatos,
          controlador: controlador,
        ),
      ),
    );
  }

  Future<void> _abrirDevolucion(BuildContext context) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => DevolucionFormScreen(
          baseDatos: baseDatos,
          controlador: controlador,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final puede = controlador.puede(Permiso.registrarAlmacen);
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        title: const Text('Almacén'),
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final margen = constraints.maxWidth >= 700 ? 32.0 : 18.0;
            return ListView(
              padding: EdgeInsets.fromLTRB(margen, 18, margen, 32),
              children: <Widget>[
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        if (!puede)
                          const Padding(
                            padding: EdgeInsets.only(bottom: 14),
                            child: AvisoInfo(
                              texto:
                                  'Tu rol permite consultar. Solo el administrador y el almacenista pueden registrar salidas y devoluciones.',
                            ),
                          ),
                        FilledButton.icon(
                          style: estiloBotonGrande,
                          onPressed: puede ? () => _abrirSalida(context) : null,
                          icon: const Icon(Icons.logout_rounded),
                          label: const Text('Salida de herramienta'),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          style: estiloBotonSecundario,
                          onPressed:
                              puede ? () => _abrirDevolucion(context) : null,
                          icon: const Icon(Icons.assignment_return_rounded),
                          label: const Text('Devolución de herramienta'),
                        ),
                        const SizedBox(height: 16),
                        const AvisoInfo(
                          texto:
                              'Los ingresos de herramientas nuevas se registran desde el módulo Herramientas. Toda salida y devolución genera un movimiento en el kardex.',
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
