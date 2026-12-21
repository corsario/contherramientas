import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/database/app_database.dart';
import '../../data/models/enums.dart';
import '../../data/models/modelos.dart';
import '../../data/repositories/datos_exception.dart';
import '../../data/repositories/obras_repository.dart';
import '../../domain/permisos.dart';
import '../../state/sesion_controller.dart';
import '../../widgets/comunes.dart';
import 'obra_detalle_screen.dart';
import 'obra_form_screen.dart';

/// Lista de obras con buscador y filtros por estado.
class ObrasScreen extends StatefulWidget {
  const ObrasScreen({
    super.key,
    required this.baseDatos,
    required this.controlador,
  });

  final AppDatabase baseDatos;
  final SesionController controlador;

  @override
  State<ObrasScreen> createState() => _ObrasScreenState();
}

class _ObrasScreenState extends State<ObrasScreen> {
  late final ObrasRepository _repo = ObrasRepository(widget.baseDatos);
  final TextEditingController _buscar = TextEditingController();
  List<Obra> _obras = <Obra>[];
  EstadoObra? _estado;
  bool? _activa;
  bool _cargando = true;
  bool _actualizando = false;
  String? _error;
  int _solicitud = 0;

  bool get _puedeGestionar =>
      widget.controlador.puede(Permiso.gestionarObras);

  @override
  void initState() {
    super.initState();
    _cargar(inicial: true);
  }

  @override
  void dispose() {
    _buscar.dispose();
    super.dispose();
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
      final obras = await _repo.listar(
        busqueda: _buscar.text,
        estado: _estado,
        activa: _activa,
      );
      if (!mounted || solicitud != _solicitud) return;
      setState(() {
        _obras = obras;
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
        _error = 'No se pudieron cargar las obras.';
      });
    }
  }

  Future<void> _abrirFormulario({Obra? obra}) async {
    final guardado = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ObraFormScreen(
          baseDatos: widget.baseDatos,
          controlador: widget.controlador,
          obra: obra,
        ),
      ),
    );
    if (!mounted) return;
    if (guardado == true) await _cargar();
  }

  Future<void> _abrirDetalle(Obra obra) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ObraDetalleScreen(
          baseDatos: widget.baseDatos,
          controlador: widget.controlador,
          obraId: obra.id,
        ),
      ),
    );
    if (!mounted) return;
    await _cargar();
  }

  Widget _selectorEstado() {
    final opciones = <_OpcionFiltro<EstadoObra?>>[
      const _OpcionFiltro<EstadoObra?>(null, 'Todas'),
      for (final estado in EstadoObra.values)
        _OpcionFiltro<EstadoObra?>(estado, estado.etiqueta),
    ];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: <Widget>[
        for (final opcion in opciones)
          ChoiceChip(
            label: Text(opcion.etiqueta),
            selected: _estado == opcion.valor,
            onSelected: (_) {
              setState(() => _estado = opcion.valor);
              _cargar();
            },
          ),
      ],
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
    if (_obras.isEmpty) {
      return const MensajeVacio(
        icono: Icons.apartment_rounded,
        titulo: 'Sin obras',
        mensaje: 'No hay obras que coincidan con la búsqueda o los filtros.',
      );
    }
    return Column(
      children: <Widget>[
        Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              '${_obras.length} obra${_obras.length == 1 ? '' : 's'}',
              style: const TextStyle(fontSize: 13, color: AppColors.muted),
            ),
          ),
        ),
        for (final obra in _obras)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _TarjetaObra(
              obra: obra,
              puedeGestionar: _puedeGestionar,
              onTap: () => _abrirDetalle(obra),
              onEditar: () => _abrirFormulario(obra: obra),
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
        title: const Text('Obras'),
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
                                    'Tu rol permite consultar. Solo el administrador puede crear, editar o desactivar obras.',
                              ),
                            ),
                          if (_puedeGestionar) ...<Widget>[
                            FilledButton.icon(
                              style: estiloBotonGrande,
                              onPressed: () => _abrirFormulario(),
                              icon: const Icon(Icons.add_rounded),
                              label: const Text('Nueva obra'),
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
                              etiqueta: 'Buscar obra',
                              pista: 'Nombre, código, dirección o responsable',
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
                          const Text(
                            'Estado',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.muted,
                            ),
                          ),
                          const SizedBox(height: 6),
                          _selectorEstado(),
                          const SizedBox(height: 10),
                          const Text(
                            'Vigencia',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.muted,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: <Widget>[
                              ChoiceChip(
                                label: const Text('Todas'),
                                selected: _activa == null,
                                onSelected: (_) {
                                  setState(() => _activa = null);
                                  _cargar();
                                },
                              ),
                              ChoiceChip(
                                label: const Text('Activas'),
                                selected: _activa == true,
                                onSelected: (_) {
                                  setState(() => _activa = true);
                                  _cargar();
                                },
                              ),
                              ChoiceChip(
                                label: const Text('Inactivas'),
                                selected: _activa == false,
                                onSelected: (_) {
                                  setState(() => _activa = false);
                                  _cargar();
                                },
                              ),
                            ],
                          ),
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

class _OpcionFiltro<T> {
  const _OpcionFiltro(this.valor, this.etiqueta);

  final T valor;
  final String etiqueta;
}

class _TarjetaObra extends StatelessWidget {
  const _TarjetaObra({
    required this.obra,
    required this.puedeGestionar,
    required this.onTap,
    required this.onEditar,
  });

  final Obra obra;
  final bool puedeGestionar;
  final VoidCallback onTap;
  final VoidCallback onEditar;

  @override
  Widget build(BuildContext context) {
    return TarjetaLista(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppColors.orange.withAlpha(28),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.apartment_rounded,
              color: AppColors.orangeDark,
              size: 24,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  obra.nombre,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  obra.codigo,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.muted,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: <Widget>[
                    Insignia(
                      obra.estado.etiqueta,
                      color: colorEstadoObra(obra.estado),
                    ),
                    if (!obra.activo)
                      const Insignia('Inactiva', color: AppColors.muted),
                    if (obra.responsable.isNotEmpty)
                      Insignia(
                        obra.responsable,
                        color: AppColors.navy,
                        icono: Icons.person_outline_rounded,
                      ),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
          if (puedeGestionar)
            IconButton(
              tooltip: 'Editar obra',
              onPressed: onEditar,
              icon: const Icon(Icons.edit_outlined),
              color: AppColors.navy,
            ),
        ],
      ),
    );
  }
}
