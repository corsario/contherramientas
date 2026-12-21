import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/theme.dart';
import '../../data/database/app_database.dart';
import '../../data/repositories/herramientas_repository.dart';
import '../../state/sesion_controller.dart';
import '../../widgets/comunes.dart';
import '../herramientas/herramienta_detalle_screen.dart';

class EscaneoScreen extends StatefulWidget {
  const EscaneoScreen({
    super.key,
    required this.baseDatos,
    required this.controlador,
  });

  final AppDatabase baseDatos;
  final SesionController controlador;

  @override
  State<EscaneoScreen> createState() => _EscaneoScreenState();
}

class _EscaneoScreenState extends State<EscaneoScreen> {
  late final HerramientasRepository _repo =
      HerramientasRepository(widget.baseDatos);
  bool _procesando = false;
  String? _mensaje;

  Future<void> _alDetectar(BarcodeCapture capture) async {
    if (_procesando) return;
    final codigo = capture.barcodes.isNotEmpty
        ? capture.barcodes.first.rawValue
        : null;
    if (codigo == null || codigo.trim().isEmpty) return;
    setState(() => _procesando = true);
    final vista = await _repo.obtenerVistaPorCodigo(codigo.trim());
    if (!mounted) return;
    if (vista == null) {
      setState(() {
        _procesando = false;
        _mensaje = 'No se encontró una herramienta con el código $codigo.';
      });
      return;
    }
    setState(() => _procesando = false);
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => HerramientaDetalleScreen(
          baseDatos: widget.baseDatos,
          controlador: widget.controlador,
          herramientaId: vista.herramienta.id,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        title: const Text('Escanear código'),
      ),
      body: Stack(
        children: <Widget>[
          MobileScanner(onDetect: _alDetectar),
          if (_mensaje != null)
            Positioned(
              left: 16,
              right: 16,
              bottom: 24,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(_mensaje!, textAlign: TextAlign.center),
              ),
            ),
          if (_procesando)
            const Center(
              child: CircularProgressIndicator(color: AppColors.orange),
            ),
        ],
      ),
    );
  }
}
