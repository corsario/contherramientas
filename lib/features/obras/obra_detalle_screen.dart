import 'package:flutter/material.dart';

import '../../core/formato.dart';
import '../../core/theme.dart';
import '../../data/database/app_database.dart';
import '../../data/models/enums.dart';
import '../../data/models/modelos.dart';
import '../../data/models/vistas.dart';
import '../../data/repositories/datos_exception.dart';
import '../../data/repositories/herramientas_repository.dart';
import '../../data/repositories/obras_repository.dart';
import '../../domain/permisos.dart';
import '../../state/sesion_controller.dart';
import '../../widgets/comunes.dart';
import '../herramientas/herramienta_detalle_screen.dart';
import '../herramientas/widgets/herramienta_card.dart';
import 'obra_form_screen.dart';

/// Detalle de una obra con su inventario actual de herramientas.
class ObraDetalleScreen extends StatefulWidget {
  const ObraDetalleScreen({
    super.key,
    required this.baseDatos,
    required this.controlador,
    required this.obraId,
  });

  final AppDatabase baseDatos;
  final SesionController controlador;
  final int obraId;

  @override
  State<ObraDetalleScreen> createState() => _ObraDetalleScreenState();
}

class _ObraDetalleScreenState extends State<ObraDetalleScreen> {
  late final ObrasRepository _obras = ObrasRepository(widget.baseDatos);
  late final HerramientasRepository _herramientas =
      HerramientasRepository(widget.baseDatos);
  Obra? _obra;
  List<HerramientaVista> _inventario = <HerramientaVista>[];
  bool _cargando = true;
  bool _procesando = false;
  String? _error;

  bool get _puedeGestionar =>
      widget.controlador.puede(Permiso.gestionarObras);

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
      final obra = await _obras.obtener(widget.obraId);
      if (obra == null) {
        if (!mounted) return;
        setState(() {
          _cargando = false;
          _error = 'La obra ya no existe.';
        });
        return;
      }
      final inventario = await _herramientas.listar(
        ubicacionTipo: UbicacionTipo.obra,
        ubicacionId: widget.obraId,
      );
      if (!mounted) return;
      setState(() {
        _obra = obra;
        _inventario = inventario;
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
        _error = 'No se pudo cargar la obra.';
      });
    }
  }

  Future<void> _editar() async {
    final obra = _obra;
    if (obra == null) return;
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

  Future<void> _cambiarActivo() async {
    final obra = _obra;
    final usuario = widget.controlador.usuario;
    if (obra == null || usuario == null || _procesando) return;
    final desactivar = obra.activo;
    final mensaje = desactivar
        ? (_inventario.isEmpty
            ? 'La obra quedará inactiva. No se eliminará ningún dato.'
            : 'La obra quedará inactiva. Su inventario actual tiene '
                '${_inventario.length} herramienta'
                '${_inventario.length == 1 ? '' : 's'} y se conservará completo.')
        : 'La obra volverá a estar activa para nuevas operaciones.';
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(desactivar ? '¿Desactivar obra?' : '¿Reactivar obra?'),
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
      await _obras.cambiarActivo(obra.id, !desactivar, usuario);
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            desactivar ? 'Obra desactivada.' : 'Obra reactivada.',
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
        const SnackBar(content: Text('No se pudo actualizar la obra.')),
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
    final obra = _obra;
    if (obra == null) {
      return MensajeError(
        mensaje: _error ?? 'No se pudo cargar la obra.',
        onReintentar: _cargar,
      );
    }
    final porEstado = <EstadoHerramienta, int>{};
    for (final vista in _inventario) {
      final estado = vista.herramienta.estado;
      porEstado[estado] = (porEstado[estado] ?? 0) + 1;
    }
    final direccion = obra.direccion.trim();
    final responsable = obra.responsable.trim();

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
                obra.codigo,
                style: const TextStyle(
                  color: AppColors.orange,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                obra.nombre,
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
                    obra.estado.etiqueta,
                    color: colorEstadoObra(obra.estado),
                  ),
                  Insignia(
                    obra.activo ? 'Activa' : 'Inactiva',
                    color: obra.activo ? AppColors.success : AppColors.muted,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (!_puedeGestionar)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: AvisoInfo(
              texto:
                  'Tu rol permite consultar. Solo el administrador puede editar o desactivar la obra.',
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
                      obra.activo
                          ? Icons.power_settings_new_rounded
                          : Icons.restart_alt_rounded,
                    ),
                    label: Text(obra.activo ? 'Desactivar' : 'Reactivar'),
                  ),
                ),
              ],
            ),
          ),
        BloqueFormulario(
          titulo: 'Información de la obra',
          icono: Icons.info_outline_rounded,
          hijos: <Widget>[
            DatoLinea(
              etiqueta: 'Código',
              valor: obra.codigo,
              icono: Icons.tag_rounded,
            ),
            DatoLinea(
              etiqueta: 'Dirección',
              valor: direccion.isEmpty ? 'Sin dirección' : direccion,
              icono: Icons.place_outlined,
            ),
            DatoLinea(
              etiqueta: 'Responsable',
              valor: responsable.isEmpty ? 'Sin responsable' : responsable,
              icono: Icons.person_outline_rounded,
            ),
            DatoLinea(
              etiqueta: 'Estado',
              valor: obra.estado.etiqueta,
              icono: Icons.flag_outlined,
            ),
            DatoLinea(
              etiqueta: 'Vigencia',
              valor: obra.activo ? 'Activa' : 'Inactiva',
              icono: Icons.verified_outlined,
            ),
            DatoLinea(
              etiqueta: 'Fecha de inicio',
              valor: formatearFecha(obra.fechaInicio),
              icono: Icons.event_outlined,
            ),
            DatoLinea(
              etiqueta: 'Fecha de fin',
              valor: formatearFecha(obra.fechaFin),
              icono: Icons.event_available_outlined,
            ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          children: <Widget>[
            const Expanded(
              child: Text(
                'Inventario de la obra',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
            ),
            Text(
              '${_inventario.length} herramienta'
              '${_inventario.length == 1 ? '' : 's'}',
              style: const TextStyle(fontSize: 13, color: AppColors.muted),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Herramientas cuya ubicación actual es esta obra.',
          style: TextStyle(fontSize: 13, color: AppColors.muted),
        ),
        if (porEstado.isNotEmpty) ...<Widget>[
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              for (final entrada in porEstado.entries)
                Insignia(
                  '${entrada.key.etiqueta}: ${entrada.value}',
                  color: colorEstadoHerramienta(entrada.key),
                ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        if (_inventario.isEmpty)
          const MensajeVacio(
            icono: Icons.inventory_2_outlined,
            titulo: 'Obra sin herramientas',
            mensaje:
                'No hay herramientas ubicadas en esta obra en este momento.',
          )
        else
          for (final vista in _inventario)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: HerramientaCard(
                vista: vista,
                mostrarUbicacion: false,
                onTap: () => _abrirHerramienta(vista),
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
        title: const Text('Obra'),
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
                              padding: EdgeInsets.symmetric(vertical: 80),
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: AppColors.orange,
                                ),
                              ),
                            )
                          : (_error != null && _obra == null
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
