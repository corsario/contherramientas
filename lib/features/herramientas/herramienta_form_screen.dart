import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/formato.dart';
import '../../core/theme.dart';
import '../../data/database/app_database.dart';
import '../../data/models/entradas.dart';
import '../../data/models/enums.dart';
import '../../data/models/modelos.dart';
import '../../data/models/vistas.dart';
import '../../data/repositories/datos_exception.dart';
import '../../data/repositories/herramientas_repository.dart';
import '../../data/repositories/obras_repository.dart';
import '../../data/repositories/trabajadores_repository.dart';
import '../../domain/permisos.dart';
import '../../state/sesion_controller.dart';
import '../../widgets/campo_fecha.dart';
import '../../widgets/campo_foto.dart';
import '../../widgets/comunes.dart';

/// Formulario para registrar o editar una herramienta.
class HerramientaFormScreen extends StatefulWidget {
  const HerramientaFormScreen({
    super.key,
    required this.baseDatos,
    required this.controlador,
    this.herramienta,
  });

  final AppDatabase baseDatos;
  final SesionController controlador;
  final Herramienta? herramienta;

  @override
  State<HerramientaFormScreen> createState() => _HerramientaFormScreenState();
}

class _HerramientaFormScreenState extends State<HerramientaFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final HerramientasRepository _repo =
      HerramientasRepository(widget.baseDatos);
  late final ObrasRepository _obrasRepo = ObrasRepository(widget.baseDatos);
  late final TrabajadoresRepository _trabajadoresRepo =
      TrabajadoresRepository(widget.baseDatos);

  late final TextEditingController _codigo;
  late final TextEditingController _nombre;
  late final TextEditingController _marca;
  late final TextEditingController _modelo;
  late final TextEditingController _numeroSerie;
  late final TextEditingController _valorCompra;
  late final TextEditingController _cantidad;
  late final TextEditingController _observaciones;

  late CategoriaHerramienta _categoria;
  late EstadoHerramienta _estado;
  late UbicacionTipo _ubicacionTipo;
  late bool _esPorCantidad;
  int? _obraId;
  int? _trabajadorId;
  DateTime? _fechaCompra;
  String? _fotoRuta;

  List<Obra> _obras = <Obra>[];
  List<TrabajadorVista> _trabajadores = <TrabajadorVista>[];
  bool _cargandoCatalogos = true;
  bool _guardando = false;
  String? _errorGeneral;
  String? _errorObra;
  String? _errorTrabajador;

  bool get _esEdicion => widget.herramienta != null;
  bool get _puedeGestionar =>
      widget.controlador.puede(Permiso.gestionarHerramientas);

  @override
  void initState() {
    super.initState();
    final h = widget.herramienta;
    _codigo = TextEditingController(text: h?.codigo ?? '');
    _nombre = TextEditingController(text: h?.nombre ?? '');
    _marca = TextEditingController(text: h?.marca ?? '');
    _modelo = TextEditingController(text: h?.modelo ?? '');
    _numeroSerie = TextEditingController(text: h?.numeroSerie ?? '');
    _valorCompra = TextEditingController(
      text: h == null || h.valorCompra == 0 ? '' : formatearNumero(h.valorCompra),
    );
    _cantidad = TextEditingController(text: h == null ? '1' : '${h.cantidad}');
    _observaciones = TextEditingController(text: h?.observaciones ?? '');
    _categoria = h?.categoria ?? CategoriaHerramienta.manual;
    _estado = h?.estado ?? EstadoHerramienta.disponible;
    _ubicacionTipo = h?.ubicacionTipo ?? UbicacionTipo.almacenCentral;
    _esPorCantidad = h?.esPorCantidad ?? false;
    _obraId = h?.ubicacionId;
    _trabajadorId = h?.trabajadorId;
    _fechaCompra = h?.fechaCompra;
    _fotoRuta = h?.fotoRuta;
    _cargarCatalogos();
  }

  @override
  void dispose() {
    _codigo.dispose();
    _nombre.dispose();
    _marca.dispose();
    _modelo.dispose();
    _numeroSerie.dispose();
    _valorCompra.dispose();
    _cantidad.dispose();
    _observaciones.dispose();
    super.dispose();
  }

  Future<void> _cargarCatalogos() async {
    try {
      final obras = await _obrasRepo.listar();
      final trabajadores = await _trabajadoresRepo.listar();
      if (!mounted) return;
      setState(() {
        _obras = obras;
        _trabajadores = trabajadores;
        _cargandoCatalogos = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _cargandoCatalogos = false;
        _errorGeneral =
            'No se pudieron cargar las obras y los trabajadores.';
      });
    }
  }

  Future<void> _guardar() async {
    if (_guardando) return;
    final valido = _formKey.currentState?.validate() ?? false;
    String? errorObra;
    if (_ubicacionTipo == UbicacionTipo.obra && _obraId == null) {
      errorObra = 'Selecciona la obra donde está la herramienta.';
    }
    String? errorTrabajador;
    if (_estado == EstadoHerramienta.asignada && _trabajadorId == null) {
      errorTrabajador = 'Selecciona el trabajador responsable.';
    }
    setState(() {
      _errorObra = errorObra;
      _errorTrabajador = errorTrabajador;
      _errorGeneral = null;
    });
    if (!valido || errorObra != null || errorTrabajador != null) return;

    final usuario = widget.controlador.usuario;
    if (usuario == null) return;

    final valor = parsearDecimal(_valorCompra.text) ?? 0;
    final cantidad = _esPorCantidad
        ? (int.tryParse(_cantidad.text.trim()) ?? 0)
        : 1;

    setState(() => _guardando = true);
    final datos = DatosHerramienta(
      codigo: _codigo.text,
      nombre: _nombre.text,
      categoria: _categoria,
      marca: _marca.text,
      modelo: _modelo.text,
      numeroSerie: _numeroSerie.text,
      fotoRuta: _fotoRuta,
      fechaCompra: _fechaCompra,
      valorCompra: valor,
      observaciones: _observaciones.text,
      esPorCantidad: _esPorCantidad,
      cantidad: cantidad,
      estado: _estado,
      ubicacionTipo: _ubicacionTipo,
      ubicacionId: _ubicacionTipo == UbicacionTipo.obra ? _obraId : null,
      trabajadorId:
          _estado == EstadoHerramienta.asignada ? _trabajadorId : null,
    );
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      if (_esEdicion) {
        final cambio = await _repo.actualizar(
          widget.herramienta!.id,
          datos,
          usuario,
        );
        if (!mounted) return;
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              cambio
                  ? 'Herramienta actualizada.'
                  : 'No hubo cambios que guardar.',
            ),
          ),
        );
      } else {
        await _repo.crear(datos, usuario);
        if (!mounted) return;
        messenger.showSnackBar(
          const SnackBar(content: Text('Herramienta registrada.')),
        );
      }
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
        _errorGeneral = 'No se pudo guardar la herramienta. Intenta de nuevo.';
      });
    }
  }

  List<DropdownMenuItem<int>> _itemsObras() {
    return <DropdownMenuItem<int>>[
      for (final obra in _obras)
        if (obra.estaOperativa || obra.id == _obraId)
          DropdownMenuItem<int>(
            value: obra.id,
            child: Text(
              '${obra.codigo} · ${obra.nombre}'
              '${obra.estaOperativa ? '' : ' (No activa)'}',
              overflow: TextOverflow.ellipsis,
            ),
          ),
    ];
  }

  List<DropdownMenuItem<int>> _itemsTrabajadores() {
    return <DropdownMenuItem<int>>[
      for (final vista in _trabajadores)
        if (vista.trabajador.activo || vista.trabajador.id == _trabajadorId)
          DropdownMenuItem<int>(
            value: vista.trabajador.id,
            child: Text(
              '${vista.trabajador.nombre}'
              '${vista.trabajador.activo ? '' : ' (Inactivo)'}',
              overflow: TextOverflow.ellipsis,
            ),
          ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    if (!_puedeGestionar) {
      return Scaffold(
        backgroundColor: AppColors.surface,
        appBar: AppBar(
          backgroundColor: AppColors.navy,
          foregroundColor: Colors.white,
          title: const Text('Herramienta'),
        ),
        body: const Padding(
          padding: EdgeInsets.all(18),
          child: MensajeVacio(
            icono: Icons.lock_outline_rounded,
            titulo: 'Solo lectura',
            mensaje: 'Tu rol no permite registrar ni editar herramientas.',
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
          title: Text(_esEdicion ? 'Editar herramienta' : 'Nueva herramienta'),
        ),
        body: const Center(
          child: CircularProgressIndicator(color: AppColors.orange),
        ),
      );
    }

    final itemsObras = _itemsObras();
    final itemsTrabajadores = _itemsTrabajadores();
    final obraSeleccionada =
        itemsObras.any((item) => item.value == _obraId) ? _obraId : null;
    final trabajadorSeleccionado =
        itemsTrabajadores.any((item) => item.value == _trabajadorId)
            ? _trabajadorId
            : null;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        title: Text(_esEdicion ? 'Editar herramienta' : 'Nueva herramienta'),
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
                            titulo: 'Identificación',
                            icono: Icons.handyman_rounded,
                            hijos: <Widget>[
                              TextFormField(
                                controller: _codigo,
                                enabled: !_guardando,
                                textCapitalization:
                                    TextCapitalization.characters,
                                textInputAction: TextInputAction.next,
                                validator: (valor) {
                                  if ((valor?.trim() ?? '').isEmpty) {
                                    return 'Escribe el código de la herramienta.';
                                  }
                                  return null;
                                },
                                decoration: campoDecoracion(
                                  etiqueta: 'Código único',
                                  pista: 'Ej.: HER-017',
                                  icono: Icons.tag_rounded,
                                  textoAyuda:
                                      'Se guarda en mayúsculas y no se puede repetir.',
                                ),
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _nombre,
                                enabled: !_guardando,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                textInputAction: TextInputAction.next,
                                validator: (valor) {
                                  if ((valor?.trim() ?? '').isEmpty) {
                                    return 'Escribe el nombre de la herramienta.';
                                  }
                                  return null;
                                },
                                decoration: campoDecoracion(
                                  etiqueta: 'Nombre',
                                  pista: 'Ej.: Taladro percutor',
                                  icono: Icons.inventory_2_outlined,
                                ),
                              ),
                              const SizedBox(height: 14),
                              DropdownButtonFormField<CategoriaHerramienta>(
                                initialValue: _categoria,
                                isExpanded: true,
                                decoration: campoDecoracion(
                                  etiqueta: 'Categoría',
                                  icono: Icons.category_outlined,
                                ),
                                items: <DropdownMenuItem<CategoriaHerramienta>>[
                                  for (final categoria
                                      in CategoriaHerramienta.values)
                                    DropdownMenuItem<CategoriaHerramienta>(
                                      value: categoria,
                                      child: Text(categoria.etiqueta),
                                    ),
                                ],
                                onChanged: _guardando
                                    ? null
                                    : (valor) {
                                        if (valor != null) {
                                          setState(() => _categoria = valor);
                                        }
                                      },
                              ),
                              const SizedBox(height: 6),
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: const Text(
                                  'Se controla por cantidad',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.ink,
                                  ),
                                ),
                                subtitle: const Text(
                                  'Lotes de guantes, cintas, conos u otros consumibles.',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.muted,
                                  ),
                                ),
                                value: _esPorCantidad,
                                onChanged: _guardando
                                    ? null
                                    : (valor) {
                                        setState(() => _esPorCantidad = valor);
                                      },
                              ),
                              if (_esPorCantidad) ...<Widget>[
                                const SizedBox(height: 8),
                                TextFormField(
                                  controller: _cantidad,
                                  enabled: !_guardando,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: <TextInputFormatter>[
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  validator: (valor) {
                                    final numero =
                                        int.tryParse((valor ?? '').trim());
                                    if (numero == null || numero < 1) {
                                      return 'Escribe una cantidad entera mayor que cero.';
                                    }
                                    return null;
                                  },
                                  decoration: campoDecoracion(
                                    etiqueta: 'Cantidad del lote',
                                    pista: 'Ej.: 50',
                                    icono: Icons.numbers_rounded,
                                    textoAyuda:
                                        'El lote se controla como una sola unidad de inventario.',
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 14),
                          BloqueFormulario(
                            titulo: 'Ubicación y estado',
                            icono: Icons.place_outlined,
                            hijos: <Widget>[
                              DropdownButtonFormField<EstadoHerramienta>(
                                initialValue: _estado,
                                isExpanded: true,
                                decoration: campoDecoracion(
                                  etiqueta: 'Estado',
                                  icono: Icons.flag_outlined,
                                ),
                                items: <DropdownMenuItem<EstadoHerramienta>>[
                                  for (final estado in EstadoHerramienta.values)
                                    DropdownMenuItem<EstadoHerramienta>(
                                      value: estado,
                                      child: Text(estado.etiqueta),
                                    ),
                                ],
                                onChanged: _guardando
                                    ? null
                                    : (valor) {
                                        if (valor == null) return;
                                        setState(() {
                                          _estado = valor;
                                          if (valor !=
                                              EstadoHerramienta.asignada) {
                                            _trabajadorId = null;
                                            _errorTrabajador = null;
                                          }
                                        });
                                      },
                              ),
                              const SizedBox(height: 14),
                              DropdownButtonFormField<UbicacionTipo>(
                                initialValue: _ubicacionTipo,
                                isExpanded: true,
                                decoration: campoDecoracion(
                                  etiqueta: 'Ubicación actual',
                                  icono: Icons.place_outlined,
                                ),
                                items: <DropdownMenuItem<UbicacionTipo>>[
                                  for (final tipo in UbicacionTipo.values)
                                    DropdownMenuItem<UbicacionTipo>(
                                      value: tipo,
                                      child: Text(
                                        tipo == UbicacionTipo.almacenCentral
                                            ? 'Almacén central'
                                            : 'En una obra',
                                      ),
                                    ),
                                ],
                                onChanged: _guardando
                                    ? null
                                    : (valor) {
                                        if (valor == null) return;
                                        setState(() {
                                          _ubicacionTipo = valor;
                                          if (valor != UbicacionTipo.obra) {
                                            _obraId = null;
                                            _errorObra = null;
                                          }
                                        });
                                      },
                              ),
                              if (_ubicacionTipo == UbicacionTipo.obra) ...<Widget>[
                                const SizedBox(height: 14),
                                DropdownButtonFormField<int>(
                                  key: ValueKey<int?>(obraSeleccionada),
                                  initialValue: obraSeleccionada,
                                  isExpanded: true,
                                  decoration: campoDecoracion(
                                    etiqueta: 'Obra',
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
                                if (itemsObras.isEmpty)
                                  const Padding(
                                    padding: EdgeInsets.only(top: 8),
                                    child: Text(
                                      'No hay obras activas disponibles.',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: AppColors.danger,
                                      ),
                                    ),
                                  ),
                              ],
                              if (_estado == EstadoHerramienta.asignada) ...<Widget>[
                                const SizedBox(height: 14),
                                DropdownButtonFormField<int>(
                                  key: ValueKey<int?>(trabajadorSeleccionado),
                                  initialValue: trabajadorSeleccionado,
                                  isExpanded: true,
                                  decoration: campoDecoracion(
                                    etiqueta: 'Trabajador responsable',
                                    icono: Icons.person_outline_rounded,
                                  ).copyWith(errorText: _errorTrabajador),
                                  items: itemsTrabajadores,
                                  onChanged: _guardando
                                      ? null
                                      : (valor) {
                                          setState(() {
                                            _trabajadorId = valor;
                                            _errorTrabajador = null;
                                          });
                                        },
                                ),
                                if (itemsTrabajadores.isEmpty)
                                  const Padding(
                                    padding: EdgeInsets.only(top: 8),
                                    child: Text(
                                      'No hay trabajadores activos disponibles.',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: AppColors.danger,
                                      ),
                                    ),
                                  ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 14),
                          BloqueFormulario(
                            titulo: 'Detalles',
                            icono: Icons.info_outline_rounded,
                            hijos: <Widget>[
                              TextFormField(
                                controller: _marca,
                                enabled: !_guardando,
                                textCapitalization: TextCapitalization.words,
                                textInputAction: TextInputAction.next,
                                decoration: campoDecoracion(
                                  etiqueta: 'Marca (opcional)',
                                  icono: Icons.sell_outlined,
                                ),
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _modelo,
                                enabled: !_guardando,
                                textInputAction: TextInputAction.next,
                                decoration: campoDecoracion(
                                  etiqueta: 'Modelo (opcional)',
                                  icono: Icons.memory_rounded,
                                ),
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _numeroSerie,
                                enabled: !_guardando,
                                textInputAction: TextInputAction.next,
                                decoration: campoDecoracion(
                                  etiqueta: 'Número de serie (opcional)',
                                  icono: Icons.qr_code_2_rounded,
                                ),
                              ),
                              const SizedBox(height: 14),
                              CampoFecha(
                                etiqueta: 'Fecha de compra (opcional)',
                                valor: _fechaCompra,
                                onCambiar: _guardando
                                    ? (_) {}
                                    : (valor) {
                                        setState(() => _fechaCompra = valor);
                                      },
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _valorCompra,
                                enabled: !_guardando,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                textInputAction: TextInputAction.next,
                                validator: (valor) {
                                  final texto = valor?.trim() ?? '';
                                  if (texto.isEmpty) return null;
                                  final numero = parsearDecimal(texto);
                                  if (numero == null) {
                                    return 'Escribe un número válido, por ejemplo 189,50.';
                                  }
                                  if (numero < 0) {
                                    return 'El valor no puede ser negativo.';
                                  }
                                  return null;
                                },
                                decoration: campoDecoracion(
                                  etiqueta: 'Valor de compra (opcional)',
                                  pista: 'Ej.: 189,50',
                                  icono: Icons.attach_money_rounded,
                                ),
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _observaciones,
                                enabled: !_guardando,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                minLines: 2,
                                maxLines: 4,
                                decoration: campoDecoracion(
                                  etiqueta: 'Observaciones (opcional)',
                                  icono: Icons.notes_rounded,
                                ),
                              ),
                              const SizedBox(height: 16),
                              CampoFoto(
                                ruta: _fotoRuta,
                                etiqueta: 'Foto de la herramienta',
                                carpeta: 'herramientas',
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
                                      : 'Registrar herramienta'),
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
