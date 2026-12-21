import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../core/fotos/foto_servicio.dart';
import '../core/theme.dart';

/// Muestra una foto local o de red con un marcador si no se puede cargar.
class FotoVista extends StatelessWidget {
  const FotoVista({super.key, required this.ruta, this.altura = 200});

  final String ruta;
  final double altura;

  Widget _marcador() => Container(
        height: altura,
        width: double.infinity,
        color: AppColors.infoBg,
        alignment: Alignment.center,
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.broken_image_outlined, size: 38, color: AppColors.muted),
            SizedBox(height: 6),
            Text(
              'No se pudo mostrar la foto',
              style: TextStyle(fontSize: 12.5, color: AppColors.muted),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final Widget imagen;
    if (ruta.startsWith('http://') || ruta.startsWith('https://')) {
      imagen = Image.network(
        ruta,
        height: altura,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _marcador(),
      );
    } else {
      imagen = Image.file(
        File(ruta),
        height: altura,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _marcador(),
      );
    }
    return ClipRRect(borderRadius: BorderRadius.circular(14), child: imagen);
  }
}

/// Selector de foto con cámara o galería. Guarda una copia dentro de la app.
class CampoFoto extends StatefulWidget {
  const CampoFoto({
    super.key,
    required this.ruta,
    required this.onCambiar,
    required this.carpeta,
    this.etiqueta = 'Foto',
  });

  final String? ruta;
  final ValueChanged<String?> onCambiar;
  final String carpeta;
  final String etiqueta;

  @override
  State<CampoFoto> createState() => _CampoFotoState();
}

class _CampoFotoState extends State<CampoFoto> {
  bool _ocupado = false;

  Future<void> _elegir(ImageSource origen) async {
    if (_ocupado) return;
    setState(() => _ocupado = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final ruta = await FotoServicio.elegirYGuardar(
        carpeta: widget.carpeta,
        origen: origen,
      );
      if (!mounted) return;
      if (ruta != null) widget.onCambiar(ruta);
    } catch (_) {
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(
          content: Text('No se pudo obtener la foto. Revisa el permiso de cámara o galería.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ruta = widget.ruta;
    final tieneFoto = ruta != null && ruta.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          widget.etiqueta,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.muted,
          ),
        ),
        const SizedBox(height: 8),
        if (tieneFoto) ...<Widget>[
          FotoVista(ruta: ruta, altura: 190),
          const SizedBox(height: 8),
        ],
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            OutlinedButton.icon(
              onPressed: _ocupado ? null : () => _elegir(ImageSource.camera),
              icon: const Icon(Icons.photo_camera_outlined),
              label: const Text('Tomar foto'),
            ),
            OutlinedButton.icon(
              onPressed: _ocupado ? null : () => _elegir(ImageSource.gallery),
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(tieneFoto ? 'Cambiar foto' : 'Elegir de galería'),
            ),
            if (tieneFoto)
              TextButton.icon(
                onPressed: _ocupado ? null : () => widget.onCambiar(null),
                icon: const Icon(Icons.delete_outline_rounded),
                label: const Text('Quitar'),
              ),
          ],
        ),
        if (_ocupado)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: LinearProgressIndicator(
              minHeight: 2,
              color: AppColors.orange,
              backgroundColor: AppColors.border,
            ),
          ),
      ],
    );
  }
}
