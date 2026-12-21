import 'package:flutter/material.dart';

import '../../core/formato.dart';
import '../../core/theme.dart';
import '../../data/database/app_database.dart';
import '../../data/models/enums.dart';
import '../../data/models/modelos.dart';
import '../../data/models/vistas.dart';
import '../../data/repositories/datos_exception.dart';
import '../../data/repositories/herramientas_repository.dart';
import '../../data/repositories/movimientos_repository.dart';
import '../../domain/permisos.dart';
import '../../state/sesion_controller.dart';
import '../../widgets/campo_foto.dart';
import '../../widgets/comunes.dart';
import '../../widgets/movimiento_tile.dart';
import 'herramienta_form_screen.dart';
import '../codigos/codigo_herramienta_screen.dart';

/// Detalle de una herramienta con su estado actual y su historial (kardex).
class HerramientaDetalleScreen extends StatefulWidget {
  const HerramientaDetalleScreen({
    super.key,
    required this.baseDatos,
    required this.controlador,
    required this.herramientaId,
  });

  final AppDatabase baseDatos;
  final SesionController controlador;
  final int herramientaId;

  @override
  State<HerramientaDetalleScreen> createState() =>
      _HerramientaDetalleScreenState();
}

class _HerramientaDetalleScreenState extends State<HerramientaDetalleScreen> {
  late final HerramientasRepository _repo =
      HerramientasRepository(widget.baseDatos);
  late final MovimientosRepository _movimientosRepo =
      MovimientosRepository(widget.baseDatos);
  HerramientaVista? _vista;
  List<Movimiento> _movimientos = <Movimiento>[];
  bool _cargando = true;
  bool _procesando = false;
  String? _error;

