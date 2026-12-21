import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/database/app_database.dart';
import '../../data/models/entradas.dart';
import '../../data/models/enums.dart';
import '../../data/models/modelos.dart';
import '../../data/repositories/datos_exception.dart';
import '../../data/repositories/obras_repository.dart';
import '../../data/repositories/trabajadores_repository.dart';
import '../../domain/permisos.dart';
import '../../state/sesion_controller.dart';
import '../../widgets/campo_foto.dart';
import '../../widgets/comunes.dart';

/// Formulario para registrar o editar un trabajador.
class TrabajadorFormScreen extends StatefulWidget {
  const TrabajadorFormScreen({
    super.key,
    required this.baseDatos,
    required this.controlador,
    this.trabajador,
  });

  final AppDatabase baseDatos;
  final SesionController controlador;
  final Trabajador? trabajador;

  @override
  State<TrabajadorFormScreen> createState() => _TrabajadorFormScreenState();
}

class _TrabajadorFormScreenState extends State<TrabajadorFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TrabajadoresRepository _repo =
      TrabajadoresRepository(widget.baseDatos);
  late final ObrasRepository _obrasRepo = ObrasRepository(widget.baseDatos);

  late final TextEditingController _nombre;
  late final TextEditingController _documento;
  late final TextEditingController _cargo;
  late final TextEditingController _telefono;

  List<Obra> _obras = <Obra>[];
  bool _cargandoCatalogos = true;
  bool _guardando = false;
  String? _errorGeneral;
  String? _errorObra;
  int? _obraId;
  String? _fotoRuta;
  bool _activo = true;

  bool get _esEdicion => widget.trabajador != null;
  bool get _puedeGestionar =>
      widget.controlador.puede(Permiso.gestionarTrabajadores);

  @override
  void initState() {
    super.initState();
    final t = widget.trabajador;
    _nombre = TextEditingController(text: t?.nombre ?? '');
    _documento = TextEditingController(text: t?.documentoIdentidad ?? '');
    _cargo = TextEditingController(text: t?.cargo ?? '');
    _telefono = TextEditingController(text: t?.telefono ?? '');
    _obraId = t?.obraAsignadaId;
    _fotoRuta = t?.fotoRuta;
    _activo = t?.activo ?? true;
    _cargarCatalogos();
  }

  @override
  void dispose() {
    _nombre.dispose();
    _documento.dispose();
    _cargo.dispose();
    _telefono.dispose();
    super.dispose();
  }

  Future<void> _cargarCatalogos() async {
    try {
      final obras = await _obrasRepo.listar();
      if (!mounted) return;
      setState(() {
        _obras = obras;
        _cargandoCatalogos = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _cargandoCatalogos = false;
        _errorGeneral = 'No se pudieron cargar las obras.';
      });
    }
  }

  List<DropdownMenuItem<int?>> _itemsObras() {
    final items = <DropdownMenuItem<int?>>[
      const DropdownMenuItem<int?>(value: null, child: Text('Sin obra asignada')),
    ];
    for (final obra in _obras) {
      if (obra.estaOperativa || obra.id == _obraId) {
        items.add(
          DropdownMenuItem<int?>(
            value: obra.id,
            child: Text(
              '${obra.codigo} · ${obra.nombre}'
              '${obra.estaOperativa ? '' : ' (No activa)'}',
              overflow: TextOverflow.ellipsis,
            ),
          ),
        );
      }
    }
    return items;
  }

  Future<void> _guardar() async {
    if (_guardando) return;
    final valido = _formKey.currentState?.validate() ?? false;
    String? errorObra;
    if (_obraId != null &&
        !_obras.any((obra) => obra.id == _obraId)) {
      errorObra = 'Selecciona una obra válida.';
    }
    setState(() {
      _errorObra = errorObra;
      _errorGeneral = null;
    });
    if (!valido || errorObra != null) return;

    final usuario = widget.controlador.usuario;
    if (usuario == null) return;

    setState(() => _guardando = true);
    final datos = DatosTrabajador(
      nombre: _nombre.text,
      documentoIdentidad: _documento.text,
      cargo: _cargo.text,
      telefono: _telefono.text,
      obraAsignadaId: _obraId,
      fotoRuta: _fotoRuta,
      activo: _activo,
    );
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      if (_esEdicion) {
        await _repo.actualizar(widget.trabajador!.id, datos, usuario);
      } else {
        await _repo.crear(datos, usuario);
      }
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            _esEdicion ? 'Trabajador actualizado.' : 'Trabajador registrado.',
          ),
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
        _errorGeneral = 'No se pudo guardar el trabajador. Intenta de nuevo.';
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
          title: const Text('Trabajador'),
        ),
        body: const Padding(
          padding: EdgeInsets.all(18),
          child: MensajeVacio(
            icono: Icons.lock_outline_rounded,
            titulo: 'Solo lectura',
            mensaje: 'Tu rol no permite registrar ni editar trabajadores.',
          ),
        ),
      );
    }

    if (_cargandoCatalogos) {
      return Scaffold(
        backgroundColor: AppColors.surface,
        appBar: AppBar(
          backgroundColor: AppColors.navy,
          foregroundColor: Colors.white,
          title: Text(_esEdicion ? 'Editar trabajador' : 'Nuevo trabajador'),
        ),
        body: const Center(
          child: CircularProgressIndicator(color: AppColors.orange),
        ),
      );
    }

    final itemsObras = _itemsObras();
    final obraSeleccionada =
        itemsObras.any((item) => item.value == _obraId) ? _obraId : null;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        title: Text(_esEdicion ? 'Editar trabajador' : 'Nuevo trabajador'),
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
                            titulo: 'Datos personales',
                            icono: Icons.person_outline_rounded,
                            hijos: <Widget>[
                              TextFormField(
                                controller: _nombre,
                                enabled: !_guardando,
                                textCapitalization: TextCapitalization.words,
                                textInputAction: TextInputAction.next,
                                validator: (valor) {
                                  if ((valor?.trim() ?? '').isEmpty) {
                                    return 'Escribe el nombre del trabajador.';
                                  }
                                  return null;
                                },
                                decoration: campoDecoracion(
                                  etiqueta: 'Nombre completo',
                                  pista: 'Ej.: Luis Ramírez',
                                  icono: Icons.person_outline_rounded,
                                ),
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _documento,
                                enabled: !_guardando,
                                textCapitalization:
                                    TextCapitalization.characters,
                                textInputAction: TextInputAction.next,
                                validator: (valor) {
                                  if ((valor?.trim() ?? '').isEmpty) {
                                    return 'Escribe el documento de identidad.';
                                  }
                                  return null;
                                },
                                decoration: campoDecoracion(
                                  etiqueta: 'Documento de identidad',
                                  pista: 'Ej.: V-14.582.301',
                                  icono: Icons.badge_outlined,
                                  textoAyuda:
                                      'Se guarda en mayúsculas y no se puede repetir.',
                                ),
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _cargo,
                                enabled: !_guardando,
                                textCapitalization: TextCapitalization.words,
                                textInputAction: TextInputAction.next,
                                decoration: campoDecoracion(
                                  etiqueta: 'Cargo (opcional)',
                                  pista: 'Ej.: Electricista',
                                  icono: Icons.work_outline_rounded,
                                ),
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _telefono,
                                enabled: !_guardando,
                                keyboardType: TextInputType.phone,
                                textInputAction: TextInputAction.next,
                                decoration: campoDecoracion(
                                  etiqueta: 'Teléfono (opcional)',
                                  pista: 'Ej.: +58 414-000-0000',
                                  icono: Icons.phone_outlined,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          BloqueFormulario(
                            titulo: 'Asignación',
                            icono: Icons.apartment_outlined,
                            hijos: <Widget>[
                              DropdownButtonFormField<int?>(
                                key: ValueKey<int?>(obraSeleccionada),
                                initialValue: obraSeleccionada,
                                isExpanded: true,
                                decoration: campoDecoracion(
                                  etiqueta: 'Obra asignada (opcional)',
                                  icono: Icons.apartment_outlined,
                                ).copyWith(errorText: _errorObra),
                                items: itemsObras,
                                onChanged: _guardando
                                    ? null
                                    : (valor) {
                                        setState(() {
                                          _obraId = valor;
                                          _errorObra = null;
                                        });
                                      },
                              ),
                              if (_esEdicion) ...<Widget>[
                                const SizedBox(height: 14),
                                SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: const Text(
                                    'Trabajador activo',
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                  subtitle: const Text(
                                    'Los inactivos no se pueden asignar a nuevas obras ni herramientas.',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.muted,
                                    ),
                                  ),
                                  value: _activo,
                                  onChanged: _guardando
                                      ? null
                                      : (valor) {
                                          setState(() => _activo = valor);
                                        },
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 14),
                          BloqueFormulario(
                            titulo: 'Foto',
                            icono: Icons.photo_camera_outlined,
                            hijos: <Widget>[
                              CampoFoto(
                                ruta: _fotoRuta,
                                etiqueta: 'Foto del trabajador',
                                carpeta: 'trabajadores',
                                onCambiar: _guardando
                                    ? (_) {}
                                    : (ruta) {
                                        setState(() => _fotoRuta = ruta);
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
                                      : 'Registrar trabajador'),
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
