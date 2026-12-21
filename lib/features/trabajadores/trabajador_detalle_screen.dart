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
import '../../data/repositories/trabajadores_repository.dart';
import '../../domain/permisos.dart';
import '../../state/sesion_controller.dart';
import '../../widgets/campo_foto.dart';
import '../../widgets/comunes.dart';
import '../../widgets/movimiento_tile.dart';
import '../herramientas/herramienta_detalle_screen.dart';
import '../herramientas/widgets/herramienta_card.dart';
import 'trabajador_form_screen.dart';

/// Detalle de un trabajador con sus herramientas e historial.
class TrabajadorDetalleScreen extends StatefulWidget {
  const TrabajadorDetalleScreen({
    super.key,
    required this.baseDatos,
    required this.controlador,
    required this.trabajadorId,
  });

  final AppDatabase baseDatos;
  final SesionController controlador;
  final int trabajadorId;

  @override
  State<TrabajadorDetalleScreen> createState() => _TrabajadorDetalleScreenState();
}

class _TrabajadorDetalleScreenState extends State<TrabajadorDetalleScreen> {
  late final TrabajadoresRepository _repo =
      TrabajadoresRepository(widget.baseDatos);
  late final HerramientasRepository _herramientasRepo =
      HerramientasRepository(widget.baseDatos);
  late final MovimientosRepository _movimientosRepo =
      MovimientosRepository(widget.baseDatos);

  TrabajadorVista? _vista;
  List<HerramientaVista> _herramientas = <HerramientaVista>[];
  List<Movimiento> _movimientos = <Movimiento>[];
  bool _cargando = true;
  bool _procesando = false;
  String? _error;

