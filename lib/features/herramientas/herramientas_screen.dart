import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/database/app_database.dart';
import '../../data/models/enums.dart';
import '../../data/models/modelos.dart';
import '../../data/models/vistas.dart';
import '../../data/repositories/datos_exception.dart';
import '../../data/repositories/herramientas_repository.dart';
import '../../data/repositories/obras_repository.dart';
import '../../data/repositories/trabajadores_repository.dart';
import '../../domain/permisos.dart';
import '../../state/sesion_controller.dart';
import '../../widgets/comunes.dart';
import 'herramienta_detalle_screen.dart';
import 'herramienta_form_screen.dart';
import 'widgets/herramienta_card.dart';

class _FiltrosHerramientas {
  const _FiltrosHerramientas({
    this.ubicacionTipo,
    this.ubicacionId,
    this.categoria,
    this.estado,
    this.trabajadorId,
  });

  final UbicacionTipo? ubicacionTipo;
  final int? ubicacionId;
  final CategoriaHerramienta? categoria;
  final EstadoHerramienta? estado;
  final int? trabajadorId;

  int get cantidad {
    var total = 0;
    if (ubicacionTipo != null) total++;
    if (categoria != null) total++;
    if (estado != null) total++;
    if (trabajadorId != null) total++;
    return total;
  }
}

/// Lista de herramientas con buscador y filtros por obra, categoría,
/// estado y trabajador.
class HerramientasScreen extends StatefulWidget {
  const HerramientasScreen({
    super.key,
    required this.baseDatos,
    required this.controlador,
  });

  final AppDatabase baseDatos;
  final SesionController controlador;

  @override
  State<HerramientasScreen> createState() => _HerramientasScreenState();
}

class _HerramientasScreenState extends State<HerramientasScreen> {
  late final HerramientasRepository _repo =
      HerramientasRepository(widget.baseDatos);
  late final ObrasRepository _obrasRepo = ObrasRepository(widget.baseDatos);
  late final TrabajadoresRepository _trabajadoresRepo =
      TrabajadoresRepository(widget.baseDatos);
  final TextEditingController _buscar = TextEditingController();
  List<HerramientaVista> _herramientas = <HerramientaVista>[];
  List<Obra> _obras = <Obra>[];
  List<TrabajadorVista> _trabajadores = <TrabajadorVista>[];
  _FiltrosHerramientas _filtros = const _FiltrosHerramientas();
  bool _cargando = true;
  bool _actualizando = false;
  String? _error;
  int _solicitud = 0;

  bool get _puedeGestionar =>
      widget.controlador.puede(Permiso.gestionarHerramientas);

  @override
  void initState() {
    super.initState();
    _cargarCatalogos();
    _cargar(inicial: true);
  }

  @override
  void dispose() {
    _buscar.dispose();
    super.dispose();
  }

  Future<void> _cargarCatalogos() async {
    try {
      final obras = await _obrasRepo.listar();
      final trabajadores = await _trabajadoresRepo.listar();
      if (!mounted) return;
      setState(() {
        _obras = obras;
        _trabajadores = trabajadores;
      });
    } catch (_) {
      // Los filtros quedan disponibles solo con lo que se haya podido cargar.
    }
  }

  Future<void> _cargar({bool inicial = false}) async {
    final solicitud = ++_solicitud;
    if (inicial) {
      _cargando = true;
      _error = null;
    } else {
      setState(() {
        _actualizando = true;
        _error = null;
      });
    }
    try {
      final datos = await _repo.listar(
        busqueda: _buscar.text,
        ubicacionTipo: _filtros.ubicacionTipo,
        ubicacionId: _filtros.ubicacionId,
        categoria: _filtros.categoria,
        estado: _filtros.estado,
        trabajadorId: _filtros.trabajadorId,
      );
      if (!mounted || solicitud != _solicitud) return;
      setState(() {
        _herramientas = datos;
        _cargando = false;
        _actualizando = false;
        _error = null;
      });
    } on DatosException catch (e) {
      if (!mounted || solicitud != _solicitud) return;
      setState(() {
        _cargando = false;
        _actualizando = false;
        _error = e.mensaje;
      });
    } catch (_) {
      if (!mounted || solicitud != _solicitud) return;
      setState(() {
        _cargando = false;
        _actualizando = false;
        _error = 'No se pudieron cargar las herramientas.';
      });
    }
  }

