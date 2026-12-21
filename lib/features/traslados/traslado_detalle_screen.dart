import 'package:flutter/material.dart';

import '../../core/formato.dart';
import '../../core/theme.dart';
import '../../data/database/app_database.dart';
import '../../data/models/enums.dart';
import '../../data/models/modelos.dart';
import '../../data/repositories/datos_exception.dart';
import '../../data/repositories/herramientas_repository.dart';
import '../../data/repositories/traslados_repository.dart';
import '../../domain/permisos.dart';
import '../../state/sesion_controller.dart';
import '../../widgets/comunes.dart';
import '../herramientas/herramienta_detalle_screen.dart';

class TrasladoDetalleScreen extends StatefulWidget {
  const TrasladoDetalleScreen({
    super.key,
    required this.baseDatos,
    required this.controlador,
    required this.trasladoId,
  });

  final AppDatabase baseDatos;
  final SesionController controlador;
  final int trasladoId;

  @override
  State<TrasladoDetalleScreen> createState() => _TrasladoDetalleScreenState();
}

class _TrasladoDetalleScreenState extends State<TrasladoDetalleScreen> {
  late final TrasladosRepository _repo = TrasladosRepository(widget.baseDatos);
  late final HerramientasRepository _herramientasRepo =
      HerramientasRepository(widget.baseDatos);

  Traslado? _traslado;
  List<DetalleTraslado> _detalles = <DetalleTraslado>[];
  Map<int, Herramienta> _herramientas = <int, Herramienta>{};
  bool _cargando = true;
  bool _procesando = false;
  String? _error;

  bool get _puede => widget.controlador.puede(Permiso.gestionarTraslados);

  @override
  void initState() {
    super.initState();
    _cargar(inicial: true);
  }

  Future<void> _cargar({bool inicial = false}) async {
    if (!inicial) {
      setState(() {
        _error = null;
        _procesando = false;
      });
    }
    try {
      final traslado = await _repo.obtener(widget.trasladoId);
      if (traslado == null) {
        if (!mounted) return;
        setState(() {
          _cargando = false;
          _error = 'El traslado ya no existe.';
        });
        return;
      }
      final detalles = await _repo.detalles(widget.trasladoId);
      final mapa = <int, Herramienta>{};
      for (final detalle in detalles) {
        final herramienta = await _herramientasRepo.obtener(detalle.herramientaId);
        if (herramienta != null) mapa[detalle.herramientaId] = herramienta;
      }
      if (!mounted) return;
      setState(() {
        _traslado = traslado;
        _detalles = detalles;
        _herramientas = mapa;
        _cargando = false;
        _error = null;
      });
    } on DatosException catch (e) {
      if (!mounted) return;
      setState(() {
        _cargando = false;
        _procesando = false;
        _error = e.mensaje;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _cargando = false;
        _procesando = false;
        _error = 'No se pudo cargar el traslado.';
      });
    }
  }

  Future<void> _enviar() async {
    final usuario = widget.controlador.usuario;
    if (usuario == null || _procesando) return;
    setState(() => _procesando = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _repo.enviar(widget.trasladoId, usuario);
      if (!mounted) return;
      messenger.showSnackBar(const SnackBar(content: Text('Traslado enviado.')));
      await _cargar();
    } on DatosException catch (e) {
      if (!mounted) return;
      setState(() => _procesando = false);
      messenger.showSnackBar(SnackBar(content: Text(e.mensaje)));
    } catch (_) {
      if (!mounted) return;
      setState(() => _procesando = false);
      messenger.showSnackBar(
        const SnackBar(content: Text('No se pudo enviar el traslado.')),
      );
    }
  }

  Future<void> _recibir() async {
    final usuario = widget.controlador.usuario;
    if (usuario == null || _procesando) return;
    setState(() => _procesando = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _repo.recibir(widget.trasladoId, usuario);
      if (!mounted) return;
      messenger.showSnackBar(const SnackBar(content: Text('Traslado recibido.')));
      await _cargar();
    } on DatosException catch (e) {
      if (!mounted) return;
      setState(() => _procesando = false);
      messenger.showSnackBar(SnackBar(content: Text(e.mensaje)));
    } catch (_) {
      if (!mounted) return;
      setState(() => _procesando = false);
      messenger.showSnackBar(
        const SnackBar(content: Text('No se pudo recibir el traslado.')),
      );
    }
  }

