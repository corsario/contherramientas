import 'package:flutter/material.dart';

import '../../core/formato.dart';
import '../../core/theme.dart';
import '../../data/database/app_database.dart';
import '../../data/models/enums.dart';
import '../../data/models/modelos.dart';
import '../../data/repositories/datos_exception.dart';
import '../../data/repositories/traslados_repository.dart';
import '../../domain/permisos.dart';
import '../../state/sesion_controller.dart';
import '../../widgets/comunes.dart';
import 'traslado_detalle_screen.dart';
import 'traslado_form_screen.dart';

class TrasladosScreen extends StatefulWidget {
  const TrasladosScreen({
    super.key,
    required this.baseDatos,
    required this.controlador,
  });

  final AppDatabase baseDatos;
  final SesionController controlador;

  @override
  State<TrasladosScreen> createState() => _TrasladosScreenState();
}

class _TrasladosScreenState extends State<TrasladosScreen> {
  late final TrasladosRepository _repo = TrasladosRepository(widget.baseDatos);
  List<Traslado> _traslados = <Traslado>[];
  EstadoTraslado? _estado;
  bool _cargando = true;
  bool _actualizando = false;
  String? _error;
  int _solicitud = 0;

  bool get _puede => widget.controlador.puede(Permiso.gestionarTraslados);

  @override
  void initState() {
    super.initState();
    _cargar(inicial: true);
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
      final datos = await _repo.listar(estado: _estado);
      if (!mounted || solicitud != _solicitud) return;
      setState(() {
        _traslados = datos;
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
        _error = 'No se pudieron cargar los traslados.';
      });
    }
  }

  Future<void> _abrirFormulario() async {
    final guardado = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => TrasladoFormScreen(
          baseDatos: widget.baseDatos,
          controlador: widget.controlador,
        ),
      ),
    );
    if (!mounted) return;
    if (guardado == true) await _cargar();
  }

  Future<void> _abrirDetalle(Traslado traslado) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => TrasladoDetalleScreen(
          baseDatos: widget.baseDatos,
          controlador: widget.controlador,
          trasladoId: traslado.id,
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
    if (_traslados.isEmpty) {
      return const MensajeVacio(
        icono: Icons.local_shipping_outlined,
        titulo: 'Sin traslados',
        mensaje: 'No hay traslados que coincidan con el filtro.',
      );
    }
    return Column(
      children: <Widget>[
        Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              '${_traslados.length} traslado${_traslados.length == 1 ? '' : 's'}',
              style: const TextStyle(fontSize: 13, color: AppColors.muted),
            ),
          ),
        ),
        for (final traslado in _traslados)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: TarjetaLista(
              onTap: () => _abrirDetalle(traslado),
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
                      Icons.local_shipping_rounded,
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
                          '${traslado.origenNombre} → ${traslado.destinoNombre}',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: <Widget>[
                            Insignia(
                              traslado.estado.etiqueta,
                              color: traslado.estado == EstadoTraslado.recibido
                                  ? AppColors.success
                                  : (traslado.estado == EstadoTraslado.cancelado
                                      ? AppColors.muted
                                      : AppColors.orangeDark),
                            ),
                            Text(
                              'Solicitado: ${formatearFecha(traslado.fechaSolicitud)}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
                ],
              ),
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
        title: const Text('Traslados'),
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
                          if (!_puede)
                            const Padding(
                              padding: EdgeInsets.only(bottom: 14),
                              child: AvisoInfo(
                                texto:
                                    'Tu rol permite consultar. Solo el administrador y el almacenista pueden gestionar traslados.',
                              ),
                            ),
                          if (_puede) ...<Widget>[
                            FilledButton.icon(
                              style: estiloBotonGrande,
                              onPressed: _abrirFormulario,
                              icon: const Icon(Icons.add_rounded),
                              label: const Text('Nueva solicitud'),
                            ),
                            const SizedBox(height: 14),
                          ],
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: <Widget>[
                              ChoiceChip(
                                label: const Text('Todos'),
                                selected: _estado == null,
                                onSelected: (_) {
                                  setState(() => _estado = null);
                                  _cargar();
                                },
                              ),
                              for (final estado in EstadoTraslado.values)
                                ChoiceChip(
                                  label: Text(estado.etiqueta),
                                  selected: _estado == estado,
                                  onSelected: (_) {
                                    setState(() => _estado = estado);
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
