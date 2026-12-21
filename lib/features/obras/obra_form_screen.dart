import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/database/app_database.dart';
import '../../data/models/entradas.dart';
import '../../data/models/enums.dart';
import '../../data/models/modelos.dart';
import '../../data/repositories/datos_exception.dart';
import '../../data/repositories/obras_repository.dart';
import '../../domain/permisos.dart';
import '../../state/sesion_controller.dart';
import '../../widgets/campo_fecha.dart';
import '../../widgets/comunes.dart';

/// Formulario para crear o editar una obra.
class ObraFormScreen extends StatefulWidget {
  const ObraFormScreen({
    super.key,
    required this.baseDatos,
    required this.controlador,
    this.obra,
  });

  final AppDatabase baseDatos;
  final SesionController controlador;
  final Obra? obra;

  @override
  State<ObraFormScreen> createState() => _ObraFormScreenState();
}

class _ObraFormScreenState extends State<ObraFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final ObrasRepository _repo = ObrasRepository(widget.baseDatos);
  late final TextEditingController _nombre;
  late final TextEditingController _codigo;
  late final TextEditingController _direccion;
  late final TextEditingController _responsable;
  late EstadoObra _estado;
  DateTime? _fechaInicio;
  DateTime? _fechaFin;
  String? _errorFecha;
  String? _errorGeneral;
  bool _guardando = false;

  bool get _esEdicion => widget.obra != null;
  bool get _puedeGestionar =>
      widget.controlador.puede(Permiso.gestionarObras);

  @override
  void initState() {
    super.initState();
    final obra = widget.obra;
    _nombre = TextEditingController(text: obra?.nombre ?? '');
    _codigo = TextEditingController(text: obra?.codigo ?? '');
    _direccion = TextEditingController(text: obra?.direccion ?? '');
    _responsable = TextEditingController(text: obra?.responsable ?? '');
    _estado = obra?.estado ?? EstadoObra.activa;
    _fechaInicio = obra?.fechaInicio;
    _fechaFin = obra?.fechaFin;
  }

  @override
  void dispose() {
    _nombre.dispose();
    _codigo.dispose();
    _direccion.dispose();
    _responsable.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (_guardando) return;
    final valido = _formKey.currentState?.validate() ?? false;
    String? errorFecha;
    if (_fechaInicio != null &&
        _fechaFin != null &&
        _fechaFin!.isBefore(_fechaInicio!)) {
      errorFecha = 'La fecha de fin no puede ser anterior a la fecha de inicio.';
    }
    setState(() {
      _errorFecha = errorFecha;
      _errorGeneral = null;
    });
    if (!valido || errorFecha != null) return;

    final usuario = widget.controlador.usuario;
    if (usuario == null) return;

    setState(() => _guardando = true);
    final datos = DatosObra(
      nombre: _nombre.text,
      codigo: _codigo.text,
      direccion: _direccion.text,
      responsable: _responsable.text,
      fechaInicio: _fechaInicio,
      fechaFin: _fechaFin,
      estado: _estado,
    );
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      if (_esEdicion) {
        await _repo.actualizar(widget.obra!.id, datos, usuario);
      } else {
        await _repo.crear(datos, usuario);
      }
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(_esEdicion ? 'Obra actualizada.' : 'Obra creada.'),
        ),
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
        _errorGeneral = 'No se pudo guardar la obra. Intenta de nuevo.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_puedeGestionar) {
      return Scaffold(
        backgroundColor: AppColors.surface,
        appBar: AppBar(
          backgroundColor: AppColors.navy,
          foregroundColor: Colors.white,
          title: const Text('Obra'),
        ),
        body: const Padding(
          padding: EdgeInsets.all(18),
          child: MensajeVacio(
            icono: Icons.lock_outline_rounded,
            titulo: 'Solo lectura',
            mensaje: 'Tu rol no permite crear ni editar obras.',
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        title: Text(_esEdicion ? 'Editar obra' : 'Nueva obra'),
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
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          if (_errorGeneral != null)
                            ErrorEnLinea(_errorGeneral!),
                          BloqueFormulario(
                            titulo: 'Datos de la obra',
                            icono: Icons.apartment_rounded,
                            hijos: <Widget>[
                              TextFormField(
                                controller: _nombre,
                                enabled: !_guardando,
                                textCapitalization: TextCapitalization.sentences,
                                textInputAction: TextInputAction.next,
                                validator: (valor) {
                                  if ((valor?.trim() ?? '').isEmpty) {
                                    return 'Escribe el nombre de la obra.';
                                  }
                                  return null;
                                },
                                decoration: campoDecoracion(
                                  etiqueta: 'Nombre de la obra',
                                  pista: 'Ej.: Residencial Los Álamos',
                                  icono: Icons.apartment_outlined,
                                ),
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _codigo,
                                enabled: !_guardando,
                                textCapitalization:
                                    TextCapitalization.characters,
                                textInputAction: TextInputAction.next,
                                validator: (valor) {
                                  if ((valor?.trim() ?? '').isEmpty) {
                                    return 'Escribe el código de la obra.';
                                  }
                                  return null;
                                },
                                decoration: campoDecoracion(
                                  etiqueta: 'Código único',
                                  pista: 'Ej.: OB-004',
                                  icono: Icons.tag_rounded,
                                  textoAyuda:
                                      'Se guarda en mayúsculas y no se puede repetir.',
                                ),
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _direccion,
                                enabled: !_guardando,
                                textCapitalization: TextCapitalization.sentences,
                                textInputAction: TextInputAction.next,
                                decoration: campoDecoracion(
                                  etiqueta: 'Dirección (opcional)',
                                  icono: Icons.place_outlined,
                                ),
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _responsable,
                                enabled: !_guardando,
                                textCapitalization: TextCapitalization.words,
                                textInputAction: TextInputAction.next,
                                decoration: campoDecoracion(
                                  etiqueta: 'Responsable (opcional)',
                                  pista: 'Ingeniero o arquitecto a cargo',
                                  icono: Icons.person_outline_rounded,
                                ),
                              ),
                              const SizedBox(height: 14),
                              DropdownButtonFormField<EstadoObra>(
                                initialValue: _estado,
                                isExpanded: true,
                                decoration: campoDecoracion(
                                  etiqueta: 'Estado de la obra',
                                  icono: Icons.flag_outlined,
                                ),
                                items: <DropdownMenuItem<EstadoObra>>[
                                  for (final estado in EstadoObra.values)
                                    DropdownMenuItem<EstadoObra>(
                                      value: estado,
                                      child: Text(estado.etiqueta),
                                    ),
                                ],
                                onChanged: _guardando
                                    ? null
                                    : (valor) {
                                        if (valor != null) {
                                          setState(() => _estado = valor);
                                        }
                                      },
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          BloqueFormulario(
                            titulo: 'Fechas',
                            icono: Icons.event_outlined,
                            hijos: <Widget>[
                              CampoFecha(
                                etiqueta: 'Fecha de inicio (opcional)',
                                valor: _fechaInicio,
                                onCambiar: _guardando
                                    ? (_) {}
                                    : (valor) {
                                        setState(() {
                                          _fechaInicio = valor;
                                          _errorFecha = null;
                                        });
                                      },
                              ),
                              const SizedBox(height: 14),
                              CampoFecha(
                                etiqueta: 'Fecha de fin (opcional)',
                                valor: _fechaFin,
                                errorTexto: _errorFecha,
                                onCambiar: _guardando
                                    ? (_) {}
                                    : (valor) {
                                        setState(() {
                                          _fechaFin = valor;
                                          _errorFecha = null;
                                        });
                                      },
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
                              _guardando
                                  ? 'Guardando…'
                                  : (_esEdicion
                                      ? 'Guardar cambios'
                                      : 'Crear obra'),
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
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
