import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/database/app_database.dart';
import '../../data/models/enums.dart';
import '../../data/models/modelos.dart';
import '../../data/models/vistas.dart';
import '../../data/repositories/datos_exception.dart';
import '../../data/repositories/herramientas_repository.dart';
import '../../data/repositories/obras_repository.dart';
import '../../data/repositories/traslados_repository.dart';
import '../../domain/permisos.dart';
import '../../state/sesion_controller.dart';
import '../../widgets/comunes.dart';

class TrasladoFormScreen extends StatefulWidget {
  const TrasladoFormScreen({
    super.key,
    required this.baseDatos,
    required this.controlador,
  });

  final AppDatabase baseDatos;
  final SesionController controlador;

  @override
  State<TrasladoFormScreen> createState() => _TrasladoFormScreenState();
}

class _TrasladoFormScreenState extends State<TrasladoFormScreen> {
  late final TrasladosRepository _repo = TrasladosRepository(widget.baseDatos);
  late final ObrasRepository _obrasRepo = ObrasRepository(widget.baseDatos);
  late final HerramientasRepository _herramientasRepo =
      HerramientasRepository(widget.baseDatos);

  List<Obra> _obras = <Obra>[];
  List<HerramientaVista> _herramientas = <HerramientaVista>[];
  bool _cargando = true;
  bool _guardando = false;
  String? _errorGeneral;

  String _origenValor = 'almacen';
  String _destinoValor = '';
  final Set<int> _seleccionadas = <int>{};
  final TextEditingController _observaciones = TextEditingController();
  final TextEditingController _responsableEnvia = TextEditingController();

