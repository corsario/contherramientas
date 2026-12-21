import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/database/app_database.dart';
import '../../data/models/enums.dart';
import '../../data/models/modelos.dart';
import '../../data/models/vistas.dart';
import '../../data/repositories/datos_exception.dart';
import '../../data/repositories/obras_repository.dart';
import '../../data/repositories/trabajadores_repository.dart';
import '../../domain/permisos.dart';
import '../../state/sesion_controller.dart';
import '../../widgets/comunes.dart';
import 'trabajador_detalle_screen.dart';
import 'trabajador_form_screen.dart';

/// Lista de trabajadores con buscador y filtros por obra y vigencia.
class TrabajadoresScreen extends StatefulWidget {
  const TrabajadoresScreen({
    super.key,
    required this.baseDatos,
    required this.controlador,
  });

  final AppDatabase baseDatos;
  final SesionController controlador;

  @override
  State<TrabajadoresScreen> createState() => _TrabajadoresScreenState();
}

class _TrabajadoresScreenState extends State<TrabajadoresScreen> {
  late final TrabajadoresRepository _repo =
      TrabajadoresRepository(widget.baseDatos);
  late final ObrasRepository _obrasRepo = ObrasRepository(widget.baseDatos);
  final TextEditingController _buscar = TextEditingController();
  List<TrabajadorVista> _trabajadores = <TrabajadorVista>[];
  List<Obra> _obras = <Obra>[];
  int _obraId = 0;
  bool? _activo;
  bool _cargando = true;
  bool _actualizando = false;
  String? _error;
  int _solicitud = 0;

