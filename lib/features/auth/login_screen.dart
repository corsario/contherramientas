import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../state/sesion_controller.dart';

/// Pantalla de inicio de sesion con correo y contraseña.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.controlador});

  final SesionController controlador;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _AccesoDemo {
  const _AccesoDemo({
    required this.rol,
    required this.correo,
    required this.contrasena,
    required this.icono,
    required this.color,
  });

  final String rol;
  final String correo;
  final String contrasena;
  final IconData icono;
  final Color color;
}

const List<_AccesoDemo> _accesosDemo = <_AccesoDemo>[
  _AccesoDemo(
    rol: 'Administrador',
    correo: 'admin@obrascontrol.app',
    contrasena: 'Admin123!',
    icono: Icons.admin_panel_settings_outlined,
    color: AppColors.orange,
  ),
  _AccesoDemo(
    rol: 'Almacenista',
    correo: 'almacen@obrascontrol.app',
    contrasena: 'Almacen123!',
    icono: Icons.warehouse_outlined,
    color: Color(0xFF4FA3D1),
  ),
  _AccesoDemo(
    rol: 'Consulta',
    correo: 'consulta@obrascontrol.app',
    contrasena: 'Consulta123!',
    icono: Icons.visibility_outlined,
    color: Color(0xFF7FBF9A),
  ),
];