  bool get _puede => widget.controlador.puede(Permiso.gestionarTraslados);

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    _observaciones.dispose();
    _responsableEnvia.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    try {
      final obras = await _obrasRepo.listar(estado: EstadoObra.activa, activa: true);
      final herramientas = await _herramientasRepo.listar(
        estado: EstadoHerramienta.disponible,
      );
      if (!mounted) return;
      setState(() {
        _obras = obras;
        _herramientas = herramientas;
        _cargando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _cargando = false;
        _errorGeneral = 'No se pudieron cargar los datos.';
      });
    }
  }

  UbicacionTipo _tipoDe(String valor) {
    if (valor == 'almacen') return UbicacionTipo.almacenCentral;
    return UbicacionTipo.obra;
  }

  int? _idDe(String valor) {
    if (valor == 'almacen' || valor.isEmpty) return null;
    return int.tryParse(valor.substring(5));
  }

  String _nombreUbicacion(String valor) {
    if (valor == 'almacen') return 'Almacén central';
    final id = _idDe(valor);
    for (final obra in _obras) {
      if (obra.id == id) return 'Obra: ${obra.nombre}';
    }
    return 'Obra';
  }

  Future<void> _guardar() async {
    if (_guardando) return;
    if (_destinoValor.isEmpty) {
      setState(() => _errorGeneral = 'Selecciona el destino.');
      return;
    }
    if (_seleccionadas.isEmpty) {
      setState(() => _errorGeneral = 'Selecciona al menos una herramienta.');
      return;
    }
    if (_origenValor == _destinoValor) {
      setState(() => _errorGeneral = 'El origen y el destino no pueden ser iguales.');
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
      await _repo.crearSolicitud(
        origenTipo: _tipoDe(_origenValor),
        origenId: _idDe(_origenValor),
        origenNombre: _nombreUbicacion(_origenValor),
        destinoTipo: _tipoDe(_destinoValor),
        destinoId: _idDe(_destinoValor),
        destinoNombre: _nombreUbicacion(_destinoValor),
        herramientaIds: _seleccionadas.toList(),
        usuario: usuario,
        observaciones: _observaciones.text,
        responsableEnvia: _responsableEnvia.text,
      );
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('Solicitud de traslado creada.')),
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
        _errorGeneral = 'No se pudo crear el traslado.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_puede) {
      return Scaffold(
        backgroundColor: AppColors.surface,
        appBar: AppBar(
          backgroundColor: AppColors.navy,
          foregroundColor: Colors.white,
          title: const Text('Traslado'),
        ),
        body: const Padding(
          padding: EdgeInsets.all(18),
          child: MensajeVacio(
            icono: Icons.lock_outline_rounded,
            titulo: 'Solo lectura',
            mensaje: 'Tu rol no permite gestionar traslados.',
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
          title: const Text('Nueva solicitud de traslado'),
        ),
        body: const Center(
          child: CircularProgressIndicator(color: AppColors.orange),
        ),
      );
    }
    final itemsOrigen = <DropdownMenuItem<String>>[
      const DropdownMenuItem<String>(value: 'almacen', child: Text('Almacén central')),
      for (final obra in _obras)
        DropdownMenuItem<String>(
          value: 'obra:${obra.id}',
          child: Text('Obra: ${obra.nombre}', overflow: TextOverflow.ellipsis),
        ),
    ];
    final itemsDestino = <DropdownMenuItem<String>>[
      const DropdownMenuItem<String>(value: 'almacen', child: Text('Almacén central')),
      for (final obra in _obras)
        DropdownMenuItem<String>(
          value: 'obra:${obra.id}',
          child: Text('Obra: ${obra.nombre}', overflow: TextOverflow.ellipsis),
        ),
    ];
    if (!itemsOrigen.any((i) => i.value == _origenValor)) _origenValor = 'almacen';
    if (!itemsDestino.any((i) => i.value == _destinoValor) && _destinoValor.isNotEmpty) {
      _destinoValor = '';
    }
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        title: const Text('Nueva solicitud de traslado'),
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
                        if (_errorGeneral != null) ErrorEnLinea(_errorGeneral!),
                        BloqueFormulario(
                          titulo: 'Origen y destino',
                          icono: Icons.place_outlined,
                          hijos: <Widget>[
                            DropdownButtonFormField<String>(
                              initialValue: _origenValor,
                              isExpanded: true,
                              decoration: campoDecoracion(
                                etiqueta: 'Origen',
                                icono: Icons.output_rounded,
                              ),
                              items: itemsOrigen,
                              onChanged: _guardando
                                  ? null
                                  : (valor) {
                                      if (valor != null) {
                                        setState(() => _origenValor = valor);
                                      }
                                    },
                            ),
                            const SizedBox(height: 14),
                            DropdownButtonFormField<String>(
                              initialValue: _destinoValor.isEmpty ? null : _destinoValor,
                              isExpanded: true,
                              decoration: campoDecoracion(
                                etiqueta: 'Destino',
                                icono: Icons.input_rounded,
                              ),
                              items: itemsDestino,
                              onChanged: _guardando
                                  ? null
                                  : (valor) {
                                      if (valor != null) {
                                        setState(() => _destinoValor = valor);
                                      }
                                    },
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _responsableEnvia,
                              enabled: !_guardando,
                              decoration: campoDecoracion(
                                etiqueta: 'Responsable envía (opcional)',
                                icono: Icons.person_outline_rounded,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        BloqueFormulario(
                          titulo: 'Herramientas disponibles',
                          icono: Icons.handyman_outlined,
                          hijos: <Widget>[
                            if (_herramientas.isEmpty)
                              const Text(
                                'No hay herramientas disponibles para trasladar.',
                                style: TextStyle(color: AppColors.muted),
                              )
                            else
                              for (final vista in _herramientas)
                                CheckboxListTile(
                                  value: _seleccionadas.contains(vista.herramienta.id),
                                  title: Text(
                                    '${vista.herramienta.codigo} · ${vista.herramienta.nombre}',
                                  ),
                                  subtitle: Text(vista.ubicacionNombre),
                                  onChanged: _guardando
                                      ? null
                                      : (valor) {
                                          setState(() {
                                            if (valor == true) {
                                              _seleccionadas.add(vista.herramienta.id);
                                            } else {
                                              _seleccionadas.remove(vista.herramienta.id);
                                            }
                                          });
                                        },
                                ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        BloqueFormulario(
                          titulo: 'Observaciones',
                          icono: Icons.notes_rounded,
                          hijos: <Widget>[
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
                            _guardando ? 'Guardando…' : 'Crear solicitud',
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
