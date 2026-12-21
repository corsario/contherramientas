import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/database/app_database.dart';
import '../../data/models/enums.dart';
import '../../data/models/vistas.dart';
import '../../data/repositories/almacen_repository.dart';
import '../../data/repositories/datos_exception.dart';
import '../../data/repositories/herramientas_repository.dart';
import '../../domain/permisos.dart';
import '../../state/sesion_controller.dart';
import '../../widgets/comunes.dart';

class DevolucionFormScreen extends StatefulWidget {
  const DevolucionFormScreen({
    super.key,
    required this.baseDatos,
    required this.controlador,
  });

  final AppDatabase baseDatos;
  final SesionController controlador;

  @override
  State<DevolucionFormScreen> createState() => _DevolucionFormScreenState();
}

class _DevolucionFormScreenState extends State<DevolucionFormScreen> {
  late final AlmacenRepository _repo = AlmacenRepository(widget.baseDatos);
  late final HerramientasRepository _herramientasRepo =
      HerramientasRepository(widget.baseDatos);

  List<HerramientaVista> _herramientas = <HerramientaVista>[];
  bool _cargando = true;
  bool _guardando = false;
  String? _errorGeneral;

  int? _herramientaId;
  EstadoHerramienta _estadoLlegada = EstadoHerramienta.disponible;
  final TextEditingController _observaciones = TextEditingController();

  bool get _puede => widget.controlador.puede(Permiso.registrarAlmacen);

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    _observaciones.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    try {
      final herramientas = await _herramientasRepo.listar(
        estado: EstadoHerramienta.asignada,
      );
      if (!mounted) return;
      setState(() {
        _herramientas = herramientas;
        _cargando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _cargando = false;
        _errorGeneral = 'No se pudieron cargar las herramientas.';
      });
    }
  }

  Future<void> _guardar() async {
    if (_guardando) return;
    if (_herramientaId == null) {
      setState(() => _errorGeneral = 'Selecciona la herramienta a devolver.');
      return;
    }
    final usuario = widget.controlador.usuario;
    if (usuario == null) return;
    setState(() {
      _guardando = true;
      _errorGeneral = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await _repo.devolucion(
        herramientaId: _herramientaId!,
        estadoLlegada: _estadoLlegada,
        usuario: usuario,
        observaciones: _observaciones.text,
      );
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('Devolución registrada.')),
      );
      navigator.pop(true);
    } on DatosException catch (e) {
      if (!mounted) return;
      setState(() {
        _guardando = false;
        _errorGeneral = e.mensaje;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _guardando = false;
        _errorGeneral = 'No se pudo registrar la devolución.';
      });
    }
  }

  HerramientaVista? get _seleccionada {
    for (final vista in _herramientas) {
      if (vista.herramienta.id == _herramientaId) return vista;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    if (!_puede) {
      return Scaffold(
        backgroundColor: AppColors.surface,
        appBar: AppBar(
          backgroundColor: AppColors.navy,
          foregroundColor: Colors.white,
          title: const Text('Devolución'),
        ),
        body: const Padding(
          padding: EdgeInsets.all(18),
          child: MensajeVacio(
            icono: Icons.lock_outline_rounded,
            titulo: 'Solo lectura',
            mensaje: 'Tu rol no permite registrar devoluciones.',
          ),
        ),
      );
    }
    if (_cargando) {
      return Scaffold(
        backgroundColor: AppColors.surface,
        appBar: AppBar(
          backgroundColor: AppColors.navy,
          foregroundColor: Colors.white,
          title: const Text('Devolución de herramienta'),
        ),
        body: const Center(
          child: CircularProgressIndicator(color: AppColors.orange),
        ),
      );
    }
    final seleccionada = _seleccionada;
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        title: const Text('Devolución de herramienta'),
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
                        if (_errorGeneral != null)
                          ErrorEnLinea(_errorGeneral!),
                        BloqueFormulario(
                          titulo: 'Datos de la devolución',
                          icono: Icons.assignment_return_rounded,
                          hijos: <Widget>[
                            DropdownButtonFormField<int>(
                              initialValue: _herramientaId,
                              isExpanded: true,
                              decoration: campoDecoracion(
                                etiqueta: 'Herramienta asignada',
                                icono: Icons.handyman_outlined,
                              ),
                              items: <DropdownMenuItem<int>>[
                                for (final vista in _herramientas)
                                  DropdownMenuItem<int>(
                                    value: vista.herramienta.id,
                                    child: Text(
                                      '${vista.herramienta.codigo} · ${vista.herramienta.nombre}',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                              ],
                              onChanged: _guardando
                                  ? null
                                  : (valor) =>
                                      setState(() => _herramientaId = valor),
                            ),
                            if (seleccionada != null) ...<Widget>[
                              const SizedBox(height: 10),
                              Text(
                                'Responsable: ${seleccionada.trabajadorNombre ?? 'Sin responsable'} · ${seleccionada.ubicacionNombre}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.muted,
                                ),
                              ),
                            ],
                            const SizedBox(height: 14),
                            DropdownButtonFormField<EstadoHerramienta>(
                              initialValue: _estadoLlegada,
                              isExpanded: true,
                              decoration: campoDecoracion(
                                etiqueta: 'Estado al recibir',
                                icono: Icons.flag_outlined,
                              ),
                              items: <DropdownMenuItem<EstadoHerramienta>>[
                                for (final estado in <EstadoHerramienta>[
                                  EstadoHerramienta.disponible,
                                  EstadoHerramienta.danada,
                                  EstadoHerramienta.enMantenimiento,
                                ])
                                  DropdownMenuItem<EstadoHerramienta>(
                                    value: estado,
                                    child: Text(estado.etiqueta),
                                  ),
                              ],
                              onChanged: _guardando
                                  ? null
                                  : (valor) {
                                      if (valor != null) {
                                        setState(() => _estadoLlegada = valor);
                                      }
                                    },
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _observaciones,
                              enabled: !_guardando,
                              minLines: 2,
                              maxLines: 4,
                              decoration: campoDecoracion(
                                etiqueta: 'Observaciones (opcional)',
                                icono: Icons.notes_rounded,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        FilledButton.icon(
                          style: estiloBotonGrande,
                          onPressed: _guardando ? null : _guardar,
                          icon: _guardando
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.save_outlined),
                          label: Text(
                            _guardando ? 'Guardando…' : 'Registrar devolución',
                          ),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton(
                          style: estiloBotonSecundario,
                          onPressed: _guardando
                              ? null
                              : () => Navigator.of(context).pop(false),
                          child: const Text('Cancelar'),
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
