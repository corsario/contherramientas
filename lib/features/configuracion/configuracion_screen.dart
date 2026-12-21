import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/database/app_database.dart';
import '../../domain/permisos.dart';
import '../../state/sesion_controller.dart';
import '../../widgets/comunes.dart';
import 'alertas_service.dart';
import 'respaldo_service.dart';

class ConfiguracionScreen extends StatefulWidget {
  const ConfiguracionScreen({
    super.key,
    required this.baseDatos,
    required this.controlador,
  });

  final AppDatabase baseDatos;
  final SesionController controlador;

  @override
  State<ConfiguracionScreen> createState() => _ConfiguracionScreenState();
}

class _ConfiguracionScreenState extends State<ConfiguracionScreen> {
  late final AlertasService _alertas = AlertasService(widget.baseDatos);
  late final RespaldoService _respaldo = RespaldoService(widget.baseDatos);

  int _diasAlerta = 7;
  bool _cargando = true;
  bool _procesando = false;
  List<String> _alertasTexto = <String>[];
  String? _mensaje;

  bool get _puedeConfigurar =>
      widget.controlador.puede(Permiso.exportarReportes) ||
      widget.controlador.puede(Permiso.gestionarTraslados);

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final db = await widget.baseDatos.database;
      final filas = await db.query(
        'configuracion',
        where: "clave = ?",
        whereArgs: <Object?>['dias_alerta_devolucion'],
        limit: 1,
      );
      if (filas.isNotEmpty) {
        _diasAlerta = int.tryParse(filas.first['valor'] as String? ?? '') ?? 7;
      }
      final alertas = await _alertas.calcular(_diasAlerta);
      if (!mounted) return;
      setState(() {
        _alertasTexto = alertas
            .map((alerta) => '${alerta.titulo}: ${alerta.detalle}')
            .toList();
        _cargando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _cargando = false);
    }
  }

  Future<void> _guardarDias() async {
    if (_procesando) return;
    setState(() => _procesando = true);
    final db = await widget.baseDatos.database;
    await db.insert(
      'configuracion',
      <String, Object?>{
        'clave': 'dias_alerta_devolucion',
        'valor': _diasAlerta.toString(),
        'actualizado_en': DateTime.now().toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    if (!mounted) return;
    setState(() {
      _procesando = false;
      _mensaje = 'Configuración guardada.';
    });
    await _cargar();
  }

  Future<void> _exportar() async {
    if (_procesando) return;
    setState(() {
      _procesando = true;
      _mensaje = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      final ruta = await _respaldo.exportar();
      if (!mounted) return;
      setState(() => _mensaje = 'Respaldo creado:\n$ruta');
      messenger.showSnackBar(
        const SnackBar(content: Text('Respaldo creado.')),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _mensaje = 'No se pudo crear el respaldo.');
    } finally {
      if (mounted) setState(() => _procesando = false);
    }
  }

  Future<void> _importar() async {
    if (_procesando) return;
    final resultado = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: <String>['json'],
    );
    if (resultado == null || resultado.files.single.path == null) return;
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('¿Restaurar respaldo?'),
        content: const Text(
          'Se reemplazarán los datos actuales de obras, herramientas, trabajadores, traslados y movimientos.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Restaurar'),
          ),
        ],
      ),
    );
    if (confirmado != true) return;
    setState(() {
      _procesando = true;
      _mensaje = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _respaldo.importar(resultado.files.single.path!);
      if (!mounted) return;
      setState(() => _mensaje = 'Respaldo restaurado.');
      messenger.showSnackBar(
        const SnackBar(content: Text('Respaldo restaurado.')),
      );
      await _cargar();
      await widget.controlador.refrescarResumen();
    } catch (_) {
      if (!mounted) return;
      setState(() => _mensaje = 'No se pudo restaurar el respaldo.');
      messenger.showSnackBar(
        const SnackBar(content: Text('No se pudo restaurar el respaldo.')),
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
        title: const Text('Configuración'),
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
                        if (_mensaje != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: AvisoInfo(texto: _mensaje!),
                          ),
                        if (_cargando)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 48),
                            child: Center(
                              child: CircularProgressIndicator(
                                color: AppColors.orange,
                              ),
                            ),
                          )
                        else ...<Widget>[
                          BloqueFormulario(
                            titulo: 'Alertas',
                            icono: Icons.notifications_outlined,
                            hijos: <Widget>[
                              Text(
                                'Herramientas asignadas por más de $_diasAlerta días, estados críticos, traslados pendientes y herramientas en obras finalizadas.',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.muted,
                                ),
                              ),
                              const SizedBox(height: 10),
                              if (_alertasTexto.isEmpty)
                                const Text(
                                  'Sin alertas activas.',
                                  style: TextStyle(color: AppColors.success),
                                )
                              else
                                for (final alerta in _alertasTexto)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        const Icon(
                                          Icons.warning_amber_rounded,
                                          size: 18,
                                          color: AppColors.danger,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(child: Text(alerta)),
                                      ],
                                    ),
                                  ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          BloqueFormulario(
                            titulo: 'Días para alerta de devolución',
                            icono: Icons.timer_outlined,
                            hijos: <Widget>[
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: Slider(
                                      value: _diasAlerta.toDouble(),
                                      min: 1,
                                      max: 30,
                                      divisions: 29,
                                      label: '$_diasAlerta',
                                      onChanged: _procesando
                                          ? null
                                          : (valor) => setState(
                                                () => _diasAlerta =
                                                    valor.round(),
                                              ),
                                    ),
                                  ),
                                  SizedBox(
                                    width: 44,
                                    child: Text(
                                      '$_diasAlerta',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              FilledButton.icon(
                                style: estiloBotonGrande,
                                onPressed: _procesando ? null : _guardarDias,
                                icon: const Icon(Icons.save_outlined),
                                label: const Text('Guardar'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          BloqueFormulario(
                            titulo: 'Respaldo',
                            icono: Icons.backup_outlined,
                            hijos: <Widget>[
                              FilledButton.icon(
                                style: estiloBotonGrande,
                                onPressed: _procesando ? null : _exportar,
                                icon: const Icon(Icons.upload_file_outlined),
                                label: const Text('Exportar respaldo JSON'),
                              ),
                              const SizedBox(height: 10),
                              OutlinedButton.icon(
                                style: estiloBotonSecundario,
                                onPressed: _procesando ? null : _importar,
                                icon: const Icon(Icons.download_outlined),
                                label: const Text('Importar respaldo JSON'),
                              ),
                            ],
                          ),
                        ],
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
```<|end|><|start|>write_file to=assistant<|channel|>analysis<|message|>{"file":"lib\\features\\configuracion\\configuracion_screen.dart","message":"Created file successfully."}<|message|><|start|>assistant<|channel|>analysis<|message|>Need import `ConflictAlgorithm` from sqflite. In configuracion_screen I used `ConflictAlgorithm.replace` but didn't import sqflite. Add import.<|end|><|start|>assist to=str_replace<|channel|>analysis <|constrain|>xml<|message|><rfl:parameter name="path">
lib/features/configuracion/configuracion_screen.dart