  bool get _puedeGestionar =>
      widget.controlador.puede(Permiso.gestionarHerramientas);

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
      final vista = await _repo.obtenerVista(widget.herramientaId);
      if (vista == null) {
        if (!mounted) return;
        setState(() {
          _cargando = false;
          _error = 'La herramienta ya no existe.';
        });
        return;
      }
      final movimientos = await _movimientosRepo.listarPorHerramienta(
        widget.herramientaId,
      );
      if (!mounted) return;
      setState(() {
        _vista = vista;
        _movimientos = movimientos;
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
        _error = 'No se pudo cargar la herramienta.';
      });
    }
  }

  Future<void> _editar() async {
    final vista = _vista;
    if (vista == null) return;
    final guardado = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => HerramientaFormScreen(
          baseDatos: widget.baseDatos,
          controlador: widget.controlador,
          herramienta: vista.herramienta,
        ),
      ),
    );
    if (!mounted) return;
    if (guardado == true) await _cargar();
  }

  Future<void> _darDeBaja() async {
    final vista = _vista;
    final usuario = widget.controlador.usuario;
    if (vista == null || usuario == null || _procesando) return;
    final h = vista.herramienta;
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('¿Dar de baja la herramienta?'),
        content: Text(
          '${h.codigo} · ${h.nombre}\n\n'
          'Quedará marcada como "${EstadoHerramienta.baja.etiqueta}" y ya no '
          'se podrá asignar. Su historial se conserva completo.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Dar de baja'),
          ),
        ],
      ),
    );
    if (confirmado != true) return;
    if (!mounted) return;
    setState(() => _procesando = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final cambio = await _repo.darDeBaja(h.id, usuario);
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            cambio
                ? 'Herramienta dada de baja.'
                : 'La herramienta ya estaba dada de baja.',
          ),
        ),
      );
      await _cargar();
    } on DatosException catch (e) {
      if (!mounted) return;
      setState(() => _procesando = false);
      messenger.showSnackBar(SnackBar(content: Text(e.mensaje)));
    } catch (_) {
      if (!mounted) return;
      setState(() => _procesando = false);
      messenger.showSnackBar(
        const SnackBar(content: Text('No se pudo dar de baja la herramienta.')),
      );
    }
  }

  Widget _contenido() {
    final vista = _vista;
    if (vista == null) {
      return MensajeError(
        mensaje: _error ?? 'No se pudo cargar la herramienta.',
        onReintentar: _cargar,
      );
    }
    final h = vista.herramienta;
    final marca = h.marca?.trim() ?? '';
    final modelo = h.modelo?.trim() ?? '';
    final numeroSerie = h.numeroSerie?.trim() ?? '';
    final observaciones = h.observaciones?.trim() ?? '';
    final foto = h.fotoRuta?.trim() ?? '';
    final trabajador = vista.trabajadorNombre;
    final esBaja = h.estado == EstadoHerramienta.baja;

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
                h.codigo,
                style: const TextStyle(
                  color: AppColors.orange,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                h.nombre,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 23,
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
                    h.estado.etiqueta,
                    color: colorEstadoHerramienta(h.estado),
                  ),
                  Insignia(h.categoria.etiqueta, color: AppColors.orange),
                  if (h.esPorCantidad)
                    Insignia(
                      'Lote: ${h.cantidad}',
                      color: const Color(0xFF3C7F8C),
                      icono: Icons.category_outlined,
                    ),
                ],
              ),
            ],
          ),
        ),
        if (foto.isNotEmpty) ...<Widget>[
          const SizedBox(height: 16),
          FotoVista(ruta: foto, altura: 200),
        ],
        const SizedBox(height: 16),
        if (!_puedeGestionar)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: AvisoInfo(
              texto:
                  'Tu rol permite consultar. Solo el administrador puede editar o dar de baja herramientas.',
            ),
          ),
        if (esBaja)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: AvisoInfo(
              texto:
                  'Esta herramienta está dada de baja. No se puede asignar y su historial se conserva.',
              icono: Icons.do_not_disturb_on_outlined,
            ),
          ),
        if (_puedeGestionar)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: FilledButton.icon(
                    style: estiloBotonGrande,
                    onPressed: _procesando ? null : _editar,
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Editar'),
                  ),
                ),
                if (!esBaja) ...<Widget>[
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: estiloBotonSecundario,
                      onPressed: _procesando ? null : _darDeBaja,
                      icon: const Icon(Icons.do_not_disturb_on_outlined),
                      label: const Text('Dar de baja'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        BloqueFormulario(
          titulo: 'Información general',
          icono: Icons.info_outline_rounded,
          hijos: <Widget>[
            DatoLinea(
              etiqueta: 'Código',
              valor: h.codigo,
              icono: Icons.tag_rounded,
            ),
            DatoLinea(
              etiqueta: 'Categoría',
              valor: h.categoria.etiqueta,
              icono: Icons.category_outlined,
            ),
            DatoLinea(
              etiqueta: 'Estado',
              valor: h.estado.etiqueta,
              icono: Icons.flag_outlined,
            ),
            DatoLinea(
              etiqueta: 'Control',
              valor: h.esPorCantidad
                  ? 'Por cantidad (${h.cantidad} unidades)'
                  : 'Individual',
              icono: Icons.numbers_rounded,
            ),
            DatoLinea(
              etiqueta: 'Ubicación',
              valor: vista.ubicacionNombre,
              icono: Icons.place_outlined,
            ),
            DatoLinea(
              etiqueta: 'Responsable',
              valor: trabajador ?? 'Sin responsable',
              icono: Icons.person_outline_rounded,
            ),
            if (marca.isNotEmpty)
              DatoLinea(
                etiqueta: 'Marca',
                valor: marca,
                icono: Icons.sell_outlined,
              ),
            if (modelo.isNotEmpty)
              DatoLinea(
                etiqueta: 'Modelo',
                valor: modelo,
                icono: Icons.memory_rounded,
              ),
            if (numeroSerie.isNotEmpty)
              DatoLinea(
                etiqueta: 'N.º de serie',
                valor: numeroSerie,
                icono: Icons.qr_code_2_rounded,
              ),
            DatoLinea(
              etiqueta: 'Fecha de compra',
              valor: formatearFecha(h.fechaCompra),
              icono: Icons.event_outlined,
            ),
            DatoLinea(
              etiqueta: 'Valor de compra',
              valor: h.valorCompra > 0
                  ? formatearNumero(h.valorCompra)
                  : 'Sin registrar',
              icono: Icons.attach_money_rounded,
            ),
            if (observaciones.isNotEmpty)
              DatoLinea(
                etiqueta: 'Observaciones',
                valor: observaciones,
                icono: Icons.notes_rounded,
              ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          children: <Widget>[
            const Expanded(
              child: Text(
                'Kardex',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
            ),
            Text(
              '${_movimientos.length} movimiento'
              '${_movimientos.length == 1 ? '' : 's'}',
              style: const TextStyle(fontSize: 13, color: AppColors.muted),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Historial inmutable de ingresos, ajustes, salidas y traslados.',
          style: TextStyle(fontSize: 13, color: AppColors.muted),
        ),
        const SizedBox(height: 12),
        if (_movimientos.isEmpty)
          const MensajeVacio(
            icono: Icons.receipt_long_outlined,
            titulo: 'Sin movimientos',
            mensaje:
                'Todavía no hay movimientos registrados para esta herramienta.',
          )
        else
          for (final movimiento in _movimientos)
            MovimientoTile(movimiento: movimiento),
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
        title: const Text('Herramienta'),
        actions: <Widget>[
          if (_vista != null)
            IconButton(
              tooltip: 'Ver código',
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => CodigoHerramientaScreen(vista: _vista!),
                ),
              ),
              icon: const Icon(Icons.qr_code_2_rounded),
            ),
        ],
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
                          : _contenido(),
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