  Future<void> _abrirFormulario({Herramienta? herramienta}) async {
    final guardado = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => HerramientaFormScreen(
          baseDatos: widget.baseDatos,
          controlador: widget.controlador,
          herramienta: herramienta,
        ),
      ),
    );
    if (!mounted) return;
    if (guardado == true) await _cargar();
  }

  Future<void> _abrirDetalle(HerramientaVista vista) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => HerramientaDetalleScreen(
          baseDatos: widget.baseDatos,
          controlador: widget.controlador,
          herramientaId: vista.herramienta.id,
        ),
      ),
    );
    if (!mounted) return;
    await _cargar();
  }

  Future<void> _abrirFiltros() async {
    final nuevos = await showModalBottomSheet<_FiltrosHerramientas>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (_) => _FiltrosSheet(
        obras: _obras,
        trabajadores: _trabajadores,
        inicial: _filtros,
      ),
    );
    if (!mounted || nuevos == null) return;
    setState(() => _filtros = nuevos);
    await _cargar();
  }

  String _nombreObra(int? id) {
    if (id == null) return 'Obra';
    for (final obra in _obras) {
      if (obra.id == id) return obra.nombre;
    }
    return 'Obra #$id';
  }

  String _nombreTrabajador(int id) {
    for (final vista in _trabajadores) {
      if (vista.trabajador.id == id) return vista.trabajador.nombre;
    }
    return 'Trabajador #$id';
  }

  Widget _chipsFiltros() {
    final chips = <Widget>[];
    final filtros = _filtros;
    if (filtros.ubicacionTipo != null) {
      final texto = filtros.ubicacionTipo == UbicacionTipo.almacenCentral
          ? 'Almacén central'
          : 'Obra: ${_nombreObra(filtros.ubicacionId)}';
      chips.add(
        InputChip(
          label: Text(texto),
          onDeleted: () {
            setState(() {
              _filtros = _FiltrosHerramientas(
                categoria: filtros.categoria,
                estado: filtros.estado,
                trabajadorId: filtros.trabajadorId,
              );
            });
            _cargar();
          },
        ),
      );
    }
    if (filtros.categoria != null) {
      chips.add(
        InputChip(
          label: Text(filtros.categoria!.etiqueta),
          onDeleted: () {
            setState(() {
              _filtros = _FiltrosHerramientas(
                ubicacionTipo: filtros.ubicacionTipo,
                ubicacionId: filtros.ubicacionId,
                estado: filtros.estado,
                trabajadorId: filtros.trabajadorId,
              );
            });
            _cargar();
          },
        ),
      );
    }
    if (filtros.estado != null) {
      chips.add(
        InputChip(
          label: Text(filtros.estado!.etiqueta),
          onDeleted: () {
            setState(() {
              _filtros = _FiltrosHerramientas(
                ubicacionTipo: filtros.ubicacionTipo,
                ubicacionId: filtros.ubicacionId,
                categoria: filtros.categoria,
                trabajadorId: filtros.trabajadorId,
              );
            });
            _cargar();
          },
        ),
      );
    }
    if (filtros.trabajadorId != null) {
      chips.add(
        InputChip(
          label: Text(_nombreTrabajador(filtros.trabajadorId!)),
          onDeleted: () {
            setState(() {
              _filtros = _FiltrosHerramientas(
                ubicacionTipo: filtros.ubicacionTipo,
                ubicacionId: filtros.ubicacionId,
                categoria: filtros.categoria,
                estado: filtros.estado,
              );
            });
            _cargar();
          },
        ),
      );
    }
    if (chips.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Wrap(spacing: 8, runSpacing: 6, children: chips),
    );
  }

  Widget _contenido() {
    if (_cargando) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(
          child: CircularProgressIndicator(color: AppColors.orange),
        ),
      );
    }
    if (_error != null) {
      return MensajeError(mensaje: _error!, onReintentar: _cargar);
    }
    if (_herramientas.isEmpty) {
      return const MensajeVacio(
        icono: Icons.handyman_outlined,
        titulo: 'Sin herramientas',
        mensaje:
            'No hay herramientas que coincidan con la búsqueda o los filtros.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            '${_herramientas.length} herramienta'
            '${_herramientas.length == 1 ? '' : 's'}',
            style: const TextStyle(fontSize: 13, color: AppColors.muted),
          ),
        ),
        for (final vista in _herramientas)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: HerramientaCard(
              vista: vista,
              onTap: () => _abrirDetalle(vista),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        title: const Text('Herramientas'),
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final ancho = constraints.maxWidth;
            final margen = ancho >= 700 ? 32.0 : 18.0;
            return RefreshIndicator(
              color: AppColors.orange,
              onRefresh: _cargar,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(margen, 18, margen, 32),
                children: <Widget>[
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1040),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          if (!_puedeGestionar)
                            const Padding(
                              padding: EdgeInsets.only(bottom: 14),
                              child: AvisoInfo(
                                texto:
                                    'Tu rol permite consultar. Solo el administrador puede registrar, editar o dar de baja herramientas.',
                              ),
                            ),
                          if (_puedeGestionar) ...<Widget>[
                            FilledButton.icon(
                              style: estiloBotonGrande,
                              onPressed: () => _abrirFormulario(),
                              icon: const Icon(Icons.add_rounded),
                              label: const Text('Nueva herramienta'),
                            ),
                            const SizedBox(height: 14),
                          ],
                          TextField(
                            controller: _buscar,
                            onChanged: (_) {
                              setState(() {});
                              _cargar();
                            },
                            textInputAction: TextInputAction.search,
                            decoration: campoDecoracion(
                              etiqueta: 'Buscar herramienta',
                              pista: 'Código, nombre, marca, modelo o serie',
                              icono: Icons.search_rounded,
                              sufijo: _buscar.text.isEmpty
                                  ? null
                                  : IconButton(
                                      tooltip: 'Limpiar búsqueda',
                                      icon: const Icon(Icons.close_rounded),
                                      onPressed: () {
                                        _buscar.clear();
                                        setState(() {});
                                        _cargar();
                                      },
                                    ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            style: estiloBotonSecundario,
                            onPressed: _abrirFiltros,
                            icon: const Icon(Icons.tune_rounded),
                            label: Text(
                              _filtros.cantidad == 0
                                  ? 'Filtros'
                                  : 'Filtros (${_filtros.cantidad})',
                            ),
                          ),
                          _chipsFiltros(),
                          const SizedBox(height: 10),
                          if (_actualizando)
                            const LinearProgressIndicator(
                              minHeight: 2,
                              color: AppColors.orange,
                              backgroundColor: AppColors.border,
                            ),
                          const SizedBox(height: 12),
                          _contenido(),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _FiltrosSheet extends StatefulWidget {
  const _FiltrosSheet({
    required this.obras,
    required this.trabajadores,
    required this.inicial,
  });

  final List<Obra> obras;
  final List<TrabajadorVista> trabajadores;
  final _FiltrosHerramientas inicial;

  @override
  State<_FiltrosSheet> createState() => _FiltrosSheetState();
}

class _FiltrosSheetState extends State<_FiltrosSheet> {
  late String _ubicacionValor;
  late String _categoriaValor;
  late String _estadoValor;
  late int _trabajadorId;

  @override
  void initState() {
    super.initState();
    final filtros = widget.inicial;
    if (filtros.ubicacionTipo == null) {
      _ubicacionValor = '';
    } else if (filtros.ubicacionTipo == UbicacionTipo.almacenCentral) {
      _ubicacionValor = 'almacen';
    } else {
      _ubicacionValor = 'obra:${filtros.ubicacionId}';
    }
    _categoriaValor = filtros.categoria?.valorDb ?? '';
    _estadoValor = filtros.estado?.valorDb ?? '';
    final idsTrabajadores = <int>{
      for (final vista in widget.trabajadores) vista.trabajador.id,
    };
    final inicialTrabajador = filtros.trabajadorId ?? 0;
    _trabajadorId = idsTrabajadores.contains(inicialTrabajador)
        ? inicialTrabajador
        : 0;
  }

  _FiltrosHerramientas _resultado() {
    UbicacionTipo? ubicacionTipo;
    int? ubicacionId;
    if (_ubicacionValor == 'almacen') {
      ubicacionTipo = UbicacionTipo.almacenCentral;
    } else if (_ubicacionValor.startsWith('obra:')) {
      ubicacionTipo = UbicacionTipo.obra;
      ubicacionId = int.tryParse(_ubicacionValor.substring(5));
    }
    return _FiltrosHerramientas(
      ubicacionTipo: ubicacionTipo,
      ubicacionId: ubicacionId,
      categoria: _categoriaValor.isEmpty
          ? null
          : CategoriaHerramienta.desdeDb(_categoriaValor),
      estado: _estadoValor.isEmpty
          ? null
          : EstadoHerramienta.desdeDb(_estadoValor),
      trabajadorId: _trabajadorId == 0 ? null : _trabajadorId,
    );
  }

  @override
  Widget build(BuildContext context) {
    final itemsUbicacion = <DropdownMenuItem<String>>[
      const DropdownMenuItem<String>(
        value: '',
        child: Text('Todas las ubicaciones'),
      ),
      const DropdownMenuItem<String>(
        value: 'almacen',
        child: Text('Almacén central'),
      ),
      for (final obra in widget.obras)
        DropdownMenuItem<String>(
          value: 'obra:${obra.id}',
          child: Text(
            'Obra: ${obra.nombre}${obra.activo ? '' : ' (Inactiva)'}',
            overflow: TextOverflow.ellipsis,
          ),
        ),
    ];
    if (!itemsUbicacion.any((item) => item.value == _ubicacionValor)) {
      _ubicacionValor = '';
    }

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          14,
          20,
          MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const Expanded(
                    child: Text(
                      'Filtrar herramientas',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Cerrar',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _ubicacionValor,
                isExpanded: true,
                decoration: campoDecoracion(
                  etiqueta: 'Ubicación actual',
                  icono: Icons.place_outlined,
                ),
                items: itemsUbicacion,
                onChanged: (valor) {
                  if (valor != null) setState(() => _ubicacionValor = valor);
                },
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _categoriaValor,
                isExpanded: true,
                decoration: campoDecoracion(
                  etiqueta: 'Categoría',
                  icono: Icons.category_outlined,
                ),
                items: <DropdownMenuItem<String>>[
                  const DropdownMenuItem<String>(
                    value: '',
                    child: Text('Todas las categorías'),
                  ),
                  for (final categoria in CategoriaHerramienta.values)
                    DropdownMenuItem<String>(
                      value: categoria.valorDb,
                      child: Text(categoria.etiqueta),
                    ),
                ],
                onChanged: (valor) {
                  if (valor != null) setState(() => _categoriaValor = valor);
                },
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _estadoValor,
                isExpanded: true,
                decoration: campoDecoracion(
                  etiqueta: 'Estado',
                  icono: Icons.flag_outlined,
                ),
                items: <DropdownMenuItem<String>>[
                  const DropdownMenuItem<String>(
                    value: '',
                    child: Text('Todos los estados'),
                  ),
                  for (final estado in EstadoHerramienta.values)
                    DropdownMenuItem<String>(
                      value: estado.valorDb,
                      child: Text(estado.etiqueta),
                    ),
                ],
                onChanged: (valor) {
                  if (valor != null) setState(() => _estadoValor = valor);
                },
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<int>(
                initialValue: _trabajadorId,
                isExpanded: true,
                decoration: campoDecoracion(
                  etiqueta: 'Trabajador responsable',
                  icono: Icons.person_outline_rounded,
                ),
                items: <DropdownMenuItem<int>>[
                  const DropdownMenuItem<int>(
                    value: 0,
                    child: Text('Todos los trabajadores'),
                  ),
                  for (final vista in widget.trabajadores)
                    DropdownMenuItem<int>(
                      value: vista.trabajador.id,
                      child: Text(
                        '${vista.trabajador.nombre}'
                        '${vista.trabajador.activo ? '' : ' (Inactivo)'}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (valor) {
                  if (valor != null) setState(() => _trabajadorId = valor);
                },
              ),
              const SizedBox(height: 18),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton(
                      style: estiloBotonSecundario,
                      onPressed: () => Navigator.of(context).pop(
                        const _FiltrosHerramientas(),
                      ),
                      child: const Text('Limpiar'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      style: estiloBotonGrande,
                      onPressed: () =>
                          Navigator.of(context).pop(_resultado()),
                      child: const Text('Aplicar'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
