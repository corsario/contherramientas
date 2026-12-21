import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/database/app_database.dart';
import '../../data/models/modelos.dart';
import '../../data/repositories/herramientas_repository.dart';
import '../../data/repositories/movimientos_repository.dart';
import '../../data/repositories/traslados_repository.dart';
import '../../domain/permisos.dart';
import '../../state/sesion_controller.dart';
import '../../widgets/comunes.dart';
import 'reportes_service.dart';

class ReportesScreen extends StatefulWidget {
  const ReportesScreen({
    super.key,
    required this.baseDatos,
    required this.controlador,
  });

  final AppDatabase baseDatos;
  final SesionController controlador;

  @override
  State<ReportesScreen> createState() => _ReportesScreenState();
}

class _ReportesScreenState extends State<ReportesScreen> {
  late final HerramientasRepository _herramientasRepo =
      HerramientasRepository(widget.baseDatos);
  late final MovimientosRepository _movimientosRepo =
      MovimientosRepository(widget.baseDatos);
  late final TrasladosRepository _trasladosRepo =
      TrasladosRepository(widget.baseDatos);

  bool _procesando = false;
  String? _mensaje;

  bool get _puede => widget.controlador.puede(Permiso.exportarReportes);

  Future<void> _generar(Future<String> Function() accion, String titulo) async {
    if (_procesando) return;
    setState(() {
      _procesando = true;
      _mensaje = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      final ruta = await accion();
      if (!mounted) return;
      setState(() => _mensaje = '$titulo generado:\n$ruta');
      messenger.showSnackBar(
        SnackBar(content: Text('$titulo generado.')),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _mensaje = 'No se pudo generar $titulo.');
      messenger.showSnackBar(
        SnackBar(content: Text('No se pudo generar $titulo.')),
      );
    } finally {
      if (mounted) setState(() => _procesando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        title: const Text('Reportes'),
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
                        if (!_puede)
                          const Padding(
                            padding: EdgeInsets.only(bottom: 14),
                            child: AvisoInfo(
                              texto:
                                  'Tu rol no permite exportar reportes.',
                            ),
                          ),
                        if (_mensaje != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: AvisoInfo(
                              texto: _mensaje!,
                              icono: Icons.check_circle_outline_rounded,
                            ),
                          ),
                        FilledButton.icon(
                          style: estiloBotonGrande,
                          onPressed: !_puede || _procesando
                              ? null
                              : () => _generar(
                                    () async {
                                      final datos =
                                          await _herramientasRepo.listar();
                                      return ReportesService.generarPdfHerramientas(
                                        datos,
                                      );
                                    },
                                    'Reporte PDF de herramientas',
                                  ),
                          icon: _procesando
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.picture_as_pdf_outlined),
                          label: const Text('PDF de herramientas'),
                        ),
                        const SizedBox(height: 10),
                        FilledButton.icon(
                          style: estiloBotonGrande,
                          onPressed: !_puede || _procesando
                              ? null
                              : () => _generar(
                                    () async {
                                      final traslados =
                                          await _trasladosRepo.listar();
                                      return ReportesService.generarPdfTraslados(
                                        traslados,
                                      );
                                    },
                                    'Reporte PDF de traslados',
                                  ),
                          icon: const Icon(Icons.picture_as_pdf_outlined),
                          label: const Text('PDF de traslados'),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          style: estiloBotonSecundario,
                          onPressed: !_puede || _procesando
                              ? null
                              : () => _generar(
                                    () async {
                                      // Movimientos de todas las herramientas: se obtienen por listado amplio.
                                      final herramientas =
                                          await _herramientasRepo.listar();
                                      final todos = <Movimiento>[];
                                      for (final vista in herramientas) {
                                        final movs =
                                            await _movimientosRepo
                                                .listarPorHerramienta(
                                          vista.herramienta.id,
                                        );
                                        todos.addAll(movs);
                                      }
                                      todos.sort(
                                        (a, b) => b.fecha.compareTo(a.fecha),
                                      );
                                      return ReportesService
                                          .generarExcelMovimientos(todos);
                                    },
                                    'Excel de movimientos',
                                  ),
                          icon: const Icon(Icons.table_chart_outlined),
                          label: const Text('Excel de movimientos'),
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