  bool get _puedeGestionar =>
      widget.controlador.puede(Permiso.gestionarTrabajadores);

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
      if (!mounted) return;
      setState(() => _obras = obras);
    } catch (_) {
      // Los filtros quedan disponibles solo con lo cargado.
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
        obraId: _obraId == 0 ? null : _obraId,
        activo: _activo,
      );
      if (!mounted || solicitud != _solicitud) return;
      setState(() {
        _trabajadores = datos;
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
        _error = 'No se pudieron cargar los trabajadores.';
      });
    }
  }

  Future<void> _abrirFormulario({Trabajador? trabajador}) async {
    final guardado = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => TrabajadorFormScreen(
          baseDatos: widget.baseDatos,
          controlador: widget.controlador,
          trabajador: trabajador,
        ),
      ),
    );
    if (!mounted) return;
    if (guardado == true) await _cargar();
  }

  Future<void> _abrirDetalle(TrabajadorVista vista) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => TrabajadorDetalleScreen(
          baseDatos: widget.baseDatos,
          controlador: widget.controlador,
          trabajadorId: vista.trabajador.id,
        ),
      ),
    );
    if (!mounted) return;
    await _cargar();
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
    if (_trabajadores.isEmpty) {
      return const MensajeVacio(
        icono: Icons.groups_rounded,
        titulo: 'Sin trabajadores',
        mensaje:
            'No hay trabajadores que coincidan con la búsqueda o los filtros.',
      );
    }
    return Column(
      children: <Widget>[
        Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              '${_trabajadores.length} trabajador'
              '${_trabajadores.length == 1 ? '' : 'es'}',
              style: const TextStyle(fontSize: 13, color: AppColors.muted),
            ),
          ),
        ),
        for (final vista in _trabajadores)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _TarjetaTrabajador(
              vista: vista,
              puedeGestionar: _puedeGestionar,
              onTap: () => _abrirDetalle(vista),
              onEditar: () => _abrirFormulario(trabajador: vista.trabajador),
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
        title: const Text('Trabajadores'),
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
                                    'Tu rol permite consultar. Solo el administrador puede crear, editar o desactivar trabajadores.',
                              ),
                            ),
                          if (_puedeGestionar) ...<Widget>[
                            FilledButton.icon(
                              style: estiloBotonGrande,
                              onPressed: () => _abrirFormulario(),
                              icon: const Icon(Icons.add_rounded),
                              label: const Text('Nuevo trabajador'),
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
                              etiqueta: 'Buscar trabajador',
                              pista: 'Nombre, documento, cargo o teléfono',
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
                            'Obra',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.muted,
                            ),
                          ),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<int>(
                            initialValue: _obraId,
                            isExpanded: true,
                            decoration: campoDecoracion(
                              etiqueta: 'Obra asignada',
                              icono: Icons.apartment_outlined,
                            ),
                            items: <DropdownMenuItem<int>>[
                              const DropdownMenuItem<int>(
                                value: 0,
                                child: Text('Todas las obras'),
                              ),
                              for (final obra in _obras)
                                DropdownMenuItem<int>(
                                  value: obra.id,
                                  child: Text(
                                    '${obra.codigo} · ${obra.nombre}',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                            onChanged: (valor) {
                              if (valor == null) return;
                              setState(() => _obraId = valor);
                              _cargar();
                            },
                          ),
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
                                label: const Text('Todos'),
                                selected: _activo == null,
                                onSelected: (_) {
                                  setState(() => _activo = null);
                                  _cargar();
                                },
                              ),
                              ChoiceChip(
                                label: const Text('Activos'),
                                selected: _activo == true,
                                onSelected: (_) {
                                  setState(() => _activo = true);
                                  _cargar();
                                },
                              ),
                              ChoiceChip(
                                label: const Text('Inactivos'),
                                selected: _activo == false,
                                onSelected: (_) {
                                  setState(() => _activo = false);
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

class _TarjetaTrabajador extends StatelessWidget {
  const _TarjetaTrabajador({
    required this.vista,
    required this.puedeGestionar,
    required this.onTap,
    required this.onEditar,
  });

  final TrabajadorVista vista;
  final bool puedeGestionar;
  final VoidCallback onTap;
  final VoidCallback onEditar;

  @override
  Widget build(BuildContext context) {
    final t = vista.trabajador;
    final cargo = t.cargo?.trim() ?? '';
    final documento = t.documentoIdentidad.trim();
    return TarjetaLista(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          CircleAvatar(
            radius: 23,
            backgroundColor: AppColors.orange.withAlpha(28),
            child: Text(
              _iniciales(t.nombre),
              style: const TextStyle(
                color: AppColors.orangeDark,
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  t.nombre,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  documento,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.muted,
                    letterSpacing: 0.3,
                  ),
                ),
                if (cargo.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    cargo,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.ink,
                      height: 1.3,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: <Widget>[
                    Insignia(
                      t.activo ? 'Activo' : 'Inactivo',
                      color: t.activo ? AppColors.success : AppColors.muted,
                    ),
                    Insignia(
                      vista.obraNombreVisible,
                      color: AppColors.navy,
                      icono: Icons.apartment_outlined,
                    ),
                    if (vista.herramientasAsignadas > 0)
                      Insignia(
                        '${vista.herramientasAsignadas} herramienta'
                        '${vista.herramientasAsignadas == 1 ? '' : 's'}',
                        color: const Color(0xFF2F6F9F),
                        icono: Icons.handyman_outlined,
                      ),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
          if (puedeGestionar)
            IconButton(
              tooltip: 'Editar trabajador',
              onPressed: onEditar,
              icon: const Icon(Icons.edit_outlined),
              color: AppColors.navy,
            ),
        ],
      ),
    );
  }
}

String _iniciales(String nombre) {
  final partes = nombre
      .trim()
      .split(RegExp(r'\s+'))
      .where((parte) => parte.isNotEmpty)
      .toList();
  if (partes.isEmpty) return '?';
  if (partes.length == 1) return partes.first.substring(0, 1).toUpperCase();
  return (partes.first.substring(0, 1) + partes.last.substring(0, 1))
      .toUpperCase();
}
