import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../state/sesion_controller.dart';

/// Primer arranque: con la base vacia se crea la cuenta de administrador.
class ConfiguracionInicialScreen extends StatefulWidget {
  const ConfiguracionInicialScreen({super.key, required this.controlador});

  final SesionController controlador;

  @override
  State<ConfiguracionInicialScreen> createState() =>
      _ConfiguracionInicialScreenState();
}

class _ConfiguracionInicialScreenState
    extends State<ConfiguracionInicialScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nombre = TextEditingController();
  final TextEditingController _correo = TextEditingController();
  final TextEditingController _contrasena = TextEditingController();

  @override
  void dispose() {
    _nombre.dispose();
    _correo.dispose();
    _contrasena.dispose();
    super.dispose();
  }

  Future<void> _crear() async {
    if (widget.controlador.procesando) return;
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final creado = await widget.controlador.crearAdministradorInicial(
      nombre: _nombre.text.trim(),
      correo: _correo.text.trim(),
      contrasena: _contrasena.text,
    );
    if (!creado && mounted && widget.controlador.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.controlador.error!)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final controlador = widget.controlador;
    final procesando = controlador.procesando;

    return Scaffold(
      backgroundColor: AppColors.navy,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Container(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const Text(
                        'Configuración inicial',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Crea la cuenta de administrador para empezar a registrar tus datos.',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.muted,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 24),
                      TextFormField(
                        controller: _nombre,
                        enabled: !procesando,
                        textInputAction: TextInputAction.next,
                        validator: (valor) => (valor == null || valor.trim().isEmpty)
                            ? 'Escribe tu nombre.'
                            : null,
                        decoration: campoDecoracion(
                          etiqueta: 'Nombre completo',
                          icono: Icons.person_outline_rounded,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _correo,
                        enabled: !procesando,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autocorrect: false,
                        validator: (valor) {
                          final texto = valor?.trim() ?? '';
                          if (texto.isEmpty) {
                            return 'Escribe tu correo electrónico.';
                          }
                          if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                              .hasMatch(texto)) {
                            return 'Escribe un correo válido.';
                          }
                          return null;
                        },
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
                        obscureText: true,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _crear(),
                        validator: (valor) => (valor == null || valor.length < 8)
                            ? 'Usa al menos 8 caracteres.'
                            : null,
                        decoration: campoDecoracion(
                          etiqueta: 'Contraseña',
                          icono: Icons.lock_outline_rounded,
                        ),
                      ),
                      if (controlador.error != null) ...<Widget>[
                        const SizedBox(height: 16),
                        Text(
                          controlador.error!,
                          style: const TextStyle(
                            color: AppColors.danger,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 22),
                      FilledButton(
                        onPressed: procesando ? null : _crear,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.navy,
                          foregroundColor: Colors.white,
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
                            : const Text('Crear cuenta y entrar'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