  bool get _puedeGestionar =>
      widget.controlador.puede(Permiso.gestionarTrabajadores);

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
      final vista = await _repo.obtenerVista(widget.trabajadorId);
      if (vista == null) {
        if (!mounted) return;
        setState(() {
          _cargando = false;
          _error = 'El trabajador ya no existe.';
        });
        return;
      }
      final herramientas =
          await _herramientasRepo.listar(trabajadorId: widget.trabajadorId);
      final movimientos =
          await _movimientosRepo.listarPorTrabajador(widget.trabajadorId);
      if (!mounted) return;
      setState(() {
        _vista = vista;
        _herramientas = herramientas;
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
        _error = 'No se pudo cargar el trabajador.';
      });
    }
  }

  Future<void> _editar() async {
    final vista = _vista;
    if (vista == null) return;
    final guardado = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => TrabajadorFormScreen(
          baseDatos: widget.baseDatos,
          controlador: widget.controlador,
          trabajador: vista.trabajador,
        ),
      ),
    );
    if (!mounted) return;
    if (guardado == true) await _cargar();
  }

  Future<void> _cambiarActivo() async {
    final vista = _vista;
    final usuario = widget.controlador.usuario;
    if (vista == null || usuario == null || _procesando) return;
    final t = vista.trabajador;
    final desactivar = t.activo;
    final mensaje = desactivar
        ? (vista.herramientasAsignadas == 0
            ? 'El trabajador quedará inactivo. No se eliminará ningún dato.'
            : 'El trabajador quedará inactivo. Tiene '
                '${vista.herramientasAsignadas} herramienta'
                '${vista.herramientasAsignadas == 1 ? '' : 's'} asignada'
                '${vista.herramientasAsignadas == 1 ? '' : 's'} y se conservará el historial.')
        : 'El trabajador volverá a estar activo.';
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(desactivar ? '¿Desactivar trabajador?' : '¿Reactivar trabajador?'),
        content: Text(mensaje),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(desactivar ? 'Desactivar' : 'Reactivar'),
          ),
        ],
      ),
    );
    if (confirmado != true) return;
    if (!mounted) return;
    setState(() => _procesando = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _repo.cambiarActivo(t.id, !desactivar, usuario);
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(desactivar ? 'Trabajador desactivado.' : 'Trabajador reactivado.'),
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
        const SnackBar(content: Text('No se pudo actualizar el trabajador.')),
      );
    }
  }

  Future<void> _abrirHerramienta(HerramientaVista vista) async {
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

  Widget _contenido() {
    final vista = _vista;
    if (vista == null) {
      return MensajeError(
        mensaje: _error ?? 'No se pudo cargar el trabajador.',
        onReintentar: _cargar,
      );
    }
    final t = vista.trabajador;
    final cargo = t.cargo?.trim() ?? '';
    final telefono = t.telefono?.trim() ?? '';
    final foto = t.fotoRuta?.trim() ?? '';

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
              CircleAvatar(
                radius: 30,
                backgroundColor: AppColors.orange,
                child: Text(
                  _iniciales(t.nombre),
                  style: const TextStyle(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w800,
                    fontSize: 22,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                t.nombre,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                t.documentoIdentidad,
                style: const TextStyle(
                  color: AppColors.orange,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  Insignia(
                    t.activo ? 'Activo' : 'Inactivo',
                    color: t.activo ? AppColors.success : AppColors.muted,
                  ),
                  Insignia(
                    vista.obraNombreVisible,
                    color: AppColors.orange,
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
                  'Tu rol permite consultar. Solo el administrador puede editar o desactivar trabajadores.',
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
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    style: estiloBotonSecundario,
                    onPressed: _procesando ? null : _cambiarActivo,
                    icon: Icon(
                      t.activo
                          ? Icons.power_settings_new_rounded
                          : Icons.restart_alt_rounded,
                    ),
                    label: Text(t.activo ? 'Desactivar' : 'Reactivar'),
                  ),
                ),
              ],
            ),
          ),
        BloqueFormulario(
          titulo: 'Información del trabajador',
          icono: Icons.info_outline_rounded,
          hijos: <Widget>[
            DatoLinea(
              etiqueta: 'Nombre',
              valor: t.nombre,
              icono: Icons.person_outline_rounded,
            ),
            DatoLinea(
              etiqueta: 'Documento',
              valor: t.documentoIdentidad,
              icono: Icons.badge_outlined,
            ),
            DatoLinea(
              etiqueta: 'Cargo',
              valor: cargo.isEmpty ? 'Sin cargo' : cargo,
              icono: Icons.work_outline_rounded,
            ),
            DatoLinea(
              etiqueta: 'Teléfono',
              valor: telefono.isEmpty ? 'Sin teléfono' : telefono,
              icono: Icons.phone_outlined,
            ),
            DatoLinea(
              etiqueta: 'Obra asignada',
              valor: vista.obraNombreVisible,
              icono: Icons.apartment_outlined,
            ),
            DatoLinea(
              etiqueta: 'Vigencia',
              valor: t.activo ? 'Activo' : 'Inactivo',
              icono: Icons.verified_outlined,
            ),
            DatoLinea(
              etiqueta: 'Registrado',
              valor: formatearFecha(t.creadoEn),
              icono: Icons.event_outlined,
            ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          children: <Widget>[
            const Expanded(
              child: Text(
                'Herramientas asignadas',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
            ),
            Text(
              '${_herramientas.length} herramienta'
              '${_herramientas.length == 1 ? '' : 's'}',
              style: const TextStyle(fontSize: 13, color: AppColors.muted),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Herramientas cuyo responsable actual es este trabajador.',
          style: TextStyle(fontSize: 13, color: AppColors.muted),
        ),
        const SizedBox(height: 12),
        if (_herramientas.isEmpty)
          const MensajeVacio(
            icono: Icons.handyman_outlined,
            titulo: 'Sin herramientas asignadas',
            mensaje: 'Este trabajador no tiene herramientas a su cargo.',
          )
        else
          for (final vista in _herramientas)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: HerramientaCard(
                vista: vista,
                onTap: () => _abrirHerramienta(vista),
              ),
            ),
        const SizedBox(height: 20),
        Row(
          children: <Widget>[
            const Expanded(
              child: Text(
                'Historial',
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
          'Movimientos en los que este trabajador aparece como responsable.',
          style: TextStyle(fontSize: 13, color: AppColors.muted),
        ),
        const SizedBox(height: 12),
        if (_movimientos.isEmpty)
          const MensajeVacio(
            icono: Icons.receipt_long_outlined,
            titulo: 'Sin movimientos',
            mensaje: 'Todavía no hay movimientos registrados para este trabajador.',
          )
        else
          for (final movimiento in _movimientos)
            MovimientoTile(movimiento: movimiento, mostrarHerramienta: true),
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
        title: const Text('Trabajador'),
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
                          : (_error != null && _vista == null
                              ? MensajeError(
                                  mensaje: _error!,
                                  onReintentar: _cargar,
                                )
                              : _contenido()),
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