  Future<void> _cancelar() async {
    final usuario = widget.controlador.usuario;
    if (usuario == null || _procesando) return;
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('¿Cancelar traslado?'),
        content: const Text(
          'Las herramientas volverán a estar disponibles en el origen.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('No'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Cancelar traslado'),
          ),
        ],
      ),
    );
    if (confirmado != true) return;
    if (!mounted) return;
    setState(() => _procesando = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _repo.cancelar(widget.trasladoId, usuario);
      if (!mounted) return;
      messenger.showSnackBar(const SnackBar(content: Text('Traslado cancelado.')));
      await _cargar();
    } on DatosException catch (e) {
      if (!mounted) return;
      setState(() => _procesando = false);
      messenger.showSnackBar(SnackBar(content: Text(e.mensaje)));
    } catch (_) {
      if (!mounted) return;
      setState(() => _procesando = false);
      messenger.showSnackBar(
        const SnackBar(content: Text('No se pudo cancelar el traslado.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final traslado = _traslado;
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        title: const Text('Traslado'),
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final margen = constraints.maxWidth >= 700 ? 32.0 : 18.0;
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
                      child: _cargando
                          ? const Padding(
                              padding: EdgeInsets.symmetric(vertical: 64),
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: AppColors.orange,
                                ),
                              ),
                            )
                          : (_error != null && traslado == null
                              ? MensajeError(
                                  mensaje: _error!,
                                  onReintentar: _cargar,
                                )
                              : _contenido(traslado)),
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

  Widget _contenido(Traslado? traslado) {
    if (traslado == null) {
      return MensajeError(
        mensaje: _error ?? 'No se pudo cargar el traslado.',
        onReintentar: _cargar,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: <Color>[AppColors.navy, AppColors.navySoft],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                '${traslado.origenNombre} → ${traslado.destinoNombre}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  Insignia(
                    traslado.estado.etiqueta,
                    color: traslado.estado == EstadoTraslado.recibido
                        ? AppColors.success
                        : (traslado.estado == EstadoTraslado.cancelado
                            ? AppColors.muted
                            : AppColors.orangeDark),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (!_puede)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: AvisoInfo(
              texto:
                  'Tu rol permite consultar. Solo el administrador y el almacenista pueden gestionar traslados.',
            ),
          ),
        if (_puede)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: <Widget>[
                if (traslado.estado == EstadoTraslado.solicitud)
                  FilledButton.icon(
                    style: estiloBotonGrande,
                    onPressed: _procesando ? null : _enviar,
                    icon: const Icon(Icons.local_shipping_outlined),
                    label: const Text('Enviar'),
                  ),
                if (traslado.estado == EstadoTraslado.enTransito)
                  FilledButton.icon(
                    style: estiloBotonGrande,
                    onPressed: _procesando ? null : _recibir,
                    icon: const Icon(Icons.inventory_2_outlined),
                    label: const Text('Recibir'),
                  ),
                if (traslado.estado == EstadoTraslado.solicitud ||
                    traslado.estado == EstadoTraslado.enTransito)
                  OutlinedButton.icon(
                    style: estiloBotonSecundario,
                    onPressed: _procesando ? null : _cancelar,
                    icon: const Icon(Icons.cancel_outlined),
                    label: const Text('Cancelar'),
                  ),
              ],
            ),
          ),
        BloqueFormulario(
          titulo: 'Información del traslado',
          icono: Icons.info_outline_rounded,
          hijos: <Widget>[
            DatoLinea(
              etiqueta: 'Origen',
              valor: traslado.origenNombre,
              icono: Icons.output_rounded,
            ),
            DatoLinea(
              etiqueta: 'Destino',
              valor: traslado.destinoNombre,
              icono: Icons.input_rounded,
            ),
            DatoLinea(
              etiqueta: 'Estado',
              valor: traslado.estado.etiqueta,
              icono: Icons.flag_outlined,
            ),
            DatoLinea(
              etiqueta: 'Solicitado',
              valor: formatearFechaHora(traslado.fechaSolicitud),
              icono: Icons.event_outlined,
            ),
            if (traslado.fechaEnvio != null)
              DatoLinea(
                etiqueta: 'Enviado',
                valor: formatearFechaHora(traslado.fechaEnvio!),
                icono: Icons.local_shipping_outlined,
              ),
            if (traslado.fechaRecepcion != null)
              DatoLinea(
                etiqueta: 'Recibido',
                valor: formatearFechaHora(traslado.fechaRecepcion!),
                icono: Icons.inventory_2_outlined,
              ),
            if (traslado.observaciones != null &&
                traslado.observaciones!.trim().isNotEmpty)
              DatoLinea(
                etiqueta: 'Observaciones',
                valor: traslado.observaciones!,
                icono: Icons.notes_rounded,
              ),
          ],
        ),
        const SizedBox(height: 20),
        Text(
          'Herramientas (${_detalles.length})',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 12),
        if (_detalles.isEmpty)
          const MensajeVacio(
            icono: Icons.handyman_outlined,
            titulo: 'Sin herramientas',
            mensaje: 'Este traslado no tiene herramientas asociadas.',
          )
        else
          for (final detalle in _detalles)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TarjetaLista(
                onTap: () {
                  final herramienta = _herramientas[detalle.herramientaId];
                  if (herramienta != null) {
                    Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) => HerramientaDetalleScreen(
                          baseDatos: widget.baseDatos,
                          controlador: widget.controlador,
                          herramientaId: detalle.herramientaId,
                        ),
                      ),
                    );
                  }
                },
                child: Row(
                  children: <Widget>[
                    const Icon(Icons.handyman_outlined, color: AppColors.orangeDark),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            _herramientas[detalle.herramientaId]?.codigo ??
                                'Herramienta #${detalle.herramientaId}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppColors.muted,
                            ),
                          ),
                          Text(
                            _herramientas[detalle.herramientaId]?.nombre ??
                                'Sin nombre',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                          ),
                          Text(
                            'Cantidad: ${detalle.cantidad}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.muted,
                            ),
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
}
