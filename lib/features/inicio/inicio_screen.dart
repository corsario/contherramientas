import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/database/app_database.dart';
import '../../data/models/enums.dart';
import '../../data/models/modelos.dart';
import '../../domain/permisos.dart';
import '../../state/sesion_controller.dart';
import '../almacen/almacen_screen.dart';
import '../codigos/escaneo_screen.dart';
import '../configuracion/configuracion_screen.dart';
import '../herramientas/herramientas_screen.dart';
import '../obras/obras_screen.dart';
import '../reportes/reportes_screen.dart';
import '../trabajadores/trabajadores_screen.dart';
import '../traslados/traslados_screen.dart';

/// Pantalla de inicio: confirma la sesion, el rol y la base local, y da
/// acceso a los modulos que ya estan disponibles.
class InicioScreen extends StatelessWidget {
  const InicioScreen({super.key, required this.controlador});

  final SesionController controlador;

  Future<void> _confirmarCierre(BuildContext context) async {
    final cerrar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('¿Cerrar sesión?'),
        content: const Text(
          'Tendrás que ingresar de nuevo con tu correo y contraseña.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
    if (cerrar == true) {
      await controlador.cerrarSesion();
    }
  }

  Future<void> _abrirObras(BuildContext context) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ObrasScreen(
          baseDatos: AppDatabase.instance,
          controlador: controlador,
        ),
      ),
    );
    await controlador.refrescarResumen();
  }

  Future<void> _abrirHerramientas(BuildContext context) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => HerramientasScreen(
          baseDatos: AppDatabase.instance,
          controlador: controlador,
        ),
      ),
    );
    await controlador.refrescarResumen();
  }

  Future<void> _abrirTrabajadores(BuildContext context) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => TrabajadoresScreen(
          baseDatos: AppDatabase.instance,
          controlador: controlador,
        ),
      ),
    );
    await controlador.refrescarResumen();
  }

  Future<void> _abrirAlmacen(BuildContext context) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => AlmacenScreen(
          baseDatos: AppDatabase.instance,
          controlador: controlador,
        ),
      ),
    );
    await controlador.refrescarResumen();
  }

  Future<void> _abrirTraslados(BuildContext context) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => TrasladosScreen(
          baseDatos: AppDatabase.instance,
          controlador: controlador,
        ),
      ),
    );
    await controlador.refrescarResumen();
  }

  Future<void> _abrirReportes(BuildContext context) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ReportesScreen(
          baseDatos: AppDatabase.instance,
          controlador: controlador,
        ),
      ),
    );
    await controlador.refrescarResumen();
  }

  Future<void> _abrirConfiguracion(BuildContext context) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ConfiguracionScreen(
          baseDatos: AppDatabase.instance,
          controlador: controlador,
        ),
      ),
    );
    await controlador.refrescarResumen();
  }

  Future<void> _abrirEscaneo(BuildContext context) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => EscaneoScreen(
          baseDatos: AppDatabase.instance,
          controlador: controlador,
        ),
      ),
    );
    await controlador.refrescarResumen();
  }

  @override
  Widget build(BuildContext context) {
    final usuario = controlador.usuario;
    if (usuario == null) return const SizedBox.shrink();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 16,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.orange,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.handyman_rounded,
                color: AppColors.navy,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            const Flexible(
              child: Text(
                'Obras Control',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ],
        ),
        actions: <Widget>[
          IconButton(
            tooltip: 'Cerrar sesión',
            onPressed: () => _confirmarCierre(context),
            icon: const Icon(Icons.logout_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final ancho = constraints.maxWidth;
            final columnasResumen = ancho >= 820 ? 4 : 2;
            final columnasModulos = ancho >= 820 ? 3 : (ancho >= 560 ? 2 : 1);
            final margen = ancho >= 700 ? 32.0 : 18.0;

            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(margen, 20, margen, 32),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1040),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      _TarjetaBienvenida(usuario: usuario),
                      const SizedBox(height: 22),
                      const _TituloSeccion(
                        titulo: 'Base local',
                        subtitulo: 'Registros de ejemplo cargados en SQLite',
                      ),
                      const SizedBox(height: 10),
                      _ResumenTablas(
                        resumen: controlador.resumenBase,
                        columnas: columnasResumen,
                      ),
                      const SizedBox(height: 22),
                      _TarjetaPermisos(rol: usuario.rol),
                      const SizedBox(height: 22),
                      const _TarjetaFase1(),
                      const SizedBox(height: 14),
                      const _TarjetaFase2(),
                      const SizedBox(height: 24),
                      const _TituloSeccion(
                        titulo: 'Módulos',
                        subtitulo:
                            'Obras, Herramientas y Trabajadores disponibles',
                      ),
                      const SizedBox(height: 10),
                      _Modulos(
                        columnas: columnasModulos,
                        items: <_ModuloItem>[
                          _ModuloItem(
                            'Obras',
                            Icons.apartment_rounded,
                            onTap: () => _abrirObras(context),
                          ),
                          _ModuloItem(
                            'Herramientas',
                            Icons.handyman_rounded,
                            onTap: () => _abrirHerramientas(context),
                          ),
                          _ModuloItem(
                            'Trabajadores',
                            Icons.groups_rounded,
                            onTap: () => _abrirTrabajadores(context),
                          ),
                          _ModuloItem(
                            'Almacén',
                            Icons.warehouse_rounded,
                            onTap: () => _abrirAlmacen(context),
                          ),
                          _ModuloItem(
                            'Traslados',
                            Icons.local_shipping_rounded,
                            onTap: () => _abrirTraslados(context),
                          ),
                          _ModuloItem(
                            'Reportes',
                            Icons.insert_chart_outlined_rounded,
                            onTap: () => _abrirReportes(context),
                          ),
                          _ModuloItem(
                            'Códigos',
                            Icons.qr_code_2_rounded,
                            onTap: () => _abrirEscaneo(context),
                          ),
                          _ModuloItem(
                            'Configuración',
                            Icons.settings_outlined,
                            onTap: () => _abrirConfiguracion(context),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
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

String _primerNombre(String nombre) {
  final partes = nombre.trim().split(RegExp(r'\s+'));
  return partes.isEmpty ? '' : partes.first;
}

class _TarjetaBienvenida extends StatelessWidget {
  const _TarjetaBienvenida({required this.usuario});

  final Usuario usuario;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: <Color>[AppColors.navy, AppColors.navySoft],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: <Widget>[
          CircleAvatar(
            radius: 28,
            backgroundColor: AppColors.orange,
            child: Text(
              _iniciales(usuario.nombre),
              style: const TextStyle(
                color: AppColors.navy,
                fontWeight: FontWeight.w800,
                fontSize: 20,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Hola, ${_primerNombre(usuario.nombre)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 7),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.orange,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const Icon(
                            Icons.verified_user_outlined,
                            size: 13,
                            color: AppColors.navy,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            usuario.rol.etiqueta,
                            style: const TextStyle(
                              color: AppColors.navy,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      usuario.correo,
                      style: const TextStyle(
                        color: Color(0xFFC7D2DA),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TituloSeccion extends StatelessWidget {
  const _TituloSeccion({required this.titulo, required this.subtitulo});

  final String titulo;
  final String subtitulo;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          titulo,
          style: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitulo,
          style: const TextStyle(fontSize: 13, color: AppColors.muted),
        ),
      ],
    );
  }
}

class _DatoTabla {
  const _DatoTabla({
    required this.clave,
    required this.etiqueta,
    required this.icono,
    required this.color,
  });

  final String clave;
  final String etiqueta;
  final IconData icono;
  final Color color;
}

const List<_DatoTabla> _datosTabla = <_DatoTabla>[
  _DatoTabla(
    clave: 'obras',
    etiqueta: 'Obras',
    icono: Icons.apartment_rounded,
    color: Color(0xFFE57B1E),
  ),
  _DatoTabla(
    clave: 'herramientas',
    etiqueta: 'Herramientas',
    icono: Icons.handyman_rounded,
    color: Color(0xFF2E7D5B),
  ),
  _DatoTabla(
    clave: 'trabajadores',
    etiqueta: 'Trabajadores',
    icono: Icons.groups_rounded,
    color: Color(0xFF2F6F9F),
  ),
  _DatoTabla(
    clave: 'usuarios',
    etiqueta: 'Usuarios',
    icono: Icons.manage_accounts_rounded,
    color: Color(0xFF7A4E9C),
  ),
  _DatoTabla(
    clave: 'movimientos',
    etiqueta: 'Movimientos',
    icono: Icons.receipt_long_rounded,
    color: Color(0xFFB05A2A),
  ),
  _DatoTabla(
    clave: 'traslados',
    etiqueta: 'Traslados',
    icono: Icons.local_shipping_rounded,
    color: Color(0xFF3C7F8C),
  ),
  _DatoTabla(
    clave: 'detalle_traslado',
    etiqueta: 'Detalle de traslados',
    icono: Icons.list_alt_rounded,
    color: Color(0xFF66707A),
  ),
];

class _ResumenTablas extends StatelessWidget {
  const _ResumenTablas({required this.resumen, required this.columnas});

  final Map<String, int> resumen;
  final int columnas;

  @override
  Widget build(BuildContext context) {
    const espacio = 12.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final anchoItem =
            (constraints.maxWidth - espacio * (columnas - 1)) / columnas;
        return Wrap(
          spacing: espacio,
          runSpacing: espacio,
          children: <Widget>[
            for (final dato in _datosTabla)
              SizedBox(
                width: anchoItem,
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: dato.color.withAlpha(28),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(dato.icono, color: dato.color, size: 18),
                          ),
                          const Spacer(),
                          Text(
                            '${resumen[dato.clave] ?? '—'}',
                            style: const TextStyle(
                              fontSize: 25,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                              height: 1,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        dato.etiqueta,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _TarjetaPermisos extends StatelessWidget {
  const _TarjetaPermisos({required this.rol});

  final Rol rol;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.infoBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.shield_outlined,
                  color: AppColors.navy,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Tu rol: ${rol.etiqueta}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      rol.descripcion,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.muted,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final permiso in rol.permisos)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.successBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(
                        Icons.check_circle_rounded,
                        size: 15,
                        color: AppColors.success,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        permiso.etiqueta,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TarjetaFase1 extends StatelessWidget {
  const _TarjetaFase1();

  static const List<String> _logros = <String>[
    'Base SQLite local con las 7 tablas y reglas de integridad.',
    'Inicio de sesión con correo y contraseña (PBKDF2 + sal).',
    'Roles administrador, almacenista y consulta con permisos definidos.',
    'Datos de ejemplo: 3 obras, 16 herramientas, 5 trabajadores y 3 traslados.',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.successBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.task_alt_rounded,
                  color: AppColors.success,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Fase 1 completada',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Base técnica lista para construir los módulos.',
                      style: TextStyle(fontSize: 13, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          for (final logro in _logros)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Icon(
                      Icons.check_circle_rounded,
                      size: 18,
                      color: AppColors.success,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      logro,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: AppColors.ink,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _TarjetaFase2 extends StatelessWidget {
  const _TarjetaFase2();

  static const List<String> _logros = <String>[
    'Obras: alta, edición, desactivación, inventario por obra y filtros.',
    'Herramientas: registro con foto, estados, ubicación, kardex y filtros.',
    'Trabajadores: alta, edición, desactivación, herramientas e historial.',
    'Pruebas de repositorios y formato, y README actualizado.',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.successBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.task_alt_rounded,
                  color: AppColors.success,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Fase 2 completada',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Módulos de Obras, Herramientas y Trabajadores disponibles.',
                      style: TextStyle(fontSize: 13, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          for (final logro in _logros)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Icon(
                      Icons.check_circle_rounded,
                      size: 18,
                      color: AppColors.success,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      logro,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: AppColors.ink,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ModuloItem {
  const _ModuloItem(this.nombre, this.icono, {this.onTap});

  final String nombre;
  final IconData icono;
  final VoidCallback? onTap;

  bool get disponible => onTap != null;
}

class _Modulos extends StatelessWidget {
  const _Modulos({required this.columnas, required this.items});

  final int columnas;
  final List<_ModuloItem> items;

  @override
  Widget build(BuildContext context) {
    const espacio = 12.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final anchoItem =
            (constraints.maxWidth - espacio * (columnas - 1)) / columnas;
        return Wrap(
          spacing: espacio,
          runSpacing: espacio,
          children: <Widget>[
            for (final modulo in items)
              SizedBox(
                width: anchoItem,
                child: modulo.disponible
                    ? _TarjetaModuloDisponible(modulo: modulo)
                    : _TarjetaModuloPendiente(modulo: modulo),
              ),
          ],
        );
      },
    );
  }
}

class _TarjetaModuloDisponible extends StatelessWidget {
  const _TarjetaModuloDisponible({required this.modulo});

  final _ModuloItem modulo;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: modulo.onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: <Widget>[
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.orange.withAlpha(28),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    modulo.icono,
                    size: 19,
                    color: AppColors.orangeDark,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    modulo.nombre,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.successBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'Disponible',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.success,
                    ),
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TarjetaModuloPendiente extends StatelessWidget {
  const _TarjetaModuloPendiente({required this.modulo});

  final _ModuloItem modulo;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF0ECE4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: <Widget>[
          Icon(modulo.icono, size: 20, color: AppColors.muted),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              modulo.nombre,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 8,
              vertical: 4,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: AppColors.border),
            ),
            child: const Text(
              'Pendiente',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
