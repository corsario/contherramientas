import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/database/app_database.dart';
import '../../data/models/enums.dart';
import '../../data/models/modelos.dart';
import '../../data/models/vistas.dart';
import '../../data/repositories/almacen_repository.dart';
import '../../data/repositories/datos_exception.dart';
import '../../data/repositories/herramientas_repository.dart';
import '../../data/repositories/obras_repository.dart';
import '../../data/repositories/trabajadores_repository.dart';
import '../../domain/permisos.dart';
import '../../state/sesion_controller.dart';
import '../../widgets/comunes.dart';

class SalidaFormScreen extends StatefulWidget {
  const SalidaFormScreen({
    super.key,
    required this.baseDatos,
    required this.controlador,
  });

  final AppDatabase baseDatos;
  final SesionController controlador;

  @override
  State<SalidaFormScreen> createState() => _SalidaFormScreenState();
}

class _SalidaFormScreenState extends State<SalidaFormScreen> {
  late final AlmacenRepository _repo = AlmacenRepository(widget.baseDatos);
  late final HerramientasRepository _herramientasRepo =
      HerramientasRepository(widget.baseDatos);
  late final ObrasRepository _obrasRepo = ObrasRepository(widget.baseDatos);
  late final TrabajadoresRepository _trabajadoresRepo =
      TrabajadoresRepository(widget.baseDatos);

  List<HerramientaVista> _herramientas = <HerramientaVista>[];
  List<Obra> _obras = <Obra>[];
  List<TrabajadorVista> _trabajadores = <TrabajadorVista>[];
  bool _cargando = true;
  bool _guardando = false;
  String? _errorGeneral;

  int? _herramientaId;
  int? _obraId;
  int? _trabajadorId;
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
        estado: EstadoHerramienta.disponible,
      );
      final obras = await _obrasRepo.listar(estado: EstadoObra.activa, activa: true);
      final trabajadores = await _trabajadoresRepo.listar(activo: true);
      if (!mounted) return;
      setState(() {
        _herramientas = herramientas;
        _obras = obras;
        _trabajadores = trabajadores;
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

  List<TrabajadorVista> _trabajadoresDeObra(int? obraId) {
    if (obraId == null) return <TrabajadorVista>[];
    return _trabajadores
        .where((vista) => vista.trabajador.obraAsignadaId == obraId)
        .toList();
  }

  Future<void> _guardar() async {
    if (_guardando) return;
    if (_herramientaId == null ||
        _obraId == null ||
        _trabajadorId == null) {
      setState(() => _errorGeneral = 'Selecciona herramienta, obra y trabajador.');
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
      await _repo.salida(
        herramientaId: _herramientaId!,
        obraId: _obraId!,
        trabajadorId: _trabajadorId!,
        usuario: usuario,
        observaciones: _observaciones.text,
      );
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('Salida registrada.')),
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
        _errorGeneral = 'No se pudo registrar la salida.';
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
          title: const Text('Salida'),
        ),
        body: const Padding(
          padding: EdgeInsets.all(18),
          child: MensajeVacio(
            icono: Icons.lock_outline_rounded,
            titulo: 'Solo lectura',
            mensaje: 'Tu rol no permite registrar salidas.',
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
          title: const Text('Salida de herramienta'),
        ),
        body: const Center(
          child: CircularProgressIndicator(color: AppColors.orange),
        ),
      );
    }
    final trabajadoresObra = _trabajadoresDeObra(_obraId);
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        title: const Text('Salida de herramienta'),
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
                          titulo: 'Datos de la salida',
                          icono: Icons.logout_rounded,
                          hijos: <Widget>[
                            DropdownButtonFormField<int>(
                              initialValue: _herramientaId,
                              isExpanded: true,
                              decoration: campoDecoracion(
                                etiqueta: 'Herramienta disponible',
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
                            const SizedBox(height: 14),
                            DropdownButtonFormField<int>(
                              initialValue: _obraId,
                              isExpanded: true,
                              decoration: campoDecoracion(
                                etiqueta: 'Obra',
                                icono: Icons.apartment_outlined,
                              ),
                              items: <DropdownMenuItem<int>>[
                                for (final obra in _obras)
                                  DropdownMenuItem<int>(
                                    value: obra.id,
                                    child: Text(
                                      '${obra.codigo} · ${obra.nombre}',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                              ],
                              onChanged: _guardando
                                  ? null
                                  : (valor) {
                                      setState(() {
                                        _obraId = valor;
                                        _trabajadorId = null;
                                      });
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
                                for (final vista in trabajadoresObra)
                                  DropdownMenuItem<int>(
                                    value: vista.trabajador.id,
                                    child: Text(
                                      vista.trabajador.nombre,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                              ],
                              onChanged: _guardando
                                  ? null
                                  : (valor) =>
                                      setState(() => _trabajadorId = valor),
                            ),
                            if (_obraId != null && trabajadoresObra.isEmpty)
                              const Padding(
                                padding: EdgeInsets.only(top: 8),
                                child: Text(
                                  'No hay trabajadores activos asignados a esta obra.',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.danger,
                                  ),
                                ),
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
                          label: Text(_guardando ? 'Guardando…' : 'Registrar salida'),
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