class _LoginScreenState extends State<LoginScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _correo = TextEditingController();
  final TextEditingController _contrasena = TextEditingController();
  bool _mostrarContrasena = false;

  @override
  void dispose() {
    _correo.dispose();
    _contrasena.dispose();
    super.dispose();
  }

  String? _validarCorreo(String? valor) {
    final texto = valor?.trim() ?? '';
    if (texto.isEmpty) {
      return 'Escribe tu correo electrónico.';
    }
    final patron = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!patron.hasMatch(texto)) {
      return 'Escribe un correo válido.';
    }
    return null;
  }

  Future<void> _enviar() async {
    if (widget.controlador.procesando) return;
    FocusScope.of(context).unfocus();
    final valido = _formKey.currentState?.validate() ?? false;
    if (!valido) return;
    await widget.controlador.iniciarSesion(
      _correo.text.trim(),
      _contrasena.text,
    );
  }

  void _usarAcceso(_AccesoDemo acceso) {
    if (widget.controlador.procesando) return;
    _correo.text = acceso.correo;
    _contrasena.text = acceso.contrasena;
    widget.controlador.limpiarError();
    _enviar();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.navy,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final esAncho = constraints.maxWidth >= 960;
            return Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: esAncho ? 48 : 20,
                  vertical: 28,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: esAncho ? 1080 : 480),
                  child: esAncho
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: <Widget>[
                            Expanded(child: _marca(compacta: false)),
                            const SizedBox(width: 56),
                            SizedBox(width: 440, child: _formulario()),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            _marca(compacta: true),
                            const SizedBox(height: 24),
                            _formulario(),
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

  Widget _marca({required bool compacta}) {
    const logotipo = Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _LogoMarca(tamano: 52),
        SizedBox(width: 14),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'OBRAS CONTROL',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.5,
              ),
            ),
            Text(
              'Herramientas de obra',
              style: TextStyle(
                color: Color(0xFFB9C7D1),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ],
    );

    if (compacta) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          logotipo,
          const SizedBox(height: 22),
          const Text(
            'Todo tu inventario de obra, en un solo lugar.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.w800,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Base local SQLite · Funciona sin conexión · Roles y permisos',
            style: TextStyle(
              color: Color(0xFFB9C7D1),
              fontSize: 14,
              height: 1.4,
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: const <Widget>[
        logotipo,
        SizedBox(height: 44),
        Text(
          'Cada herramienta,\nen su lugar.',
          style: TextStyle(
            color: Colors.white,
            fontSize: 46,
            fontWeight: FontWeight.w800,
            height: 1.08,
            letterSpacing: -0.8,
          ),
        ),
        SizedBox(height: 18),
        Text(
          'Controla el inventario de todas tus obras, incluso donde no hay señal.',
          style: TextStyle(
            color: Color(0xFFC7D2DA),
            fontSize: 17,
            height: 1.5,
          ),
        ),
        SizedBox(height: 36),
        _Beneficio(
          icono: Icons.offline_bolt_outlined,
          titulo: 'Trabaja sin conexión',
          detalle: 'Los datos se guardan en el dispositivo con SQLite.',
        ),
        SizedBox(height: 18),
        _Beneficio(
          icono: Icons.admin_panel_settings_outlined,
          titulo: 'Roles claros',
          detalle: 'Administrador, almacenista y consulta.',
        ),
        SizedBox(height: 18),
        _Beneficio(
          icono: Icons.fact_check_outlined,
          titulo: 'Datos de ejemplo listos',
          detalle: 'Obras, herramientas, trabajadores y movimientos.',
        ),
      ],
    );
  }

  Widget _formulario() {
    final controlador = widget.controlador;
    final procesando = controlador.procesando;

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 30,
            offset: Offset(0, 14),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const Text(
              'Inicia sesión',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Ingresa con tu correo y contraseña.',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.muted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _correo,
              enabled: !procesando,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autocorrect: false,
              enableSuggestions: false,
              autofillHints: const <String>[AutofillHints.email],
              onChanged: (_) => controlador.limpiarError(),
              validator: _validarCorreo,
              decoration: campoDecoracion(
                etiqueta: 'Correo electrónico',
                pista: 'nombre@empresa.com',
                icono: Icons.mail_outline_rounded,
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _contrasena,
              enabled: !procesando,
              obscureText: !_mostrarContrasena,
              textInputAction: TextInputAction.done,
              autofillHints: const <String>[AutofillHints.password],
              onChanged: (_) => controlador.limpiarError(),
              onFieldSubmitted: (_) => _enviar(),
              validator: (valor) =>
                  (valor == null || valor.isEmpty) ? 'Escribe tu contraseña.' : null,
              decoration: campoDecoracion(
                etiqueta: 'Contraseña',
                icono: Icons.lock_outline_rounded,
                sufijo: IconButton(
                  tooltip: _mostrarContrasena
                      ? 'Ocultar contraseña'
                      : 'Mostrar contraseña',
                  onPressed: () {
                    setState(() {
                      _mostrarContrasena = !_mostrarContrasena;
                    });
                  },
                  icon: Icon(
                    _mostrarContrasena
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: AppColors.muted,
                    size: 22,
                  ),
                ),
              ),
            ),
            if (controlador.error != null) ...<Widget>[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.dangerBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFF1C4BF)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Icon(
                      Icons.error_outline_rounded,
                      color: AppColors.danger,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        controlador.error!,
                        style: const TextStyle(
                          color: AppColors.danger,
                          fontSize: 13,
                          height: 1.35,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 22),
            FilledButton(
              onPressed: procesando ? null : _enviar,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.navy,
                foregroundColor: Colors.white,
                disabledBackgroundColor: const Color(0xFFB8C1C8),
                disabledForegroundColor: Colors.white,
                minimumSize: const Size.fromHeight(54),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: procesando
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: Colors.white,
                      ),
                    )
                  : const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(Icons.login_rounded, size: 21),
                        SizedBox(width: 10),
                        Text('Iniciar sesión'),
                      ],
                    ),
            ),
            const SizedBox(height: 24),
            const Row(
              children: <Widget>[
                Expanded(child: Divider(color: AppColors.border)),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    'ACCESOS DE EJEMPLO',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.muted,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                Expanded(child: Divider(color: AppColors.border)),
              ],
            ),
            const SizedBox(height: 14),
            for (final acceso in _accesosDemo)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _BotonAcceso(
                  acceso: acceso,
                  habilitado: !procesando,
                  onTap: () => _usarAcceso(acceso),
                ),
              ),
            const SizedBox(height: 8),
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(Icons.lock_outline_rounded, size: 14, color: AppColors.muted),
                SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Fase 1 · Base local SQLite · Funciona sin conexión',
                    style: TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LogoMarca extends StatelessWidget {
  const _LogoMarca({required this.tamano});

  final double tamano;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: tamano,
      height: tamano,
      decoration: BoxDecoration(
        color: AppColors.orange,
        borderRadius: BorderRadius.circular(tamano * 0.3),
      ),
      child: Icon(
        Icons.handyman_rounded,
        color: AppColors.navy,
        size: tamano * 0.54,
      ),
    );
  }
}

class _Beneficio extends StatelessWidget {
  const _Beneficio({
    required this.icono,
    required this.titulo,
    required this.detalle,
  });

  final IconData icono;
  final String titulo;
  final String detalle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: const Color(0x26F28C28),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icono, color: AppColors.orange, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                titulo,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                detalle,
                style: const TextStyle(
                  color: Color(0xFFB9C7D1),
                  fontSize: 13,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BotonAcceso extends StatelessWidget {
  const _BotonAcceso({
    required this.acceso,
    required this.habilitado,
    required this.onTap,
  });

  final _AccesoDemo acceso;
  final bool habilitado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF7F4EF),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: habilitado ? onTap : null,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: acceso.color.withAlpha(38),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(acceso.icono, color: AppColors.navy, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      acceso.rol,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      acceso.correo,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_rounded,
                size: 18,
                color: AppColors.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
